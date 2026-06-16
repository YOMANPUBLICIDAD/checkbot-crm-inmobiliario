-- CHECKBOT Inmobiliario - Supabase PostgreSQL schema
-- Ejecutar completo en Supabase SQL Editor.

create extension if not exists "pgcrypto";

-- =========================================================
-- Helper: updated_at automatico
-- =========================================================

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- =========================================================
-- Enums
-- =========================================================

do $$
begin
  create type public.user_status as enum ('active', 'inactive', 'invited');
exception
  when duplicate_object then null;
end;
$$;

do $$
begin
  create type public.client_type as enum ('prospect', 'buyer', 'owner', 'investor', 'company', 'broker');
exception
  when duplicate_object then null;
end;
$$;

do $$
begin
  create type public.project_status as enum ('planning', 'presale', 'construction', 'delivery', 'closed');
exception
  when duplicate_object then null;
end;
$$;

do $$
begin
  create type public.unit_status as enum ('available', 'blocked', 'negotiation', 'reserved', 'sold', 'in_contract', 'paid', 'delivered', 'cancelled');
exception
  when duplicate_object then null;
end;
$$;

do $$
begin
  create type public.reservation_status as enum ('pending_payment', 'active', 'expired', 'converted', 'cancelled', 'refunded');
exception
  when duplicate_object then null;
end;
$$;

do $$
begin
  create type public.contract_status as enum ('draft', 'review', 'pending_signature', 'signed', 'active', 'overdue', 'cancelled', 'completed', 'delivered');
exception
  when duplicate_object then null;
end;
$$;

do $$
begin
  create type public.payment_plan_status as enum ('draft', 'active', 'paused', 'completed', 'cancelled');
exception
  when duplicate_object then null;
end;
$$;

do $$
begin
  create type public.installment_status as enum ('pending', 'invoiced', 'partial', 'paid', 'overdue', 'rescheduled', 'cancelled');
exception
  when duplicate_object then null;
end;
$$;

do $$
begin
  create type public.invoice_status as enum ('draft', 'issued', 'partial', 'paid', 'overdue', 'cancelled');
exception
  when duplicate_object then null;
end;
$$;

do $$
begin
  create type public.payment_method as enum ('cash', 'bank_transfer', 'card', 'check', 'online', 'other');
exception
  when duplicate_object then null;
end;
$$;

do $$
begin
  create type public.commission_status as enum ('generated', 'pending', 'approved', 'paid', 'withheld', 'cancelled');
exception
  when duplicate_object then null;
end;
$$;

do $$
begin
  create type public.reminder_status as enum ('pending', 'sent', 'completed', 'cancelled');
exception
  when duplicate_object then null;
end;
$$;

do $$
begin
  create type public.alert_priority as enum ('low', 'medium', 'high', 'critical');
exception
  when duplicate_object then null;
end;
$$;

do $$
begin
  create type public.document_status as enum ('pending', 'uploaded', 'approved', 'rejected', 'expired');
exception
  when duplicate_object then null;
end;
$$;

-- =========================================================
-- Core / Seguridad
-- =========================================================

create table if not exists public.companies (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  legal_name text,
  rnc text,
  phone text,
  email text,
  address text,
  city text,
  country text not null default 'DO',
  default_currency text not null default 'DOP',
  logo_url text,
  settings jsonb not null default '{}'::jsonb,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.roles (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  name text not null,
  description text,
  permissions jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (company_id, name)
);

create table if not exists public.users (
  id uuid primary key default gen_random_uuid(),
  auth_user_id uuid unique references auth.users(id) on delete cascade,
  company_id uuid not null references public.companies(id) on delete cascade,
  role_id uuid references public.roles(id) on delete set null,
  full_name text not null,
  email text not null,
  phone text,
  position text,
  status public.user_status not null default 'active',
  avatar_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (company_id, email)
);

-- =========================================================
-- CRM comercial
-- =========================================================

create table if not exists public.clients (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  assigned_user_id uuid references public.users(id) on delete set null,
  code text not null,
  type public.client_type not null default 'prospect',
  name text not null,
  document_number text,
  email text,
  phone text,
  mobile text,
  address text,
  city text,
  country text not null default 'DO',
  source text,
  preferred_project_id uuid,
  preferred_budget numeric(14,2),
  notes text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (company_id, code)
);

-- =========================================================
-- Inmobiliaria: proyectos, etapas y unidades
-- =========================================================

create table if not exists public.projects (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  code text not null,
  name text not null,
  type text,
  status public.project_status not null default 'planning',
  location text,
  developer text,
  construction_company text,
  start_date date,
  estimated_delivery_date date,
  actual_delivery_date date,
  total_units integer not null default 0,
  currency text not null default 'DOP',
  reservation_policy jsonb not null default '{}'::jsonb,
  initial_payment_policy jsonb not null default '{}'::jsonb,
  financing_policy jsonb not null default '{}'::jsonb,
  budget numeric(14,2) not null default 0,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (company_id, code)
);

do $$
begin
  alter table public.clients
    add constraint clients_preferred_project_id_fkey
    foreign key (preferred_project_id)
    references public.projects(id)
    on delete set null;
exception
  when duplicate_object then null;
end;
$$;

create table if not exists public.project_stages (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  project_id uuid not null references public.projects(id) on delete cascade,
  name text not null,
  description text,
  sort_order integer not null default 0,
  progress_percent numeric(5,2) not null default 0,
  start_date date,
  due_date date,
  completed_at timestamptz,
  status text not null default 'pending',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (progress_percent >= 0 and progress_percent <= 100)
);

create table if not exists public.units (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  project_id uuid not null references public.projects(id) on delete cascade,
  code text not null,
  type text not null default 'apartment',
  tower text,
  block text,
  floor text,
  unit_number text,
  bedrooms integer not null default 0,
  bathrooms numeric(4,1) not null default 0,
  parking_spaces integer not null default 0,
  area_m2 numeric(10,2),
  price numeric(14,2) not null default 0,
  minimum_price numeric(14,2),
  currency text not null default 'DOP',
  status public.unit_status not null default 'available',
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (company_id, project_id, code)
);

-- =========================================================
-- Reservas y contratos
-- =========================================================

create table if not exists public.reservations (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  reservation_number text not null,
  client_id uuid not null references public.clients(id) on delete restrict,
  project_id uuid not null references public.projects(id) on delete restrict,
  unit_id uuid not null references public.units(id) on delete restrict,
  seller_id uuid references public.users(id) on delete set null,
  broker_id uuid references public.clients(id) on delete set null,
  amount numeric(14,2) not null default 0,
  currency text not null default 'DOP',
  reserved_at timestamptz not null default now(),
  expires_at timestamptz,
  payment_method public.payment_method,
  payment_reference text,
  status public.reservation_status not null default 'pending_payment',
  terms text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (company_id, reservation_number)
);

create table if not exists public.contracts (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  contract_number text not null,
  client_id uuid not null references public.clients(id) on delete restrict,
  project_id uuid not null references public.projects(id) on delete restrict,
  unit_id uuid not null references public.units(id) on delete restrict,
  reservation_id uuid references public.reservations(id) on delete set null,
  seller_id uuid references public.users(id) on delete set null,
  broker_id uuid references public.clients(id) on delete set null,
  signed_at timestamptz,
  price numeric(14,2) not null default 0,
  reservation_amount numeric(14,2) not null default 0,
  initial_amount numeric(14,2) not null default 0,
  financed_amount numeric(14,2) not null default 0,
  installment_count integer not null default 0,
  interest_rate numeric(8,4) not null default 0,
  balance numeric(14,2) not null default 0,
  pdf_document_id uuid,
  is_digitally_signed boolean not null default false,
  signature_metadata jsonb not null default '{}'::jsonb,
  status public.contract_status not null default 'draft',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (company_id, contract_number)
);

-- =========================================================
-- Planes de pago, cuotas, facturas y pagos
-- =========================================================

create table if not exists public.payment_plans (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  contract_id uuid not null references public.contracts(id) on delete cascade,
  name text not null,
  total_amount numeric(14,2) not null default 0,
  currency text not null default 'DOP',
  installment_count integer not null default 0,
  start_date date,
  status public.payment_plan_status not null default 'active',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.installments (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  payment_plan_id uuid not null references public.payment_plans(id) on delete cascade,
  contract_id uuid not null references public.contracts(id) on delete cascade,
  installment_number integer not null,
  concept text not null,
  due_date date not null,
  amount numeric(14,2) not null default 0,
  paid_amount numeric(14,2) not null default 0,
  late_fee_amount numeric(14,2) not null default 0,
  invoice_id uuid,
  status public.installment_status not null default 'pending',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (payment_plan_id, installment_number)
);

create table if not exists public.invoices (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  invoice_number text not null,
  ncf text,
  client_id uuid not null references public.clients(id) on delete restrict,
  project_id uuid references public.projects(id) on delete set null,
  unit_id uuid references public.units(id) on delete set null,
  contract_id uuid references public.contracts(id) on delete set null,
  installment_id uuid references public.installments(id) on delete set null,
  issue_date date not null default current_date,
  due_date date,
  concept text not null,
  subtotal numeric(14,2) not null default 0,
  tax_amount numeric(14,2) not null default 0,
  discount_amount numeric(14,2) not null default 0,
  total numeric(14,2) not null default 0,
  paid_amount numeric(14,2) not null default 0,
  balance numeric(14,2) generated always as (total - paid_amount) stored,
  status public.invoice_status not null default 'draft',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (company_id, invoice_number)
);

do $$
begin
  alter table public.installments
    add constraint installments_invoice_id_fkey
    foreign key (invoice_id)
    references public.invoices(id)
    on delete set null;
exception
  when duplicate_object then null;
end;
$$;

create table if not exists public.payments (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  payment_number text not null,
  client_id uuid not null references public.clients(id) on delete restrict,
  invoice_id uuid references public.invoices(id) on delete set null,
  contract_id uuid references public.contracts(id) on delete set null,
  payment_date date not null default current_date,
  amount numeric(14,2) not null default 0,
  currency text not null default 'DOP',
  method public.payment_method not null default 'cash',
  bank_name text,
  reference text,
  notes text,
  created_by uuid references public.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (company_id, payment_number)
);

-- =========================================================
-- Comisiones, recordatorios, alertas y documentos
-- =========================================================

create table if not exists public.commissions (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  contract_id uuid references public.contracts(id) on delete cascade,
  reservation_id uuid references public.reservations(id) on delete set null,
  seller_id uuid references public.users(id) on delete set null,
  broker_id uuid references public.clients(id) on delete set null,
  supervisor_id uuid references public.users(id) on delete set null,
  base_amount numeric(14,2) not null default 0,
  rate numeric(8,4) not null default 0,
  amount numeric(14,2) not null default 0,
  status public.commission_status not null default 'generated',
  approved_at timestamptz,
  paid_at timestamptz,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.reminders (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  client_id uuid references public.clients(id) on delete cascade,
  contract_id uuid references public.contracts(id) on delete cascade,
  invoice_id uuid references public.invoices(id) on delete cascade,
  assigned_user_id uuid references public.users(id) on delete set null,
  title text not null,
  description text,
  remind_at timestamptz not null,
  channel text,
  status public.reminder_status not null default 'pending',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.alerts (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  client_id uuid references public.clients(id) on delete cascade,
  project_id uuid references public.projects(id) on delete cascade,
  unit_id uuid references public.units(id) on delete cascade,
  contract_id uuid references public.contracts(id) on delete cascade,
  invoice_id uuid references public.invoices(id) on delete cascade,
  type text not null,
  title text not null,
  detail text,
  priority public.alert_priority not null default 'medium',
  is_resolved boolean not null default false,
  resolved_at timestamptz,
  resolved_by uuid references public.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.documents (
  id uuid primary key default gen_random_uuid(),
  company_id uuid not null references public.companies(id) on delete cascade,
  client_id uuid references public.clients(id) on delete cascade,
  project_id uuid references public.projects(id) on delete cascade,
  unit_id uuid references public.units(id) on delete cascade,
  reservation_id uuid references public.reservations(id) on delete cascade,
  contract_id uuid references public.contracts(id) on delete cascade,
  invoice_id uuid references public.invoices(id) on delete cascade,
  uploaded_by uuid references public.users(id) on delete set null,
  type text not null,
  name text not null,
  storage_bucket text not null default 'documents',
  storage_path text not null,
  mime_type text,
  size_bytes bigint,
  status public.document_status not null default 'uploaded',
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

do $$
begin
  alter table public.contracts
    add constraint contracts_pdf_document_id_fkey
    foreign key (pdf_document_id)
    references public.documents(id)
    on delete set null;
exception
  when duplicate_object then null;
end;
$$;

-- =========================================================
-- Triggers updated_at
-- =========================================================

drop trigger if exists set_companies_updated_at on public.companies;
create trigger set_companies_updated_at before update on public.companies for each row execute function public.set_updated_at();

drop trigger if exists set_roles_updated_at on public.roles;
create trigger set_roles_updated_at before update on public.roles for each row execute function public.set_updated_at();

drop trigger if exists set_users_updated_at on public.users;
create trigger set_users_updated_at before update on public.users for each row execute function public.set_updated_at();

drop trigger if exists set_clients_updated_at on public.clients;
create trigger set_clients_updated_at before update on public.clients for each row execute function public.set_updated_at();

drop trigger if exists set_projects_updated_at on public.projects;
create trigger set_projects_updated_at before update on public.projects for each row execute function public.set_updated_at();

drop trigger if exists set_project_stages_updated_at on public.project_stages;
create trigger set_project_stages_updated_at before update on public.project_stages for each row execute function public.set_updated_at();

drop trigger if exists set_units_updated_at on public.units;
create trigger set_units_updated_at before update on public.units for each row execute function public.set_updated_at();

drop trigger if exists set_reservations_updated_at on public.reservations;
create trigger set_reservations_updated_at before update on public.reservations for each row execute function public.set_updated_at();

drop trigger if exists set_contracts_updated_at on public.contracts;
create trigger set_contracts_updated_at before update on public.contracts for each row execute function public.set_updated_at();

drop trigger if exists set_payment_plans_updated_at on public.payment_plans;
create trigger set_payment_plans_updated_at before update on public.payment_plans for each row execute function public.set_updated_at();

drop trigger if exists set_installments_updated_at on public.installments;
create trigger set_installments_updated_at before update on public.installments for each row execute function public.set_updated_at();

drop trigger if exists set_invoices_updated_at on public.invoices;
create trigger set_invoices_updated_at before update on public.invoices for each row execute function public.set_updated_at();

drop trigger if exists set_payments_updated_at on public.payments;
create trigger set_payments_updated_at before update on public.payments for each row execute function public.set_updated_at();

drop trigger if exists set_commissions_updated_at on public.commissions;
create trigger set_commissions_updated_at before update on public.commissions for each row execute function public.set_updated_at();

drop trigger if exists set_reminders_updated_at on public.reminders;
create trigger set_reminders_updated_at before update on public.reminders for each row execute function public.set_updated_at();

drop trigger if exists set_alerts_updated_at on public.alerts;
create trigger set_alerts_updated_at before update on public.alerts for each row execute function public.set_updated_at();

drop trigger if exists set_documents_updated_at on public.documents;
create trigger set_documents_updated_at before update on public.documents for each row execute function public.set_updated_at();

-- =========================================================
-- Indexes
-- =========================================================

create index if not exists idx_roles_company_id on public.roles(company_id);
create index if not exists idx_users_company_id on public.users(company_id);
create index if not exists idx_users_role_id on public.users(role_id);
create index if not exists idx_clients_company_id on public.clients(company_id);
create index if not exists idx_clients_assigned_user_id on public.clients(assigned_user_id);
create index if not exists idx_clients_preferred_project_id on public.clients(preferred_project_id);
create index if not exists idx_projects_company_id on public.projects(company_id);
create index if not exists idx_project_stages_project_id on public.project_stages(project_id);
create index if not exists idx_units_company_project_status on public.units(company_id, project_id, status);
create index if not exists idx_units_project_id on public.units(project_id);
create index if not exists idx_reservations_company_status on public.reservations(company_id, status);
create index if not exists idx_reservations_client_id on public.reservations(client_id);
create index if not exists idx_reservations_unit_id on public.reservations(unit_id);
create index if not exists idx_contracts_company_status on public.contracts(company_id, status);
create index if not exists idx_contracts_client_id on public.contracts(client_id);
create index if not exists idx_contracts_unit_id on public.contracts(unit_id);
create index if not exists idx_payment_plans_contract_id on public.payment_plans(contract_id);
create index if not exists idx_installments_contract_status on public.installments(contract_id, status);
create index if not exists idx_installments_due_date on public.installments(due_date);
create index if not exists idx_invoices_company_status on public.invoices(company_id, status);
create index if not exists idx_invoices_client_id on public.invoices(client_id);
create index if not exists idx_invoices_contract_id on public.invoices(contract_id);
create index if not exists idx_payments_company_client on public.payments(company_id, client_id);
create index if not exists idx_payments_invoice_id on public.payments(invoice_id);
create index if not exists idx_commissions_company_status on public.commissions(company_id, status);
create index if not exists idx_commissions_contract_id on public.commissions(contract_id);
create index if not exists idx_reminders_company_status on public.reminders(company_id, status);
create index if not exists idx_reminders_remind_at on public.reminders(remind_at);
create index if not exists idx_alerts_company_resolved on public.alerts(company_id, is_resolved);
create index if not exists idx_documents_company_contract on public.documents(company_id, contract_id);

-- =========================================================
-- Row Level Security
-- =========================================================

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
