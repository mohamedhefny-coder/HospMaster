-- Follow-up visits (incl. antenatal card data) and ultrasound scans for OB/GYN
-- patients. Run after 20261201_obgyn_patient_images.sql (ultrasound images use
-- the obgyn_patient_images bucket).

create table if not exists public.obgyn_visits (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.obgyn_patients (id)
    on delete cascade,
  visit_date date not null default current_date,
  visit_type text not null default '',
  complaint text not null default '',
  bp text not null default '',
  weight numeric,
  gestational_days integer check (gestational_days >= 0),
  fundal_height numeric,
  fetal_heart_rate integer,
  presentation text not null default '',
  edema text not null default '',
  urine_protein text not null default '',
  next_visit date,
  notes text not null default '',
  created_by uuid references auth.users (id) on delete set null
    default auth.uid(),
  created_at timestamptz not null default now()
);

create index if not exists obgyn_visits_patient_idx
  on public.obgyn_visits (patient_id, visit_date);

create table if not exists public.obgyn_ultrasounds (
  id uuid primary key default gen_random_uuid(),
  patient_id uuid not null references public.obgyn_patients (id)
    on delete cascade,
  scan_date date not null default current_date,
  gestational_days integer check (gestational_days >= 0),
  bpd numeric,
  hc numeric,
  ac numeric,
  fl numeric,
  efw numeric,
  afi numeric,
  fetal_heart_rate integer,
  placenta text not null default '',
  presentation text not null default '',
  findings text not null default '',
  images jsonb not null default '[]'::jsonb,
  created_by uuid references auth.users (id) on delete set null
    default auth.uid(),
  created_at timestamptz not null default now()
);

create index if not exists obgyn_ultrasounds_patient_idx
  on public.obgyn_ultrasounds (patient_id, scan_date);

alter table public.obgyn_visits enable row level security;
alter table public.obgyn_ultrasounds enable row level security;

revoke all on public.obgyn_visits from public, anon;
revoke all on public.obgyn_ultrasounds from public, anon;
grant select, insert, delete on public.obgyn_visits to authenticated;
grant select, insert, delete on public.obgyn_ultrasounds to authenticated;

drop policy if exists "obgyn_visits_select" on public.obgyn_visits;
drop policy if exists "obgyn_visits_insert" on public.obgyn_visits;
drop policy if exists "obgyn_visits_delete" on public.obgyn_visits;
create policy "obgyn_visits_select" on public.obgyn_visits
  for select to authenticated using (public.has_service('obgyn_clinic'));
create policy "obgyn_visits_insert" on public.obgyn_visits
  for insert to authenticated with check (public.has_service('obgyn_clinic'));
create policy "obgyn_visits_delete" on public.obgyn_visits
  for delete to authenticated using (public.has_service('obgyn_clinic'));

drop policy if exists "obgyn_ultrasounds_select" on public.obgyn_ultrasounds;
drop policy if exists "obgyn_ultrasounds_insert" on public.obgyn_ultrasounds;
drop policy if exists "obgyn_ultrasounds_delete" on public.obgyn_ultrasounds;
create policy "obgyn_ultrasounds_select" on public.obgyn_ultrasounds
  for select to authenticated using (public.has_service('obgyn_clinic'));
create policy "obgyn_ultrasounds_insert" on public.obgyn_ultrasounds
  for insert to authenticated with check (public.has_service('obgyn_clinic'));
create policy "obgyn_ultrasounds_delete" on public.obgyn_ultrasounds
  for delete to authenticated using (public.has_service('obgyn_clinic'));

notify pgrst, 'reload schema';
