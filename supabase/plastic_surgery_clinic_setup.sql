-- Paste into Supabase Dashboard > SQL Editor and run once.
-- Prerequisite: 20261203_service_workspaces.sql, 20261205_specialty_clinics.sql
-- and 20261205_named_service_workspaces.sql must already be applied.
-- Combines, in order: clinic_patients, add_clinic_specialties,
-- plastic_surgery_photo_gallery.

-- 1) clinic_patients table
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
create or replace function public.assign_insert_workspace()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  service_key text;
begin
  if tg_op = 'UPDATE' then
    new.workspace_id := old.workspace_id;
    return new;
  end if;

  if tg_argv[0] = 'department' then
    service_key := public.surgery_service_for_department(new.department);
  elsif tg_argv[0] = 'service' then
    service_key := new.service;
  else
    service_key := tg_argv[0];
  end if;
  new.workspace_id := public.current_workspace_id(service_key);
  return new;
end;
$$;

create trigger clinic_patients_assign_workspace
  before insert or update on public.clinic_patients
  for each row
  execute function public.assign_insert_workspace('service');

-- 2) New clinics
alter table public.service_access
  drop constraint if exists service_access_service_check;

alter table public.service_access
  add constraint service_access_service_check check (
    service in (
      'general_surgery',
      'oncology_surgery',
      'pediatric_surgery',
      'neurosurgery',
      'orthopedic_surgery',
      'urology_surgery',
      'vascular_surgery',
      'cardiothoracic_surgery',
      'plastic_surgery',
      'ent_surgery',
      'ophthalmology_surgery',
      'maxillofacial_surgery',
      'obgyn_clinic',
      'pediatrics_clinic',
      'bariatric_surgery_clinic',
      'internal_medicine_clinic',
      'nutrition_clinic',
      'plastic_surgery_clinic',
      'cardiovascular_clinic',
      'dermatology_clinic',
      'neurosurgery_clinic',
      'other_waiting_lists'
    )
    or service ~ '^surgery_department_[0-9a-fA-F-]{36}$'
  );

insert into public.service_workspaces (service, is_legacy, display_name)
select clinic.service, true, clinic.display_name
from (
  values
    ('plastic_surgery_clinic', 'عيادة جراحة التجميل'),
    ('cardiovascular_clinic', 'عيادة القلب والأوعية الدموية'),
    ('dermatology_clinic', 'عيادة الجلدية'),
    ('neurosurgery_clinic', 'عيادة جراحة المخ والأعصاب')
) as clinic(service, display_name)
where not exists (
  select 1
  from public.service_workspaces workspace
  where workspace.service = clinic.service
    and workspace.is_legacy
);

alter table public.clinic_patients
  drop constraint if exists clinic_patients_service_check;

alter table public.clinic_patients
  add constraint clinic_patients_service_check check (
    service in (
      'pediatrics_clinic',
      'bariatric_surgery_clinic',
      'internal_medicine_clinic',
      'nutrition_clinic',
      'plastic_surgery_clinic',
      'cardiovascular_clinic',
      'dermatology_clinic',
      'neurosurgery_clinic'
    )
  );

-- 3) Private before/after photo bucket
insert into storage.buckets (id, name, public)
values (
  'plastic_surgery_patient_images',
  'plastic_surgery_patient_images',
  false
)
on conflict (id) do nothing;

drop policy if exists "plastic_surgery_patient_images_all"
  on storage.objects;
create policy "plastic_surgery_patient_images_all"
  on storage.objects
  for all to authenticated
  using (
    bucket_id = 'plastic_surgery_patient_images'
    and (storage.foldername(name))[1] = 'workspaces'
    and public.has_service_workspace(
      'plastic_surgery_clinic',
      public.safe_workspace_uuid((storage.foldername(name))[2])
    )
  )
  with check (
    bucket_id = 'plastic_surgery_patient_images'
    and (storage.foldername(name))[1] = 'workspaces'
    and public.has_service_workspace(
      'plastic_surgery_clinic',
      public.safe_workspace_uuid((storage.foldername(name))[2])
    )
  );

notify pgrst, 'reload schema';

-- Allow clinic-specific saved suggestions in custom_field_options.
alter table public.custom_field_options
  drop constraint if exists custom_field_options_service_check;
alter table public.custom_field_options
  add constraint custom_field_options_service_check
  check (
    service in (
      'general_surgery',
      'oncology_surgery',
      'obgyn_clinic',
      'pediatrics_clinic',
      'bariatric_surgery_clinic',
      'internal_medicine_clinic',
      'nutrition_clinic',
      'plastic_surgery_clinic',
      'cardiovascular_clinic',
      'dermatology_clinic',
      'neurosurgery_clinic'
    )
    or service ~ '^surgery_department_[0-9a-fA-F-]{36}$'
  );
