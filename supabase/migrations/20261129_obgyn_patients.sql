-- Shared patient records for the OB/GYN clinic.
-- Run after 20261118_service_access.sql.

create table if not exists public.obgyn_patients (
  id uuid primary key default gen_random_uuid(),
  patient_name text not null check (length(btrim(patient_name)) > 0),
  age text not null default '',
  phone text not null default '',
  blood_group text not null default '',
  visit_type text not null check (
    visit_type in ('Antenatal', 'Gynecology', 'Postnatal', 'Fertility')
  ),
  complaint text not null default '',
  gravida integer not null default 0 check (gravida >= 0),
  para integer not null default 0 check (para >= 0),
  abortions integer not null default 0 check (abortions >= 0),
  pregnant boolean not null default false,
  lmp date,
  bp text not null default '',
  weight text not null default '',
  hemoglobin text not null default '',
  history jsonb not null default '[]'::jsonb,
  drug_history text not null default '',
  operative_history text not null default '',
  notes text not null default '',
  created_by uuid references auth.users (id) on delete set null
    default auth.uid(),
  created_at timestamptz not null default now()
);

create index if not exists obgyn_patients_created_at_idx
  on public.obgyn_patients (created_at desc);

alter table public.obgyn_patients enable row level security;

revoke all on public.obgyn_patients from public, anon;
grant select, insert on public.obgyn_patients to authenticated;

drop policy if exists "obgyn_patients_select" on public.obgyn_patients;
drop policy if exists "obgyn_patients_insert" on public.obgyn_patients;

create policy "obgyn_patients_select" on public.obgyn_patients
  for select to authenticated
  using (public.has_service('obgyn_clinic'));

create policy "obgyn_patients_insert" on public.obgyn_patients
  for insert to authenticated
  with check (
    public.has_service('obgyn_clinic')
    and created_by = auth.uid()
  );
