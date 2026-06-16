-- CHECKBOT Inmobiliario
-- 05_rls.sql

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
