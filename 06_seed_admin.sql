-- CHECKBOT Inmobiliario
-- 06_seed_admin.sql

insert into public.companies (
  id,
  name,
  legal_name,
  rnc,
  phone,
  email,
  address,
  city,
  country,
  default_currency,
  settings
) values (
  '00000000-0000-0000-0000-000000000001',
  'Checkbot Inmobiliario',
  'Checkbot Inmobiliario SRL',
  '000000000',
  '809-000-0000',
  'admin@checkbotcrm.com',
  'Santo Domingo, Republica Dominicana',
  'Santo Domingo',
  'DO',
  'DOP',
  '{"theme":"dark","brand_primary":"#facc15","brand_secondary":"#7c3aed"}'::jsonb
) on conflict (id) do update set
  name = excluded.name,
  legal_name = excluded.legal_name,
  rnc = excluded.rnc,
  phone = excluded.phone,
  email = excluded.email,
  address = excluded.address,
  city = excluded.city,
  country = excluded.country,
  default_currency = excluded.default_currency,
  settings = excluded.settings,
  updated_at = now();

insert into public.roles (
  id,
  company_id,
  name,
  description,
  permissions
) values (
  '00000000-0000-0000-0000-000000000101',
  '00000000-0000-0000-0000-000000000001',
  'Super Admin',
  'Acceso total al CRM inmobiliario.',
  '{
    "master_executive": true,
    "clients": true,
    "prospects": true,
    "projects": true,
    "units": true,
    "reservations": true,
    "contracts": true,
    "billing": true,
    "collections": true,
    "commissions": true,
    "documents": true,
    "settings": true
  }'::jsonb
) on conflict (company_id, name) do update set
  description = excluded.description,
  permissions = excluded.permissions,
  updated_at = now();

insert into public.users (
  id,
  auth_user_id,
  company_id,
  role_id,
  full_name,
  email,
  phone,
  position,
  status
) values (
  '00000000-0000-0000-0000-000000000201',
  null,
  '00000000-0000-0000-0000-000000000001',
  '00000000-0000-0000-0000-000000000101',
  'Administrador Checkbot',
  'admin@checkbotcrm.com',
  '809-000-0000',
  'Administrador',
  'active'
) on conflict (company_id, email) do update set
  role_id = excluded.role_id,
  full_name = excluded.full_name,
  phone = excluded.phone,
  position = excluded.position,
  status = excluded.status,
  updated_at = now();
