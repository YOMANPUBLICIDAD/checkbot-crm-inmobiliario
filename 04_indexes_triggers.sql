-- CHECKBOT Inmobiliario
-- 04_indexes_triggers.sql

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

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
