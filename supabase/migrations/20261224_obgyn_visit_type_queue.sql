-- Add billing visit type and daily queue number to OB/GYN patient visits.
-- Run after 20261223_prefer_owned_service_workspace.sql.

alter table public.obgyn_patients
  add column if not exists visit_kind text,
  add column if not exists queue_number integer;

alter table public.obgyn_patients
  drop constraint if exists obgyn_patients_visit_kind_check,
  drop constraint if exists obgyn_patients_queue_number_check;

alter table public.obgyn_patients
  add constraint obgyn_patients_visit_kind_check
    check (
      visit_kind is null
      or visit_kind in ('examination', 'follow_up', 'free')
    ),
  add constraint obgyn_patients_queue_number_check
    check (queue_number is null or queue_number > 0);

with numbered_patients as (
  select
    id,
    row_number() over (
      partition by workspace_id, (created_at at time zone 'Africa/Cairo')::date
      order by created_at, id
    )::integer as queue_number
  from public.obgyn_patients
  where queue_number is null
)
update public.obgyn_patients patient
set queue_number = numbered_patients.queue_number
from numbered_patients
where patient.id = numbered_patients.id;

create index if not exists obgyn_patients_workspace_queue_idx
  on public.obgyn_patients (workspace_id, queue_number);

notify pgrst, 'reload schema';
