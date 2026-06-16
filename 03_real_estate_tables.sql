-- CHECKBOT Inmobiliario
-- 03_real_estate_tables.sql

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

alter table public.clients
  drop constraint if exists clients_preferred_project_id_fkey;

alter table public.clients
  add constraint clients_preferred_project_id_fkey
  foreign key (preferred_project_id)
  references public.projects(id)
  on delete set null;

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

alter table public.installments
  drop constraint if exists installments_invoice_id_fkey;

alter table public.installments
  add constraint installments_invoice_id_fkey
  foreign key (invoice_id)
  references public.invoices(id)
  on delete set null;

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

alter table public.contracts
  drop constraint if exists contracts_pdf_document_id_fkey;

alter table public.contracts
  add constraint contracts_pdf_document_id_fkey
  foreign key (pdf_document_id)
  references public.documents(id)
  on delete set null;
