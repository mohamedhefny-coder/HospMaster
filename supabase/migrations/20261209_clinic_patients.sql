-- Persist pediatric and specialty clinic patient forms in each service workspace.
-- Run after 20261203_service_workspaces.sql and 20261205_specialty_clinics.sql.

create table if not exists public.clinic_patients (
  id uuid primary key default gen_random_uuid(),
  service text not null check (
    service in (
      'pediatrics_clinic',
      'bariatric_surgery_clinic',
      'internal_medicine_clinic',
      'nutrition_clinic'
    )
  ),
  patient_name text not null,
  details jsonb not null default '{}'::jsonb,
  workspace_id uuid not null references public.service_workspaces (id),
  created_by uuid references auth.users (id) on delete set null
    default auth.uid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists clinic_patients_service_created_idx
  on public.clinic_patients (service, created_at desc);

alter table public.clinic_patients enable row level security;
revoke all on public.clinic_patients from public, anon;
grant select, insert, update, delete on public.clinic_patients to authenticated;

drop policy if exists "clinic_patients_select" on public.clinic_patients;
drop policy if exists "clinic_patients_insert" on public.clinic_patients;
drop policy if exists "clinic_patients_update" on public.clinic_patients;
drop policy if exists "clinic_patients_delete" on public.clinic_patients;

create policy "clinic_patients_select" on public.clinic_patients
  for select to authenticated
  using (public.has_service_workspace(service, workspace_id));
create policy "clinic_patients_insert" on public.clinic_patients
  for insert to authenticated
  with check (public.has_service_workspace(service, workspace_id));
create policy "clinic_patients_update" on public.clinic_patients
  for update to authenticated
  using (public.has_service_workspace(service, workspace_id))
  with check (public.has_service_workspace(service, workspace_id));
create policy "clinic_patients_delete" on public.clinic_patients
  for delete to authenticated
  using (public.has_service_workspace(service, workspace_id));

drop trigger if exists clinic_patients_assign_workspace
  on public.clinic_patients;
create trigger clinic_patients_assign_workspace
  before insert or update on public.clinic_patients
  for each row
  execute function public.assign_insert_workspace('service');

notify pgrst, 'reload schema';
