-- Shared, user-added surgery departments and their service-access entries.
-- Run after 20261118_service_access.sql and 20261025_surgery_patient_files.sql.

create table if not exists public.surgery_departments (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  created_at timestamptz not null default now()
);

create unique index if not exists surgery_departments_name_idx
  on public.surgery_departments (lower(name));

alter table public.surgery_departments enable row level security;

drop policy if exists "surgery_departments_select" on public.surgery_departments;
drop policy if exists "surgery_departments_admin_insert" on public.surgery_departments;
create policy "surgery_departments_select" on public.surgery_departments
  for select to authenticated using (true);
create policy "surgery_departments_admin_insert" on public.surgery_departments
  for insert to authenticated with check (public.is_app_admin());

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
      'other_waiting_lists'
    )
    or service ~ '^surgery_department_[0-9a-fA-F-]{36}$'
  );

create or replace function public.surgery_service_for_department(
  p_department text
)
returns text
language sql
immutable
set search_path = public
as $$
  select case p_department
    when 'general' then 'general_surgery'
    when 'oncology' then 'oncology_surgery'
    when 'pediatric' then 'pediatric_surgery'
    when 'neurosurgery' then 'neurosurgery'
    when 'orthopedic' then 'orthopedic_surgery'
    when 'urology' then 'urology_surgery'
    when 'vascular' then 'vascular_surgery'
    when 'cardiothoracic' then 'cardiothoracic_surgery'
    when 'plastic' then 'plastic_surgery'
    when 'ent' then 'ent_surgery'
    when 'ophthalmology' then 'ophthalmology_surgery'
    when 'maxillofacial' then 'maxillofacial_surgery'
    else 'surgery_department_' || p_department
  end
$$;

revoke all on function public.surgery_service_for_department(text)
  from public, anon;
grant execute on function public.surgery_service_for_department(text)
  to authenticated;

drop policy if exists "surgery_patients_select" on public.surgery_patients;
drop policy if exists "surgery_patients_insert" on public.surgery_patients;
drop policy if exists "surgery_patients_update" on public.surgery_patients;
drop policy if exists "surgery_patients_delete" on public.surgery_patients;

create policy "surgery_patients_select" on public.surgery_patients
  for select to authenticated
  using (public.has_service(public.surgery_service_for_department(department)));
create policy "surgery_patients_insert" on public.surgery_patients
  for insert to authenticated
  with check (public.has_service(public.surgery_service_for_department(department)));
create policy "surgery_patients_update" on public.surgery_patients
  for update to authenticated
  using (public.has_service(public.surgery_service_for_department(department)))
  with check (public.has_service(public.surgery_service_for_department(department)));
create policy "surgery_patients_delete" on public.surgery_patients
  for delete to authenticated
  using (public.has_service(public.surgery_service_for_department(department)));

drop policy if exists "surgery_patient_files_all" on storage.objects;
create policy "surgery_patient_files_all" on storage.objects
  for all to authenticated
  using (
    bucket_id = 'surgery_patient_files'
    and (
      (
        array_length(storage.foldername(name), 1) = 2
        and (storage.foldername(name))[1] = 'patients'
        and public.has_service(
          public.surgery_service_for_department((storage.foldername(name))[2])
        )
      )
      or (
        array_length(storage.foldername(name), 1) = 1
        and (storage.foldername(name))[1] = 'patients'
        and (
          public.has_service('general_surgery')
          or public.has_service('oncology_surgery')
        )
      )
    )
  )
  with check (
    bucket_id = 'surgery_patient_files'
    and array_length(storage.foldername(name), 1) = 2
    and (storage.foldername(name))[1] = 'patients'
    and public.has_service(
      public.surgery_service_for_department((storage.foldername(name))[2])
    )
  );

notify pgrst, 'reload schema';
