-- Repair missing OB/GYN per-visit vitals columns.

alter table public.obgyn_visits
  add column if not exists pulse integer,
  add column if not exists hemoglobin numeric,
  add column if not exists fundal_height numeric,
  add column if not exists fetal_heart_rate integer,
  add column if not exists presentation text not null default '',
  add column if not exists edema text not null default '',
  add column if not exists urine_protein text not null default '';

notify pgrst, 'reload schema';
