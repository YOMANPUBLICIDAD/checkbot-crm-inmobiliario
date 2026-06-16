-- CHECKBOT Inmobiliario
-- 08_rls_policies.sql
-- Politicas RLS completas por empresa, rol y cartera.

create or replace function public.app_user_id()
returns uuid
language sql
stable
security definer
set search_path = public
as $$
  select id
  from public.users
  where auth_user_id = auth.uid()
    and status = 'active'
  limit 1
$$;

create or replace function public.app_company_id()
returns uuid
language sql
stable
security definer
set search_path = public
as $$
  select company_id
  from public.users
  where auth_user_id = auth.uid()
    and status = 'active'
  limit 1
$$;

create or replace function public.app_role_name()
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

create or replace function public.app_is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(public.app_role_name() like '%admin%' or public.app_role_name() like '%gerencia%', false)
$$;

create or replace function public.app_is_supervisor()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(public.app_role_name() like '%supervisor%', false)
$$;

create or replace function public.app_is_seller()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(public.app_role_name() like '%vendedor%' or public.app_role_name() like '%seller%', false)
$$;

create or replace function public.app_is_broker()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(public.app_role_name() like '%broker%', false)
$$;

create or replace function public.app_is_staff()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(public.app_is_admin() or public.app_is_supervisor(), false)
$$;

create or replace function public.app_client_id()
returns uuid
language sql
stable
security definer
set search_path = public
as $$
  select id
  from public.clients
  where lower(email) = lower(auth.jwt() ->> 'email')
    and is_active = true
  limit 1
$$;

create or replace function public.app_broker_client_id()
returns uuid
language sql
stable
security definer
set search_path = public
as $$
  select id
  from public.clients
  where lower(email) = lower(auth.jwt() ->> 'email')
    and type = 'broker'
    and is_active = true
  limit 1
$$;

create or replace function public.app_can_access_client(p_client_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.clients c
    where c.id = p_client_id
      and c.company_id = public.app_company_id()
      and (
        public.app_is_staff()
        or c.assigned_user_id = public.app_user_id()
        or c.id = public.app_client_id()
        or c.id = public.app_broker_client_id()
      )
  )
$$;

create or replace function public.app_can_access_contract(p_contract_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.contracts c
    where c.id = p_contract_id
      and c.company_id = public.app_company_id()
      and (
        public.app_is_staff()
        or c.seller_id = public.app_user_id()
        or c.broker_id = public.app_broker_client_id()
        or c.client_id = public.app_client_id()
      )
  )
$$;

grant execute on function public.app_user_id() to authenticated;
grant execute on function public.app_company_id() to authenticated;
grant execute on function public.app_role_name() to authenticated;
grant execute on function public.app_is_admin() to authenticated;
grant execute on function public.app_is_supervisor() to authenticated;
grant execute on function public.app_is_seller() to authenticated;
grant execute on function public.app_is_broker() to authenticated;
grant execute on function public.app_is_staff() to authenticated;
grant execute on function public.app_client_id() to authenticated;
grant execute on function public.app_broker_client_id() to authenticated;
grant execute on function public.app_can_access_client(uuid) to authenticated;
grant execute on function public.app_can_access_contract(uuid) to authenticated;

alter table public.companies enable row level security;
alter table public.roles enable row level security;
alter table public.users enable row level security;
alter table public.clients enable row level security;
alter table public.projects enable row level security;
alter table public.project_stages enable row level security;
alter table public.units enable row level security;
alter table public.reservations enable row level security;
alter table public.contracts enable row level security;
alter table public.payment_plans enable row level security;
alter table public.installments enable row level security;
alter table public.invoices enable row level security;
alter table public.payments enable row level security;
alter table public.commissions enable row level security;
alter table public.reminders enable row level security;
alter table public.alerts enable row level security;
alter table public.documents enable row level security;

drop policy if exists companies_select_company on public.companies;
drop policy if exists roles_select_company on public.roles;
drop policy if exists roles_admin_write on public.roles;
drop policy if exists users_select_company_or_self on public.users;
drop policy if exists users_admin_write on public.users;
drop policy if exists clients_select_scope on public.clients;
drop policy if exists clients_insert_staff_or_owner on public.clients;
drop policy if exists clients_update_scope on public.clients;
drop policy if exists projects_select_company on public.projects;
drop policy if exists projects_admin_write on public.projects;
drop policy if exists project_stages_select_company on public.project_stages;
drop policy if exists project_stages_admin_write on public.project_stages;
drop policy if exists units_select_company on public.units;
drop policy if exists units_admin_write on public.units;
drop policy if exists reservations_select_scope on public.reservations;
drop policy if exists reservations_write_scope on public.reservations;
drop policy if exists contracts_select_scope on public.contracts;
drop policy if exists contracts_write_scope on public.contracts;
drop policy if exists payment_plans_select_scope on public.payment_plans;
drop policy if exists payment_plans_staff_write on public.payment_plans;
drop policy if exists installments_select_scope on public.installments;
drop policy if exists installments_staff_write on public.installments;
drop policy if exists invoices_select_scope on public.invoices;
drop policy if exists invoices_write_scope on public.invoices;
drop policy if exists payments_select_scope on public.payments;
drop policy if exists payments_write_scope on public.payments;
drop policy if exists commissions_select_scope on public.commissions;
drop policy if exists commissions_write_scope on public.commissions;
drop policy if exists reminders_select_scope on public.reminders;
drop policy if exists reminders_write_scope on public.reminders;
drop policy if exists alerts_select_scope on public.alerts;
drop policy if exists alerts_write_scope on public.alerts;
drop policy if exists documents_select_scope on public.documents;
drop policy if exists documents_write_scope on public.documents;
drop policy if exists documents_bucket_select_scope on storage.objects;
drop policy if exists documents_bucket_insert_scope on storage.objects;
drop policy if exists documents_bucket_update_scope on storage.objects;
drop policy if exists documents_bucket_delete_scope on storage.objects;

create policy companies_select_company
on public.companies
for select
to authenticated
using (id = public.app_company_id());

create policy roles_select_company
on public.roles
for select
to authenticated
using (company_id = public.app_company_id() and public.app_is_staff());

create policy roles_admin_write
on public.roles
for all
to authenticated
using (company_id = public.app_company_id() and public.app_is_admin())
with check (company_id = public.app_company_id() and public.app_is_admin());

create policy users_select_company_or_self
on public.users
for select
to authenticated
using (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or id = public.app_user_id()
  )
);

create policy users_admin_write
on public.users
for all
to authenticated
using (company_id = public.app_company_id() and public.app_is_admin())
with check (company_id = public.app_company_id() and public.app_is_admin());

create policy clients_select_scope
on public.clients
for select
to authenticated
using (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or assigned_user_id = public.app_user_id()
    or id = public.app_broker_client_id()
    or id = public.app_client_id()
  )
);

create policy clients_insert_staff_or_owner
on public.clients
for insert
to authenticated
with check (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or assigned_user_id = public.app_user_id()
  )
);

create policy clients_update_scope
on public.clients
for update
to authenticated
using (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or assigned_user_id = public.app_user_id()
  )
)
with check (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or assigned_user_id = public.app_user_id()
  )
);

create policy projects_select_company
on public.projects
for select
to authenticated
using (company_id = public.app_company_id());

create policy projects_admin_write
on public.projects
for all
to authenticated
using (company_id = public.app_company_id() and public.app_is_admin())
with check (company_id = public.app_company_id() and public.app_is_admin());

create policy project_stages_select_company
on public.project_stages
for select
to authenticated
using (company_id = public.app_company_id());

create policy project_stages_admin_write
on public.project_stages
for all
to authenticated
using (company_id = public.app_company_id() and public.app_is_admin())
with check (company_id = public.app_company_id() and public.app_is_admin());

create policy units_select_company
on public.units
for select
to authenticated
using (company_id = public.app_company_id());

create policy units_admin_write
on public.units
for all
to authenticated
using (company_id = public.app_company_id() and public.app_is_admin())
with check (company_id = public.app_company_id() and public.app_is_admin());

create policy reservations_select_scope
on public.reservations
for select
to authenticated
using (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or seller_id = public.app_user_id()
    or broker_id = public.app_broker_client_id()
    or public.app_can_access_client(client_id)
  )
);

create policy reservations_write_scope
on public.reservations
for update
to authenticated
using (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or seller_id = public.app_user_id()
    or broker_id = public.app_broker_client_id()
  )
)
with check (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or seller_id = public.app_user_id()
    or broker_id = public.app_broker_client_id()
  )
);

create policy contracts_select_scope
on public.contracts
for select
to authenticated
using (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or seller_id = public.app_user_id()
    or broker_id = public.app_broker_client_id()
    or client_id = public.app_client_id()
  )
);

create policy contracts_write_scope
on public.contracts
for update
to authenticated
using (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or seller_id = public.app_user_id()
    or broker_id = public.app_broker_client_id()
  )
)
with check (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or seller_id = public.app_user_id()
    or broker_id = public.app_broker_client_id()
  )
);

create policy payment_plans_select_scope
on public.payment_plans
for select
to authenticated
using (
  company_id = public.app_company_id()
  and public.app_can_access_contract(contract_id)
);

create policy payment_plans_staff_write
on public.payment_plans
for all
to authenticated
using (company_id = public.app_company_id() and public.app_is_staff())
with check (company_id = public.app_company_id() and public.app_is_staff());

create policy installments_select_scope
on public.installments
for select
to authenticated
using (
  company_id = public.app_company_id()
  and public.app_can_access_contract(contract_id)
);

create policy installments_staff_write
on public.installments
for all
to authenticated
using (company_id = public.app_company_id() and public.app_is_staff())
with check (company_id = public.app_company_id() and public.app_is_staff());

create policy invoices_select_scope
on public.invoices
for select
to authenticated
using (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or public.app_can_access_contract(contract_id)
    or public.app_can_access_client(client_id)
  )
);

create policy invoices_write_scope
on public.invoices
for update
to authenticated
using (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or public.app_can_access_contract(contract_id)
  )
)
with check (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or public.app_can_access_contract(contract_id)
  )
);

create policy payments_select_scope
on public.payments
for select
to authenticated
using (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or public.app_can_access_contract(contract_id)
    or public.app_can_access_client(client_id)
  )
);

create policy payments_write_scope
on public.payments
for insert
to authenticated
with check (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or public.app_can_access_contract(contract_id)
  )
);

create policy commissions_select_scope
on public.commissions
for select
to authenticated
using (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or seller_id = public.app_user_id()
    or broker_id = public.app_broker_client_id()
    or supervisor_id = public.app_user_id()
    or public.app_can_access_contract(contract_id)
  )
);

create policy commissions_write_scope
on public.commissions
for update
to authenticated
using (company_id = public.app_company_id() and public.app_is_staff())
with check (company_id = public.app_company_id() and public.app_is_staff());

create policy reminders_select_scope
on public.reminders
for select
to authenticated
using (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or assigned_user_id = public.app_user_id()
    or public.app_can_access_client(client_id)
    or public.app_can_access_contract(contract_id)
  )
);

create policy reminders_write_scope
on public.reminders
for all
to authenticated
using (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or assigned_user_id = public.app_user_id()
    or public.app_can_access_client(client_id)
    or public.app_can_access_contract(contract_id)
  )
)
with check (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or assigned_user_id = public.app_user_id()
    or public.app_can_access_client(client_id)
    or public.app_can_access_contract(contract_id)
  )
);

create policy alerts_select_scope
on public.alerts
for select
to authenticated
using (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or public.app_can_access_client(client_id)
    or public.app_can_access_contract(contract_id)
  )
);

create policy alerts_write_scope
on public.alerts
for all
to authenticated
using (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or public.app_can_access_client(client_id)
    or public.app_can_access_contract(contract_id)
  )
)
with check (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or public.app_can_access_client(client_id)
    or public.app_can_access_contract(contract_id)
  )
);

create policy documents_select_scope
on public.documents
for select
to authenticated
using (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or public.app_can_access_client(client_id)
    or public.app_can_access_contract(contract_id)
    or client_id = public.app_client_id()
  )
);

create policy documents_write_scope
on public.documents
for all
to authenticated
using (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or public.app_can_access_contract(contract_id)
  )
)
with check (
  company_id = public.app_company_id()
  and (
    public.app_is_staff()
    or public.app_can_access_contract(contract_id)
  )
);

create policy documents_bucket_select_scope
on storage.objects
for select
to authenticated
using (
  bucket_id = 'documents'
  and exists (
    select 1
    from public.documents d
    where d.storage_bucket = storage.objects.bucket_id
      and d.storage_path = storage.objects.name
      and d.company_id = public.app_company_id()
      and (
        public.app_is_staff()
        or public.app_can_access_client(d.client_id)
        or public.app_can_access_contract(d.contract_id)
        or d.client_id = public.app_client_id()
      )
  )
);

create policy documents_bucket_insert_scope
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'documents'
  and (storage.foldername(name))[1] = public.app_company_id()::text
  and (
    public.app_is_staff()
    or public.app_is_seller()
    or public.app_is_broker()
  )
);

create policy documents_bucket_update_scope
on storage.objects
for update
to authenticated
using (
  bucket_id = 'documents'
  and (storage.foldername(name))[1] = public.app_company_id()::text
  and (
    public.app_is_staff()
    or public.app_is_seller()
    or public.app_is_broker()
  )
)
with check (
  bucket_id = 'documents'
  and (storage.foldername(name))[1] = public.app_company_id()::text
  and (
    public.app_is_staff()
    or public.app_is_seller()
    or public.app_is_broker()
  )
);

create policy documents_bucket_delete_scope
on storage.objects
for delete
to authenticated
using (
  bucket_id = 'documents'
  and (storage.foldername(name))[1] = public.app_company_id()::text
  and public.app_is_admin()
);
