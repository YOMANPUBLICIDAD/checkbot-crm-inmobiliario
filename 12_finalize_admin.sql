-- CHECKBOT Inmobiliario
-- Ejecutar en Supabase SQL Editor para activar el usuario administrador creado por Auth.

update auth.users
set
  email_confirmed_at = coalesce(email_confirmed_at, now()),
  updated_at = now()
where id = 'c8f49f39-2f19-45b1-983c-361bcecdbfbb';

update auth.identities
set
  identity_data = jsonb_set(
    coalesce(identity_data, '{}'::jsonb),
    '{email_verified}',
    'true'::jsonb,
    true
  ),
  updated_at = now()
where user_id = 'c8f49f39-2f19-45b1-983c-361bcecdbfbb';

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
  'admin.checkbot.crm@gmail.com',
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
    "settings": true,
    "automations": true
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
  'c8f49f39-2f19-45b1-983c-361bcecdbfbb',
  '00000000-0000-0000-0000-000000000001',
  '00000000-0000-0000-0000-000000000101',
  'Administrador Checkbot',
  'admin.checkbot.crm@gmail.com',
  '809-000-0000',
  'Administrador',
  'active'
) on conflict (company_id, email) do update set
  auth_user_id = excluded.auth_user_id,
  role_id = excluded.role_id,
  full_name = excluded.full_name,
  phone = excluded.phone,
  position = excluded.position,
  status = excluded.status,
  updated_at = now();
