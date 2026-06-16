create extension if not exists "pgcrypto";

drop type if exists public.user_status cascade;
create type public.user_status as enum (
  'active',
  'inactive',
  'invited'
);

drop type if exists public.client_type cascade;
create type public.client_type as enum (
  'prospect',
  'buyer',
  'owner',
  'investor',
  'company',
  'broker'
);

drop type if exists public.project_status cascade;
create type public.project_status as enum (
  'planning',
  'presale',
  'construction',
  'delivery',
  'closed'
);

drop type if exists public.unit_status cascade;
create type public.unit_status as enum (
  'available',
  'blocked',
  'negotiation',
  'reserved',
  'sold',
  'in_contract',
  'paid',
  'delivered',
  'cancelled'
);

drop type if exists public.reservation_status cascade;
create type public.reservation_status as enum (
  'pending_payment',
  'active',
  'expired',
  'converted',
  'cancelled',
  'refunded'
);

drop type if exists public.contract_status cascade;
create type public.contract_status as enum (
  'draft',
  'review',
  'pending_signature',
  'signed',
  'active',
  'overdue',
  'cancelled',
  'completed',
  'delivered'
);

drop type if exists public.payment_plan_status cascade;
create type public.payment_plan_status as enum (
  'draft',
  'active',
  'paused',
  'completed',
  'cancelled'
);

drop type if exists public.installment_status cascade;
create type public.installment_status as enum (
  'pending',
  'invoiced',
  'partial',
  'paid',
  'overdue',
  'rescheduled',
  'cancelled'
);

drop type if exists public.invoice_status cascade;
create type public.invoice_status as enum (
  'draft',
  'issued',
  'partial',
  'paid',
  'overdue',
  'cancelled'
);

drop type if exists public.payment_method cascade;
create type public.payment_method as enum (
  'cash',
  'bank_transfer',
  'card',
  'check',
  'online',
  'other'
);

drop type if exists public.commission_status cascade;
create type public.commission_status as enum (
  'generated',
  'pending',
  'approved',
  'paid',
  'withheld',
  'cancelled'
);

drop type if exists public.reminder_status cascade;
create type public.reminder_status as enum (
  'pending',
  'sent',
  'completed',
  'cancelled'
);

drop type if exists public.alert_priority cascade;
create type public.alert_priority as enum (
  'low',
  'medium',
  'high',
  'critical'
);

drop type if exists public.document_status cascade;
create type public.document_status as enum (
  'pending',
  'uploaded',
  'approved',
  'rejected',
  'expired'
);
