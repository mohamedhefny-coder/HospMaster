-- Fix clinic patient inserts so the workspace trigger uses the actual service
-- column (for example pediatrics_clinic), not the literal text "service".
-- Run this migration once after 20261209_clinic_patients.sql.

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

drop trigger if exists clinic_patients_assign_workspace
  on public.clinic_patients;
create trigger clinic_patients_assign_workspace
  before insert or update on public.clinic_patients
  for each row
  execute function public.assign_insert_workspace('service');

notify pgrst, 'reload schema';
