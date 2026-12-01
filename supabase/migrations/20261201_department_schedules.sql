-- Monthly schedule images (emergency, inpatient, clinics) per surgery department.
-- Run after 20261129_surgery_departments.sql. Images are stored in the
-- existing surgery_patient_files bucket under patients/<department>/.

create table if not exists public.department_schedules (
  id uuid primary key default gen_random_uuid(),
  department text not null check (length(btrim(department)) > 0),
  month date not null check (month = date_trunc('month', month)::date),
  section text not null check (section in ('emergency', 'inpatient', 'clinics')),
  image_path text not null,
  created_by uuid references auth.users (id) on delete set null
    default auth.uid(),
  created_at timestamptz not null default now()
);

create index if not exists department_schedules_lookup_idx
  on public.department_schedules (department, month);

alter table public.department_schedules enable row level security;

revoke all on public.department_schedules from public, anon;
grant select, insert, delete on public.department_schedules to authenticated;

drop policy if exists "department_schedules_select" on public.department_schedules;
drop policy if exists "department_schedules_insert" on public.department_schedules;
drop policy if exists "department_schedules_delete" on public.department_schedules;

create policy "department_schedules_select" on public.department_schedules
  for select to authenticated
  using (public.has_service(public.surgery_service_for_department(department)));

create policy "department_schedules_insert" on public.department_schedules
  for insert to authenticated
  with check (
    public.has_service(public.surgery_service_for_department(department))
  );

create policy "department_schedules_delete" on public.department_schedules
  for delete to authenticated
  using (public.has_service(public.surgery_service_for_department(department)));

notify pgrst, 'reload schema';
