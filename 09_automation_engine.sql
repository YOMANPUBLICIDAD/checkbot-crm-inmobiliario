-- CHECKBOT Inmobiliario
-- 09_automation_engine.sql
-- Motor de automatizaciones reales sin IA, WhatsApp, Meta ni email.

create table if not exists public.automation_rules (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  key text not null,
  name text not null,
  description text,
  is_active boolean not null default true,
  cadence text not null default 'manual',
  last_run_at timestamptz,
  next_run_at timestamptz,
  settings jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (company_id, key)
);

create table if not exists public.automation_runs (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  rule_id uuid references public.automation_rules(id) on delete set null,
  rule_key text not null,
  status text not null default 'running',
  started_at timestamptz not null default now(),
  finished_at timestamptz,
  summary jsonb not null default '{}'::jsonb,
  error_message text,
  executed_by uuid references public.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.automation_logs (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  run_id uuid references public.automation_runs(id) on delete cascade,
  rule_key text not null,
  level text not null default 'info',
  message text not null,
  context jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists idx_automation_rules_company_id on public.automation_rules(company_id);
create index if not exists idx_automation_rules_company_key on public.automation_rules(company_id, key);
create index if not exists idx_automation_runs_company_id on public.automation_runs(company_id);
create index if not exists idx_automation_runs_rule_key on public.automation_runs(company_id, rule_key);
create index if not exists idx_automation_runs_started_at on public.automation_runs(started_at desc);
create index if not exists idx_automation_logs_company_id on public.automation_logs(company_id);
create index if not exists idx_automation_logs_run_id on public.automation_logs(run_id);
create index if not exists idx_automation_logs_rule_key on public.automation_logs(company_id, rule_key);

drop trigger if exists set_automation_rules_updated_at on public.automation_rules;
create trigger set_automation_rules_updated_at
before update on public.automation_rules
for each row execute function public.set_updated_at();

drop trigger if exists set_automation_runs_updated_at on public.automation_runs;
create trigger set_automation_runs_updated_at
before update on public.automation_runs
for each row execute function public.set_updated_at();

insert into public.automation_rules (company_id, key, name, description, cadence, next_run_at)
select c.id, seed.key, seed.name, seed.description, seed.cadence, seed.next_run_at
from public.companies c
cross join (
  values
    ('expire_reservations', 'Vencer reservas automaticamente', 'Marca reservas expiradas, libera unidades y crea alerta interna.', 'daily', now()),
    ('generate_installment_invoices', 'Generar facturas de cuotas', 'Crea facturas desde cuotas vencidas o pendientes por fecha, sin duplicados.', 'daily', now()),
    ('critical_overdue_alerts', 'Alertar mora critica', 'Detecta facturas/cuotas vencidas, calcula mora y crea alertas por prioridad.', 'daily', now()),
    ('monthly_account_statements', 'Estado de cuenta mensual', 'Genera documentos internos de estado de cuenta listos para envio futuro.', 'monthly', date_trunc('month', now()) + interval '1 month')
) as seed(key, name, description, cadence, next_run_at)
where not exists (
  select 1
  from public.automation_rules r
  where r.company_id = c.id
    and r.key = seed.key
);

create or replace function public.current_automation_user()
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

create or replace function public.current_automation_role_name()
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

create or replace function public.can_run_automation()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(
    public.current_automation_role_name() like '%admin%'
    or public.current_automation_role_name() like '%gerencia%'
    or public.current_automation_role_name() like '%supervisor%',
    false
  )
$$;

create or replace function public.run_automation_rule(p_rule_key text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user public.users;
  v_rule public.automation_rules;
  v_run public.automation_runs;
  v_expired_count integer := 0;
  v_released_count integer := 0;
  v_invoice_count integer := 0;
  v_alert_count integer := 0;
  v_document_count integer := 0;
  v_summary jsonb := '{}'::jsonb;
  v_statement_month text := to_char(current_date, 'YYYY-MM');
  v_inst record;
  v_invoice public.invoices;
begin
  v_user := public.current_automation_user();

  if v_user.id is null then
    raise exception 'Usuario sin perfil activo.';
  end if;

  if not public.can_run_automation() then
    raise exception 'No tienes permiso para ejecutar automatizaciones.';
  end if;

  select * into v_rule
  from public.automation_rules
  where company_id = v_user.company_id
    and key = p_rule_key
  for update;

  if v_rule.id is null then
    raise exception 'Automatizacion no existe: %', p_rule_key;
  end if;

  if not v_rule.is_active then
    raise exception 'Automatizacion inactiva: %', p_rule_key;
  end if;

  insert into public.automation_runs (company_id, rule_id, rule_key, status, executed_by)
  values (v_user.company_id, v_rule.id, v_rule.key, 'running', v_user.id)
  returning * into v_run;

  insert into public.automation_logs (company_id, run_id, rule_key, level, message)
  values (v_user.company_id, v_run.id, p_rule_key, 'info', 'Ejecucion iniciada.');

  if p_rule_key = 'expire_reservations' then
    with expired as (
      update public.reservations r
      set status = 'expired'
      where r.company_id = v_user.company_id
        and r.status in ('active', 'pending_payment')
        and r.expires_at is not null
        and r.expires_at < now()
        and not exists (
          select 1
          from public.contracts c
          where c.reservation_id = r.id
            and c.company_id = r.company_id
            and c.status <> 'cancelled'
        )
      returning r.id, r.client_id, r.project_id, r.unit_id
    ),
    released as (
      update public.units u
      set status = 'available'
      from expired e
      where u.id = e.unit_id
        and u.company_id = v_user.company_id
      returning u.id
    ),
    created_alerts as (
      insert into public.alerts (
        company_id, client_id, project_id, unit_id, type, title, detail, priority
      )
      select
        v_user.company_id,
        e.client_id,
        e.project_id,
        e.unit_id,
        'reservation_expired',
        'Reserva vencida',
        'Reserva vencida automaticamente y unidad liberada.',
        'medium'
      from expired e
      where not exists (
        select 1
        from public.alerts a
        where a.company_id = v_user.company_id
          and a.type = 'reservation_expired'
          and a.unit_id = e.unit_id
          and a.is_resolved = false
      )
      returning id
    )
    select
      (select count(*) from expired),
      (select count(*) from released),
      (select count(*) from created_alerts)
    into v_expired_count, v_released_count, v_alert_count;

    v_summary := jsonb_build_object(
      'reservations_expired', v_expired_count,
      'units_released', v_released_count,
      'alerts_created', v_alert_count
    );

    insert into public.automation_logs (company_id, run_id, rule_key, level, message, context)
    values (v_user.company_id, v_run.id, p_rule_key, 'info', 'Reservas vencidas procesadas.', v_summary);

  elsif p_rule_key = 'generate_installment_invoices' then
    for v_inst in
      select
        i.*,
        c.client_id,
        c.project_id,
        c.unit_id
      from public.installments i
      join public.contracts c on c.id = i.contract_id
      where i.company_id = v_user.company_id
        and i.invoice_id is null
        and i.status in ('pending', 'overdue')
        and i.due_date <= current_date
        and c.status <> 'cancelled'
      order by i.due_date asc, i.installment_number asc
      for update of i
    loop
      insert into public.invoices (
          company_id,
          invoice_number,
          client_id,
          project_id,
          unit_id,
          contract_id,
          installment_id,
          issue_date,
          due_date,
          concept,
          subtotal,
          total,
          status
      ) values (
        v_user.company_id,
        public.next_company_number(v_user.company_id, 'invoices', 'invoice_number', 'FAC'),
        v_inst.client_id,
        v_inst.project_id,
        v_inst.unit_id,
        v_inst.contract_id,
        v_inst.id,
        current_date,
        v_inst.due_date,
        v_inst.concept,
        v_inst.amount + coalesce(v_inst.late_fee_amount, 0),
        v_inst.amount + coalesce(v_inst.late_fee_amount, 0),
        case when v_inst.due_date < current_date then 'overdue' else 'issued' end::public.invoice_status
      ) returning * into v_invoice;

      update public.installments
      set
        invoice_id = v_invoice.id,
        status = case when due_date < current_date then 'overdue' else 'invoiced' end::public.installment_status
      where id = v_inst.id;

      v_invoice_count := v_invoice_count + 1;
    end loop;

    v_summary := jsonb_build_object('invoices_created', coalesce(v_invoice_count, 0));

    insert into public.automation_logs (company_id, run_id, rule_key, level, message, context)
    values (v_user.company_id, v_run.id, p_rule_key, 'info', 'Facturas de cuotas procesadas.', v_summary);

  elsif p_rule_key = 'critical_overdue_alerts' then
    update public.invoices
    set status = 'overdue'
    where company_id = v_user.company_id
      and due_date < current_date
      and balance > 0
      and status <> 'paid';

    update public.installments
    set
      late_fee_amount = round(greatest(amount - paid_amount, 0) * 0.03, 2),
      status = 'overdue'
    where company_id = v_user.company_id
      and due_date < current_date
      and amount > paid_amount
      and status <> 'paid';

    with overdue_invoices as (
      select
        i.*,
        current_date - i.due_date as days_overdue
      from public.invoices i
      where i.company_id = v_user.company_id
        and i.due_date < current_date
        and i.balance > 0
    ),
    created_invoice_alerts as (
      insert into public.alerts (
        company_id, client_id, project_id, unit_id, contract_id, invoice_id, type, title, detail, priority
      )
      select
        v_user.company_id,
        oi.client_id,
        oi.project_id,
        oi.unit_id,
        oi.contract_id,
        oi.id,
        'critical_overdue_invoice',
        'Mora en factura',
        'Factura vencida con balance pendiente. Mora calculada al 3%.',
        case
          when oi.days_overdue >= 60 then 'critical'
          when oi.days_overdue >= 30 then 'high'
          when oi.days_overdue >= 15 then 'medium'
          else 'low'
        end::public.alert_priority
      from overdue_invoices oi
      where not exists (
        select 1
        from public.alerts a
        where a.company_id = v_user.company_id
          and a.type = 'critical_overdue_invoice'
          and a.invoice_id = oi.id
          and a.is_resolved = false
      )
      returning id
    ),
    overdue_installments as (
      select
        i.*,
        current_date - i.due_date as days_overdue
      from public.installments i
      where i.company_id = v_user.company_id
        and i.due_date < current_date
        and i.amount > i.paid_amount
    ),
    created_installment_alerts as (
      insert into public.alerts (
        company_id, client_id, project_id, unit_id, contract_id, invoice_id, type, title, detail, priority
      )
      select
        v_user.company_id,
        c.client_id,
        c.project_id,
        c.unit_id,
        oi.contract_id,
        oi.invoice_id,
        'critical_overdue_installment',
        'Mora en cuota',
        'Cuota vencida con balance pendiente. Mora calculada al 3%.',
        case
          when oi.days_overdue >= 60 then 'critical'
          when oi.days_overdue >= 30 then 'high'
          when oi.days_overdue >= 15 then 'medium'
          else 'low'
        end::public.alert_priority
      from overdue_installments oi
      join public.contracts c on c.id = oi.contract_id
      where not exists (
        select 1
        from public.alerts a
        where a.company_id = v_user.company_id
          and a.type = 'critical_overdue_installment'
          and a.contract_id = oi.contract_id
          and coalesce(a.invoice_id, '00000000-0000-0000-0000-000000000000'::uuid) = coalesce(oi.invoice_id, '00000000-0000-0000-0000-000000000000'::uuid)
          and a.is_resolved = false
      )
      returning id
    )
    select
      (select count(*) from created_invoice_alerts) + (select count(*) from created_installment_alerts)
    into v_alert_count;

    v_summary := jsonb_build_object('alerts_created', v_alert_count);

    insert into public.automation_logs (company_id, run_id, rule_key, level, message, context)
    values (v_user.company_id, v_run.id, p_rule_key, 'info', 'Alertas de mora procesadas.', v_summary);

  elsif p_rule_key = 'monthly_account_statements' then
    with active_contracts as (
      select c.*
      from public.contracts c
      where c.company_id = v_user.company_id
        and c.status <> 'cancelled'
    ),
    statement_data as (
      select
        ac.id as contract_id,
        ac.client_id,
        ac.project_id,
        ac.unit_id,
        coalesce((
          select sum(i.total)
          from public.invoices i
          where i.contract_id = ac.id
        ), 0) as total_billed,
        coalesce((
          select sum(p.amount)
          from public.payments p
          where p.contract_id = ac.id
        ), 0) as total_paid,
        coalesce((
          select sum(i.balance)
          from public.invoices i
          where i.contract_id = ac.id
        ), 0) as balance,
        coalesce((
          select sum(inst.late_fee_amount)
          from public.installments inst
          where inst.contract_id = ac.id
        ), 0) as late_fee
      from active_contracts ac
    ),
    created_documents as (
      insert into public.documents (
        company_id,
        client_id,
        project_id,
        unit_id,
        contract_id,
        uploaded_by,
        type,
        name,
        storage_bucket,
        storage_path,
        mime_type,
        status,
        metadata
      )
      select
        v_user.company_id,
        sd.client_id,
        sd.project_id,
        sd.unit_id,
        sd.contract_id,
        v_user.id,
        'account_statement',
        'Estado de cuenta ' || v_statement_month,
        'internal',
        v_user.company_id::text || '/statements/' || sd.contract_id::text || '/' || v_statement_month || '.json',
        'application/json',
        'pending',
        jsonb_build_object(
          'period', v_statement_month,
          'client_id', sd.client_id,
          'contract_id', sd.contract_id,
          'total_billed', sd.total_billed,
          'total_paid', sd.total_paid,
          'balance', sd.balance,
          'late_fee', sd.late_fee,
          'ready_for_future_delivery', true
        )
      from statement_data sd
      where not exists (
        select 1
        from public.documents d
        where d.company_id = v_user.company_id
          and d.type = 'account_statement'
          and d.contract_id = sd.contract_id
          and d.metadata ->> 'period' = v_statement_month
      )
      returning id
    )
    select count(*) into v_document_count
    from created_documents;

    v_summary := jsonb_build_object('documents_created', v_document_count, 'period', v_statement_month);

    insert into public.automation_logs (company_id, run_id, rule_key, level, message, context)
    values (v_user.company_id, v_run.id, p_rule_key, 'info', 'Estados de cuenta generados.', v_summary);

  else
    raise exception 'Automatizacion no soportada: %', p_rule_key;
  end if;

  update public.automation_rules
  set
    last_run_at = now(),
    next_run_at = case
      when cadence = 'monthly' then date_trunc('month', now()) + interval '1 month'
      when cadence = 'daily' then now() + interval '1 day'
      else null
    end
  where id = v_rule.id;

  update public.automation_runs
  set
    status = 'success',
    finished_at = now(),
    summary = v_summary
  where id = v_run.id;

  insert into public.automation_logs (company_id, run_id, rule_key, level, message, context)
  values (v_user.company_id, v_run.id, p_rule_key, 'info', 'Ejecutada correctamente.', v_summary);

  return jsonb_build_object('status', 'success', 'rule_key', p_rule_key, 'summary', v_summary);

exception when others then
  if v_run.id is not null then
    insert into public.automation_logs (company_id, run_id, rule_key, level, message, context)
    values (v_user.company_id, v_run.id, p_rule_key, 'error', 'Error de ejecucion.', jsonb_build_object('error', sqlerrm));

    update public.automation_runs
    set
      status = 'error',
      finished_at = now(),
      error_message = sqlerrm,
      summary = jsonb_build_object('error', sqlerrm)
    where id = v_run.id;
  end if;
  return jsonb_build_object('status', 'error', 'rule_key', p_rule_key, 'error', sqlerrm);
end;
$$;

grant execute on function public.current_automation_user() to authenticated;
grant execute on function public.current_automation_role_name() to authenticated;
grant execute on function public.can_run_automation() to authenticated;
grant execute on function public.run_automation_rule(text) to authenticated;

alter table public.automation_rules enable row level security;
alter table public.automation_runs enable row level security;
alter table public.automation_logs enable row level security;

drop policy if exists automation_rules_select_company on public.automation_rules;
drop policy if exists automation_rules_staff_update on public.automation_rules;
drop policy if exists automation_runs_select_company on public.automation_runs;
drop policy if exists automation_runs_staff_insert on public.automation_runs;
drop policy if exists automation_logs_select_company on public.automation_logs;
drop policy if exists automation_logs_staff_insert on public.automation_logs;

create policy automation_rules_select_company
on public.automation_rules
for select
to authenticated
using (
  company_id = public.app_company_id()
  and public.app_is_staff()
);

create policy automation_rules_staff_update
on public.automation_rules
for update
to authenticated
using (
  company_id = public.app_company_id()
  and public.app_is_staff()
)
with check (
  company_id = public.app_company_id()
  and public.app_is_staff()
);

create policy automation_runs_select_company
on public.automation_runs
for select
to authenticated
using (
  company_id = public.app_company_id()
  and public.app_is_staff()
);

create policy automation_runs_staff_insert
on public.automation_runs
for insert
to authenticated
with check (
  company_id = public.app_company_id()
  and public.app_is_staff()
);

create policy automation_logs_select_company
on public.automation_logs
for select
to authenticated
using (
  company_id = public.app_company_id()
  and public.app_is_staff()
);

create policy automation_logs_staff_insert
on public.automation_logs
for insert
to authenticated
with check (
  company_id = public.app_company_id()
  and public.app_is_staff()
);
