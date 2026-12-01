-- Patient address for OB/GYN files.
-- Run after 20261129_obgyn_patients.sql.

alter table public.obgyn_patients
  add column if not exists address text not null default '';

notify pgrst, 'reload schema';
