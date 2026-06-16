-- CHECKBOT Inmobiliario
-- 07_production_rpc.sql
-- Funciones transaccionales y validaciones criticas para produccion.

create unique index if not exists idx_commissions_unique_seller
on public.commissions(contract_id, seller_id)
where seller_id is not null and status <> 'cancelled';

create unique index if not exists idx_commissions_unique_broker
on public.commissions(contract_id, broker_id)
where broker_id is not null and status <> 'cancelled';

create unique index if not exists idx_commissions_unique_supervisor
on public.commissions(contract_id, supervisor_id)
where supervisor_id is not null and status <> 'cancelled';

create or replace function public.current_app_user()
returns public.users
language sql
stable
security definer
set search_path = public
as $$
  select u.*
  from public.users u
  where u.auth_user_id = auth.uid()
    and u.status = 'active'
  limit 1
$$;

create or replace function public.current_role_name()
returns text
language sql
stable
security definer
set search_path = public
as $$
  select lower(coalesce(r.name, u.position, ''))
  from public.users u
  left join public.roles r on r.id = u.role_id
  where u.auth_user_id = auth.uid()
    and u.status = 'active'
  limit 1
$$;

create or replace function public.has_any_role(p_roles text[])
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from unnest(p_roles) role_name
    where public.current_role_name() like '%' || lower(role_name) || '%'
  )
$$;

create or replace function public.next_company_number(
  p_company_id uuid,
  p_table_name text,
  p_column_name text,
  p_prefix text
)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_next integer;
  v_sql text;
begin
  perform pg_advisory_xact_lock(hashtext(p_company_id::text || ':' || p_table_name || ':' || p_prefix));

  v_sql := format(
    'select coalesce(max(nullif(regexp_replace(%I, ''\D'', '''', ''g''), '''')::integer), 0) + 1 from public.%I where company_id = $1 and %I like $2',
    p_column_name,
    p_table_name,
    p_column_name
  );

  execute v_sql into v_next using p_company_id, p_prefix || '-%';
  return p_prefix || '-' || lpad(v_next::text, 5, '0');
end;
$$;

create or replace function public.create_reservation_safe(
  p_client_id uuid,
  p_unit_id uuid,
  p_amount numeric,
  p_expires_at timestamptz default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user public.users;
  v_client public.clients;
  v_unit public.units;
  v_number text;
  v_reservation public.reservations;
begin
  v_user := public.current_app_user();
  if v_user.id is null then
    raise exception 'Usuario sin perfil activo.';
  end if;

  select * into v_client
  from public.clients
  where id = p_client_id
    and company_id = v_user.company_id
    and is_active = true
  for update;

  if v_client.id is null then
    raise exception 'Cliente no disponible.';
  end if;

  if not public.has_any_role(array['admin', 'supervisor', 'gerencia']) and v_client.assigned_user_id is distinct from v_user.id then
    raise exception 'No tienes permiso para reservar este cliente.';
  end if;

  select * into v_unit
  from public.units
  where id = p_unit_id
    and company_id = v_user.company_id
  for update;

  if v_unit.id is null or v_unit.status <> 'available' then
    raise exception 'Unidad no disponible.';
  end if;

  v_number := public.next_company_number(v_user.company_id, 'reservations', 'reservation_number', 'RES');

  insert into public.reservations (
    company_id,
    reservation_number,
    client_id,
    project_id,
    unit_id,
    seller_id,
    amount,
    expires_at,
    status
  ) values (
    v_user.company_id,
    v_number,
    p_client_id,
    v_unit.project_id,
    p_unit_id,
    v_client.assigned_user_id,
    p_amount,
    p_expires_at,
    'active'
  ) returning * into v_reservation;

  update public.units
  set status = 'reserved'
  where id = p_unit_id;

  return to_jsonb(v_reservation);
end;
$$;

create or replace function public.convert_reservation_full_safe(
  p_reservation_id uuid,
  p_initial_rate numeric default 0.20,
  p_installment_count integer default 24
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user public.users;
  v_res public.reservations;
  v_unit public.units;
  v_contract public.contracts;
  v_plan public.payment_plans;
  v_contract_number text;
  v_invoice_number text;
  v_installment_invoice_number text;
  v_initial_invoice_number text;
  v_initial numeric;
  v_financed numeric;
  v_monthly numeric;
  v_seller_rate numeric;
  v_invoice public.invoices;
begin
  v_user := public.current_app_user();
  if v_user.id is null then
    raise exception 'Usuario sin perfil activo.';
  end if;

  select * into v_res
  from public.reservations
  where id = p_reservation_id
    and company_id = v_user.company_id
  for update;

  if v_res.id is null or v_res.status <> 'active' then
    raise exception 'Reserva no activa.';
  end if;

  if not public.has_any_role(array['admin', 'supervisor', 'gerencia']) and v_res.seller_id is distinct from v_user.id then
    raise exception 'No tienes permiso para convertir esta reserva.';
  end if;

  select * into v_unit
  from public.units
  where id = v_res.unit_id
    and company_id = v_user.company_id
  for update;

  if v_unit.id is null or v_unit.status not in ('reserved', 'available') then
    raise exception 'Unidad no disponible para contrato.';
  end if;

  if exists (
    select 1 from public.contracts
    where reservation_id = p_reservation_id
      and status <> 'cancelled'
  ) then
    raise exception 'La reserva ya tiene contrato.';
  end if;

  v_initial := round(v_unit.price * p_initial_rate, 2);
  v_financed := greatest(v_unit.price - v_res.amount - v_initial, 0);
  v_monthly := case when p_installment_count > 0 then round(v_financed / p_installment_count, 2) else 0 end;
  v_contract_number := public.next_company_number(v_user.company_id, 'contracts', 'contract_number', 'CON');

  insert into public.contracts (
    company_id,
    contract_number,
    client_id,
    project_id,
    unit_id,
    reservation_id,
    seller_id,
    price,
    reservation_amount,
    initial_amount,
    financed_amount,
    installment_count,
    balance,
    status,
    signature_metadata
  ) values (
    v_user.company_id,
    v_contract_number,
    v_res.client_id,
    v_res.project_id,
    v_res.unit_id,
    p_reservation_id,
    v_res.seller_id,
    v_unit.price,
    v_res.amount,
    v_initial,
    v_financed,
    p_installment_count,
    greatest(v_unit.price - v_res.amount, 0),
    'active',
    jsonb_build_object('history', jsonb_build_array('Contrato creado desde ' || v_res.reservation_number))
  ) returning * into v_contract;

  update public.reservations
  set status = 'converted'
  where id = p_reservation_id;

  update public.units
  set status = 'in_contract'
  where id = v_res.unit_id;

  insert into public.payment_plans (
    company_id,
    contract_id,
    name,
    total_amount,
    installment_count,
    start_date,
    status
  ) values (
    v_user.company_id,
    v_contract.id,
    'Plan ' || v_contract.contract_number,
    greatest(v_unit.price - v_res.amount, 0),
    p_installment_count,
    current_date,
    'active'
  ) returning * into v_plan;

  v_invoice_number := public.next_company_number(v_user.company_id, 'invoices', 'invoice_number', 'FAC');
  insert into public.invoices (
    company_id,
    invoice_number,
    client_id,
    project_id,
    unit_id,
    contract_id,
    concept,
    subtotal,
    total,
    paid_amount,
    due_date,
    status
  ) values (
    v_user.company_id,
    v_invoice_number,
    v_res.client_id,
    v_res.project_id,
    v_res.unit_id,
    v_contract.id,
    'Separacion',
    v_res.amount,
    v_res.amount,
    0,
    current_date,
    'issued'
  );

  v_initial_invoice_number := public.next_company_number(v_user.company_id, 'invoices', 'invoice_number', 'FAC');
  insert into public.invoices (
    company_id,
    invoice_number,
    client_id,
    project_id,
    unit_id,
    contract_id,
    concept,
    subtotal,
    total,
    paid_amount,
    due_date,
    status
  ) values (
    v_user.company_id,
    v_initial_invoice_number,
    v_res.client_id,
    v_res.project_id,
    v_res.unit_id,
    v_contract.id,
    'Inicial',
    v_initial,
    v_initial,
    0,
    current_date + interval '7 days',
    'issued'
  ) returning * into v_invoice;

  insert into public.installments (
    company_id,
    payment_plan_id,
    contract_id,
    installment_number,
    concept,
    due_date,
    amount,
    paid_amount,
    invoice_id,
    status
  ) values (
    v_user.company_id,
    v_plan.id,
    v_contract.id,
    1,
    'Inicial',
    current_date + interval '7 days',
    v_initial,
    0,
    v_invoice.id,
    'invoiced'
  );

  if p_installment_count > 0 and v_monthly > 0 then
    v_installment_invoice_number := public.next_company_number(v_user.company_id, 'invoices', 'invoice_number', 'FAC');
    insert into public.invoices (
      company_id,
      invoice_number,
      client_id,
      project_id,
      unit_id,
      contract_id,
      concept,
      subtotal,
      total,
      paid_amount,
      due_date,
      status
    ) values (
      v_user.company_id,
      v_installment_invoice_number,
      v_res.client_id,
      v_res.project_id,
      v_res.unit_id,
      v_contract.id,
      'Cuota',
      v_monthly,
      v_monthly,
      0,
      current_date + interval '1 month',
      'issued'
    ) returning * into v_invoice;

    insert into public.installments (
      company_id,
      payment_plan_id,
      contract_id,
      installment_number,
      concept,
      due_date,
      amount,
      paid_amount,
      invoice_id,
      status
    ) values (
      v_user.company_id,
      v_plan.id,
      v_contract.id,
      2,
      'Cuota',
      current_date + interval '1 month',
      v_monthly,
      0,
      v_invoice.id,
      'invoiced'
    );
  end if;

  select case
    when lower(coalesce(position, '')) like '%broker%' then 0.03
    when lower(coalesce(position, '')) like '%supervisor%' then 0.005
    else 0.025
  end into v_seller_rate
  from public.users
  where id = v_res.seller_id;

  if v_res.seller_id is not null then
    insert into public.commissions (
      company_id,
      contract_id,
      reservation_id,
      seller_id,
      base_amount,
      rate,
      amount,
      status,
      notes
    ) values (
      v_user.company_id,
      v_contract.id,
      p_reservation_id,
      v_res.seller_id,
      v_unit.price,
      coalesce(v_seller_rate, 0.025),
      round(v_unit.price * coalesce(v_seller_rate, 0.025), 2),
      'generated',
      'Comision generada desde ' || v_contract.contract_number
    ) on conflict do nothing;
  end if;

  return jsonb_build_object('contract_id', v_contract.id, 'contract_number', v_contract.contract_number);
end;
$$;

create or replace function public.register_payment_safe(
  p_invoice_id uuid,
  p_amount numeric,
  p_reference text default 'Transferencia'
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user public.users;
  v_invoice public.invoices;
  v_payment public.payments;
  v_number text;
  v_paid numeric;
begin
  v_user := public.current_app_user();
  if v_user.id is null then
    raise exception 'Usuario sin perfil activo.';
  end if;

  select * into v_invoice
  from public.invoices
  where id = p_invoice_id
    and company_id = v_user.company_id
  for update;

  if v_invoice.id is null or v_invoice.status in ('paid', 'cancelled') then
    raise exception 'Factura no disponible para pago.';
  end if;

  if not public.has_any_role(array['admin', 'supervisor', 'gerencia']) and exists (
    select 1
    from public.contracts c
    where c.id = v_invoice.contract_id
      and c.seller_id is distinct from v_user.id
  ) then
    raise exception 'No tienes permiso para pagar esta factura.';
  end if;

  if p_amount <= 0 or p_amount > (v_invoice.total - v_invoice.paid_amount) then
    raise exception 'Monto de pago invalido.';
  end if;

  v_number := public.next_company_number(v_user.company_id, 'payments', 'payment_number', 'PAG');

  insert into public.payments (
    company_id,
    payment_number,
    client_id,
    invoice_id,
    contract_id,
    amount,
    method,
    reference,
    created_by
  ) values (
    v_user.company_id,
    v_number,
    v_invoice.client_id,
    v_invoice.id,
    v_invoice.contract_id,
    p_amount,
    'bank_transfer',
    p_reference,
    v_user.id
  ) returning * into v_payment;

  v_paid := v_invoice.paid_amount + p_amount;

  update public.invoices
  set paid_amount = v_paid,
      status = case when v_paid >= v_invoice.total then 'paid' else 'partial' end
  where id = v_invoice.id;

  update public.installments
  set paid_amount = v_paid,
      status = case when v_paid >= amount then 'paid' else 'partial' end
  where invoice_id = v_invoice.id;

  return to_jsonb(v_payment);
end;
$$;

create or replace function public.create_invoice_safe(
  p_contract_id uuid,
  p_concept text,
  p_total numeric,
  p_due_date date default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user public.users;
  v_contract public.contracts;
  v_number text;
  v_invoice public.invoices;
begin
  v_user := public.current_app_user();
  if v_user.id is null then
    raise exception 'Usuario sin perfil activo.';
  end if;

  select * into v_contract
  from public.contracts
  where id = p_contract_id
    and company_id = v_user.company_id
    and status <> 'cancelled';

  if v_contract.id is null then
    raise exception 'Contrato no disponible.';
  end if;

  if not public.has_any_role(array['admin', 'supervisor', 'gerencia']) and v_contract.seller_id is distinct from v_user.id then
    raise exception 'No tienes permiso para facturar este contrato.';
  end if;

  v_number := public.next_company_number(v_user.company_id, 'invoices', 'invoice_number', 'FAC');

  insert into public.invoices (
    company_id,
    invoice_number,
    client_id,
    project_id,
    unit_id,
    contract_id,
    concept,
    subtotal,
    total,
    paid_amount,
    due_date,
    status
  ) values (
    v_user.company_id,
    v_number,
    v_contract.client_id,
    v_contract.project_id,
    v_contract.unit_id,
    v_contract.id,
    p_concept,
    p_total,
    p_total,
    0,
    coalesce(p_due_date, current_date),
    'issued'
  ) returning * into v_invoice;

  return to_jsonb(v_invoice);
end;
$$;

create or replace function public.ensure_contract_commission_safe(
  p_contract_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user public.users;
  v_contract public.contracts;
  v_rate numeric;
  v_commission public.commissions;
begin
  v_user := public.current_app_user();
  if v_user.id is null then
    raise exception 'Usuario sin perfil activo.';
  end if;

  select * into v_contract
  from public.contracts
  where id = p_contract_id
    and company_id = v_user.company_id
    and status <> 'cancelled';

  if v_contract.id is null then
    raise exception 'Contrato no disponible.';
  end if;

  if not public.has_any_role(array['admin', 'supervisor', 'gerencia']) and v_contract.seller_id is distinct from v_user.id then
    raise exception 'No tienes permiso para generar esta comision.';
  end if;

  if v_contract.seller_id is null then
    raise exception 'Contrato sin vendedor asignado.';
  end if;

  select case
    when lower(coalesce(position, '')) like '%broker%' then 0.03
    when lower(coalesce(position, '')) like '%supervisor%' then 0.005
    else 0.025
  end into v_rate
  from public.users
  where id = v_contract.seller_id;

  insert into public.commissions (
    company_id,
    contract_id,
    reservation_id,
    seller_id,
    base_amount,
    rate,
    amount,
    status,
    notes
  ) values (
    v_user.company_id,
    v_contract.id,
    v_contract.reservation_id,
    v_contract.seller_id,
    v_contract.price,
    coalesce(v_rate, 0.025),
    round(v_contract.price * coalesce(v_rate, 0.025), 2),
    'generated',
    'Comision generada desde ' || v_contract.contract_number
  )
  on conflict do nothing;

  select * into v_commission
  from public.commissions
  where contract_id = v_contract.id
    and seller_id = v_contract.seller_id
    and status <> 'cancelled'
  limit 1;

  return to_jsonb(v_commission);
end;
$$;
