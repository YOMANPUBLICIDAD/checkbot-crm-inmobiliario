-- CHECKBOT Inmobiliario
-- 10_automation_logs.sql
-- Parche para instalaciones donde 09_automation_engine.sql ya fue ejecutado sin automation_logs.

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

create index if not exists idx_automation_logs_company_id on public.automation_logs(company_id);
create index if not exists idx_automation_logs_run_id on public.automation_logs(run_id);
create index if not exists idx_automation_logs_rule_key on public.automation_logs(company_id, rule_key);

alter table public.automation_logs enable row level security;

drop policy if exists automation_logs_select_company on public.automation_logs;
drop policy if exists automation_logs_staff_insert on public.automation_logs;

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
