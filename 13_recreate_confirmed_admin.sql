-- CHECKBOT Inmobiliario
-- Recrear administrador funcional en Supabase Auth + public.users.
-- Ejecutar una sola vez en Supabase SQL Editor.

create extension if not exists pgcrypto;

do $$
declare
  v_old_auth_user_id uuid := 'c8f49f39-2f19-45b1-983c-361bcecdbfbb';
  v_new_auth_user_id uuid := gen_random_uuid();
  v_company_id uuid := '00000000-0000-0000-0000-000000000001';
  v_role_id uuid := '00000000-0000-0000-0000-000000000101';
  v_public_user_id uuid := '00000000-0000-0000-0000-000000000201';
  v_email text := 'admin.checkbot.crm@gmail.com';
  v_password text := 'CheckbotAdmin2026!';
begin
  delete from auth.identities
  where user_id = v_old_auth_user_id
     or email = v_email;

  delete from auth.sessions
  where user_id = v_old_auth_user_id;

  delete from auth.refresh_tokens
  where user_id = v_old_auth_user_id::text;

  delete from auth.users
  where id = v_old_auth_user_id
     or email = v_email;

  insert into auth.users (
    id,
    instance_id,
    aud,
    role,
    email,
    encrypted_password,
    email_confirmed_at,
    invited_at,
    confirmation_token,
    confirmation_sent_at,
    recovery_token,
    recovery_sent_at,
    email_change_token_new,
    email_change,
    email_change_sent_at,
    last_sign_in_at,
    raw_app_meta_data,
    raw_user_meta_data,
    is_super_admin,
    created_at,
    updated_at,
    phone,
    phone_confirmed_at,
    phone_change,
    phone_change_token,
    phone_change_sent_at,
    email_change_token_current,
    email_change_confirm_status,
    banned_until,
    reauthentication_token,
    reauthentication_sent_at,
    is_sso_user,
    deleted_at,
    is_anonymous
  ) values (
    v_new_auth_user_id,
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    v_email,
    crypt(v_password, gen_salt('bf')),
    now(),
    null,
    '',
    null,
    '',
    null,
    '',
    '',
    null,
    null,
    '{"provider":"email","providers":["email"]}'::jsonb,
    '{"full_name":"Administrador Checkbot"}'::jsonb,
    false,
    now(),
    now(),
    null,
    null,
    '',
    '',
    null,
    '',
    0,
    null,
    '',
    null,
    false,
    null,
    false
  );

  insert into auth.identities (
    id,
    user_id,
    identity_data,
    provider,
    provider_id,
    last_sign_in_at,
    created_at,
    updated_at,
    email
  ) values (
    gen_random_uuid(),
    v_new_auth_user_id,
    jsonb_build_object(
      'sub', v_new_auth_user_id::text,
      'email', v_email,
      'email_verified', true,
      'phone_verified', false
    ),
    'email',
    v_new_auth_user_id::text,
    now(),
    now(),
    now(),
    v_email
  );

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
    v_company_id,
    'Checkbot Inmobiliario',
    'Checkbot Inmobiliario SRL',
    '000000000',
    '809-000-0000',
    v_email,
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
    v_role_id,
    v_company_id,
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
    v_public_user_id,
    v_new_auth_user_id,
    v_company_id,
    v_role_id,
    'Administrador Checkbot',
    v_email,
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

  raise notice 'CHECKBOT_ADMIN_EMAIL=%', v_email;
  raise notice 'CHECKBOT_ADMIN_PASSWORD=%', v_password;
  raise notice 'CHECKBOT_AUTH_USER_ID=%', v_new_auth_user_id;
  raise notice 'CHECKBOT_COMPANY_ID=%', v_company_id;
end $$;
