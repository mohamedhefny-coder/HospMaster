-- Per-visit pulse and hemoglobin, and fundal height recorded with ultrasounds.

alter table public.obgyn_visits
  add column if not exists pulse integer,
  add column if not exists hemoglobin numeric;

alter table public.obgyn_ultrasounds
  add column if not exists fundal_height numeric;
