-- Store the father's blood group for OB/GYN patients.

alter table public.obgyn_patients
  add column if not exists father_blood_group text not null default '';
