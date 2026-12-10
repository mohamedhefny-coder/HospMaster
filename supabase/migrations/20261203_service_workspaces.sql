-- Isolate every service's data by a manager-assigned workspace code.
-- Existing approved users and records remain together in a legacy workspace
-- for each service. Run after all preceding migrations in this directory.

create table if not exists public.service_workspaces (
  id uuid primary key default gen_random_uuid(),
  service text not null,
  code text not null unique,
  is_legacy boolean not null default false,
  created_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default now()
);

create unique index if not exists service_workspaces_legacy_service_idx
  on public.service_workspaces (service)
  where is_legacy;
create unique index if not exists service_workspaces_id_service_idx
  on public.service_workspaces (id, service);

create or replace function public.new_service_workspace_code()
returns text
language plpgsql
volatile
security definer
set search_path = public
as $$
declare
  candidate text;
begin
  loop
    candidate := 'HM-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 12));
    exit when not exists (
      select 1 from public.service_workspaces where code = candidate
    );
  end loop;
  return candidate;
end;
$$;

alter table public.service_workspaces
  alter column code set default public.new_service_workspace_code();

insert into public.service_workspaces (service, is_legacy)
select services.service, true
from (
  select unnest(array[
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
  ]) as service
  union
  select service from public.service_access
  union
  select public.surgery_service_for_department(id::text)
  from public.surgery_departments
) as services
where not exists (
  select 1
  from public.service_workspaces existing
  where existing.service = services.service and existing.is_legacy
);

alter table public.service_access
  add column if not exists workspace_id uuid
  references public.service_workspaces (id);

update public.service_access access
set workspace_id = workspace.id
from public.service_workspaces workspace
where access.workspace_id is null
  and access.status = 'approved'
  and workspace.service = access.service
  and workspace.is_legacy;

alter table public.service_access
  drop constraint if exists service_access_approved_workspace_check;
alter table public.service_access
  drop constraint if exists service_access_workspace_service_fkey;
alter table public.service_access
  add constraint service_access_approved_workspace_check
  check (status <> 'approved' or workspace_id is not null);
alter table public.service_access
  add constraint service_access_workspace_service_fkey
  foreign key (workspace_id, service)
  references public.service_workspaces (id, service);
create index if not exists service_access_workspace_idx
  on public.service_access (workspace_id, service, status);

alter table public.surgery_patients
  add column if not exists workspace_id uuid
  references public.service_workspaces (id);
update public.surgery_patients patient
set workspace_id = workspace.id
from public.service_workspaces workspace
where patient.workspace_id is null
  and workspace.service = public.surgery_service_for_department(patient.department)
  and workspace.is_legacy;

alter table public.department_schedules
  add column if not exists workspace_id uuid
  references public.service_workspaces (id);
update public.department_schedules schedule
set workspace_id = workspace.id
from public.service_workspaces workspace
where schedule.workspace_id is null
  and workspace.service = public.surgery_service_for_department(schedule.department)
  and workspace.is_legacy;

alter table public.obgyn_patients
  add column if not exists workspace_id uuid
  references public.service_workspaces (id);
update public.obgyn_patients patient
set workspace_id = workspace.id
from public.service_workspaces workspace
where patient.workspace_id is null
  and workspace.service = 'obgyn_clinic'
  and workspace.is_legacy;

alter table public.obgyn_visits
  add column if not exists workspace_id uuid
  references public.service_workspaces (id);
update public.obgyn_visits visit
set workspace_id = patient.workspace_id
from public.obgyn_patients patient
where visit.workspace_id is null
  and visit.patient_id = patient.id;

alter table public.obgyn_ultrasounds
  add column if not exists workspace_id uuid
  references public.service_workspaces (id);
update public.obgyn_ultrasounds scan
set workspace_id = patient.workspace_id
from public.obgyn_patients patient
where scan.workspace_id is null
  and scan.patient_id = patient.id;

alter table public.pediatric_surgery_waiting_patients
  add column if not exists workspace_id uuid
  references public.service_workspaces (id);
update public.pediatric_surgery_waiting_patients patient
set workspace_id = workspace.id
from public.service_workspaces workspace
where patient.workspace_id is null
  and workspace.service = 'pediatric_surgery'
  and workspace.is_legacy;

alter table public.pediatric_surgery_doctors
  add column if not exists workspace_id uuid
  references public.service_workspaces (id);
update public.pediatric_surgery_doctors doctor
set workspace_id = workspace.id
from public.service_workspaces workspace
where doctor.workspace_id is null
  and workspace.service = 'pediatric_surgery'
  and workspace.is_legacy;

alter table public.waiting_lists
  add column if not exists workspace_id uuid
  references public.service_workspaces (id);
update public.waiting_lists list
set workspace_id = workspace.id
from public.service_workspaces workspace
where list.workspace_id is null
  and workspace.service = 'other_waiting_lists'
  and workspace.is_legacy;

alter table public.waiting_list_doctors
  add column if not exists workspace_id uuid
  references public.service_workspaces (id);
update public.waiting_list_doctors doctor
set workspace_id = list.workspace_id
from public.waiting_lists list
where doctor.workspace_id is null
  and doctor.list_id = list.id;

alter table public.waiting_list_patients
  add column if not exists workspace_id uuid
  references public.service_workspaces (id);
update public.waiting_list_patients patient
set workspace_id = list.workspace_id
from public.waiting_lists list
where patient.workspace_id is null
  and patient.list_id = list.id;

create table if not exists public.custom_field_options (
  id uuid primary key default gen_random_uuid(),
  field text not null,
  value text not null check (length(btrim(value)) > 0),
  created_at timestamptz not null default now()
);
alter table public.custom_field_options enable row level security;
grant select, insert on public.custom_field_options to authenticated;

alter table public.custom_field_options
  add column if not exists service text;
alter table public.custom_field_options
  add column if not exists workspace_id uuid
  references public.service_workspaces (id);
drop index if exists public.custom_field_options_field_value_idx;

update public.custom_field_options cfo
set service = case
  when left(cfo.field, 6) = 'obgyn_' then 'obgyn_clinic'
  else 'general_surgery'
end
where cfo.service is null;

update public.custom_field_options cfo
set workspace_id = workspace.id
from public.service_workspaces workspace
where cfo.workspace_id is null
  and cfo.service = workspace.service
  and workspace.is_legacy;

insert into public.custom_field_options (field, value, service, workspace_id, created_at)
select cfo.field, cfo.value, 'oncology_surgery', workspace.id, cfo.created_at
from public.custom_field_options cfo
join public.service_workspaces workspace
  on workspace.service = 'oncology_surgery'
 and workspace.is_legacy
where cfo.service = 'general_surgery'
  and not exists (
    select 1
    from public.custom_field_options existing
    where existing.field = cfo.field
      and lower(existing.value) = lower(cfo.value)
      and existing.workspace_id = workspace.id
  );

alter table public.custom_field_options
  alter column service set not null,
  alter column workspace_id set not null;
alter table public.custom_field_options
  drop constraint if exists custom_field_options_service_check;
alter table public.custom_field_options
  drop constraint if exists custom_field_options_workspace_service_fkey;
alter table public.custom_field_options
  add constraint custom_field_options_service_check
  check (
    service in ('general_surgery', 'oncology_surgery', 'obgyn_clinic')
    or service ~ '^surgery_department_[0-9a-fA-F-]{36}$'
  );
alter table public.custom_field_options
  add constraint custom_field_options_workspace_service_fkey
  foreign key (workspace_id, service)
  references public.service_workspaces (id, service);
create unique index if not exists custom_field_options_workspace_field_value_idx
  on public.custom_field_options (workspace_id, field, lower(value));

alter table public.surgery_patients alter column workspace_id set not null;
alter table public.department_schedules alter column workspace_id set not null;
alter table public.obgyn_patients alter column workspace_id set not null;
alter table public.obgyn_visits alter column workspace_id set not null;
alter table public.obgyn_ultrasounds alter column workspace_id set not null;
alter table public.pediatric_surgery_waiting_patients alter column workspace_id set not null;
alter table public.pediatric_surgery_doctors alter column workspace_id set not null;
alter table public.waiting_lists alter column workspace_id set not null;
alter table public.waiting_list_doctors alter column workspace_id set not null;
alter table public.waiting_list_patients alter column workspace_id set not null;

alter table public.obgyn_visits
  drop constraint if exists obgyn_visits_patient_workspace_fkey;
alter table public.obgyn_ultrasounds
  drop constraint if exists obgyn_ultrasounds_patient_workspace_fkey;
alter table public.waiting_list_doctors
  drop constraint if exists waiting_list_doctors_list_workspace_fkey;
alter table public.waiting_list_patients
  drop constraint if exists waiting_list_patients_list_workspace_fkey;
alter table public.obgyn_patients
  drop constraint if exists obgyn_patients_id_workspace_key;
alter table public.waiting_lists
  drop constraint if exists waiting_lists_id_workspace_key;

alter table public.obgyn_patients
  add constraint obgyn_patients_id_workspace_key unique (id, workspace_id);
alter table public.obgyn_visits
  add constraint obgyn_visits_patient_workspace_fkey
  foreign key (patient_id, workspace_id)
  references public.obgyn_patients (id, workspace_id)
  on delete cascade;
alter table public.obgyn_ultrasounds
  add constraint obgyn_ultrasounds_patient_workspace_fkey
  foreign key (patient_id, workspace_id)
  references public.obgyn_patients (id, workspace_id)
  on delete cascade;
alter table public.waiting_lists
  add constraint waiting_lists_id_workspace_key unique (id, workspace_id);
alter table public.waiting_list_doctors
  add constraint waiting_list_doctors_list_workspace_fkey
  foreign key (list_id, workspace_id)
  references public.waiting_lists (id, workspace_id)
  on delete cascade;
alter table public.waiting_list_patients
  add constraint waiting_list_patients_list_workspace_fkey
  foreign key (list_id, workspace_id)
  references public.waiting_lists (id, workspace_id)
  on delete cascade;

drop index if exists public.pediatric_surgery_doctors_name_idx;
create unique index if not exists pediatric_surgery_doctors_workspace_name_idx
  on public.pediatric_surgery_doctors (workspace_id, lower(name));
drop index if exists public.waiting_lists_name_idx;
create unique index if not exists waiting_lists_workspace_name_idx
  on public.waiting_lists (workspace_id, lower(name));

create or replace function public.current_workspace_id(p_service text)
returns uuid
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  workspace uuid;
begin
  select access.workspace_id
  into workspace
  from public.service_access access
  where access.service = p_service
    and access.status = 'approved'
    and access.workspace_id is not null
    and (
      access.user_id = auth.uid()
      or lower(access.email) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  order by access.requested_at
  limit 1;

  if workspace is not null then
    return workspace;
  end if;

  if public.is_app_admin() then
    select id into workspace
    from public.service_workspaces
    where service = p_service
    order by is_legacy desc, created_at
    limit 1;
    return workspace;
  end if;

  raise exception 'No approved workspace for service %', p_service
    using errcode = '42501';
end;
$$;

create or replace function public.has_service_workspace(
  p_service text,
  p_workspace_id uuid
)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select public.is_app_admin() or exists (
    select 1
    from public.service_access access
    where access.service = p_service
      and access.workspace_id = p_workspace_id
      and access.status = 'approved'
      and (
        access.user_id = auth.uid()
        or lower(access.email) = lower(coalesce(auth.jwt() ->> 'email', ''))
      )
  )
$$;

create or replace function public.has_service(p_service text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select public.is_app_admin() or exists (
    select 1
    from public.service_access access
    where access.service = p_service
      and access.status = 'approved'
      and (
        access.user_id = auth.uid()
        or lower(access.email) = lower(coalesce(auth.jwt() ->> 'email', ''))
      )
  )
$$;

create or replace function public.safe_workspace_uuid(p_value text)
returns uuid
language sql
immutable
set search_path = public
as $$
  select case
    when p_value ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
      then p_value::uuid
    else null
  end
$$;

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

create or replace function public.assign_child_workspace()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  parent_workspace uuid;
begin
  if tg_op = 'UPDATE' then
    new.workspace_id := old.workspace_id;
    return new;
  end if;

  if tg_argv[0] = 'patient' then
    select workspace_id into parent_workspace
    from public.obgyn_patients
    where id = new.patient_id;
  elsif tg_argv[0] = 'waiting_list' then
    select workspace_id into parent_workspace
    from public.waiting_lists
    where id = new.list_id;
  end if;

  if parent_workspace is null then
    raise exception 'Parent record is not available in a workspace'
      using errcode = '42501';
  end if;
  new.workspace_id := parent_workspace;
  return new;
end;
$$;

drop trigger if exists surgery_patients_workspace on public.surgery_patients;
create trigger surgery_patients_workspace
  before insert or update on public.surgery_patients
  for each row execute function public.assign_insert_workspace('department');
drop trigger if exists department_schedules_workspace on public.department_schedules;
create trigger department_schedules_workspace
  before insert or update on public.department_schedules
  for each row execute function public.assign_insert_workspace('department');
drop trigger if exists obgyn_patients_workspace on public.obgyn_patients;
create trigger obgyn_patients_workspace
  before insert or update on public.obgyn_patients
  for each row execute function public.assign_insert_workspace('obgyn_clinic');
drop trigger if exists obgyn_visits_workspace on public.obgyn_visits;
create trigger obgyn_visits_workspace
  before insert or update on public.obgyn_visits
  for each row execute function public.assign_child_workspace('patient');
drop trigger if exists obgyn_ultrasounds_workspace on public.obgyn_ultrasounds;
create trigger obgyn_ultrasounds_workspace
  before insert or update on public.obgyn_ultrasounds
  for each row execute function public.assign_child_workspace('patient');
drop trigger if exists pediatric_waiting_patients_workspace
  on public.pediatric_surgery_waiting_patients;
create trigger pediatric_waiting_patients_workspace
  before insert or update on public.pediatric_surgery_waiting_patients
  for each row execute function public.assign_insert_workspace('pediatric_surgery');
drop trigger if exists pediatric_surgery_doctors_workspace
  on public.pediatric_surgery_doctors;
create trigger pediatric_surgery_doctors_workspace
  before insert or update on public.pediatric_surgery_doctors
  for each row execute function public.assign_insert_workspace('pediatric_surgery');
drop trigger if exists waiting_lists_workspace on public.waiting_lists;
create trigger waiting_lists_workspace
  before insert or update on public.waiting_lists
  for each row execute function public.assign_insert_workspace('other_waiting_lists');
drop trigger if exists waiting_list_doctors_workspace on public.waiting_list_doctors;
create trigger waiting_list_doctors_workspace
  before insert or update on public.waiting_list_doctors
  for each row execute function public.assign_child_workspace('waiting_list');
drop trigger if exists waiting_list_patients_workspace on public.waiting_list_patients;
create trigger waiting_list_patients_workspace
  before insert or update on public.waiting_list_patients
  for each row execute function public.assign_child_workspace('waiting_list');
create or replace function public.assign_custom_option_workspace()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if tg_op = 'UPDATE' then
    new.workspace_id := old.workspace_id;
    new.service := old.service;
    return new;
  end if;
  new.workspace_id := public.current_workspace_id(new.service);
  return new;
end;
$$;
drop trigger if exists custom_field_options_workspace on public.custom_field_options;
create trigger custom_field_options_workspace
  before insert or update on public.custom_field_options
  for each row execute function public.assign_custom_option_workspace();

create or replace function public.admin_resolve_service_access(
  p_access_id uuid,
  p_workspace_id uuid default null
)
returns table (workspace_id uuid, workspace_code text)
language plpgsql
security definer
set search_path = public
as $$
declare
  requested_service text;
  selected_workspace uuid;
  selected_code text;
begin
  if not public.is_app_admin() then
    raise exception 'Only admins can approve service access.'
      using errcode = '42501';
  end if;

  select service into requested_service
  from public.service_access
  where id = p_access_id
  for update;
  if requested_service is null then
    raise exception 'Service request not found.';
  end if;

  if p_workspace_id is null then
    insert into public.service_workspaces (service, created_by)
    values (requested_service, auth.uid())
    returning id, code into selected_workspace, selected_code;
  else
    select id, code into selected_workspace, selected_code
    from public.service_workspaces
    where id = p_workspace_id
      and service = requested_service;
    if selected_workspace is null then
      raise exception 'Selected code does not belong to this service.';
    end if;
  end if;

  update public.service_access
  set status = 'approved',
      workspace_id = selected_workspace,
      decided_at = now(),
      decided_by = auth.uid()
  where id = p_access_id;

  return query select selected_workspace, selected_code;
end;
$$;

create or replace function public.admin_grant_service(
  p_email text,
  p_service text
)
returns table (workspace_id uuid, workspace_code text)
language plpgsql
security definer
set search_path = public
as $$
declare
  target_email text := lower(btrim(p_email));
  target_workspace uuid;
  target_code text;
  target_access uuid;
  target_status text;
begin
  if not public.is_app_admin() then
    raise exception 'Only admins can grant service access.'
      using errcode = '42501';
  end if;

  select access.id, access.status, access.workspace_id
  into target_access, target_status, target_workspace
  from public.service_access access
  where lower(access.email) = target_email and access.service = p_service;

  if target_status = 'approved' and target_workspace is not null then
    select code into target_code
    from public.service_workspaces
    where id = target_workspace;
    return query select target_workspace, target_code;
    return;
  end if;

  insert into public.service_workspaces (service, created_by)
  values (p_service, auth.uid())
  returning id, code into target_workspace, target_code;

  if target_access is null then
    insert into public.service_access (
      email, service, status, workspace_id, decided_at, decided_by
    )
    values (
      target_email, p_service, 'approved', target_workspace, now(), auth.uid()
    );
  else
    update public.service_access
    set status = 'approved',
        workspace_id = target_workspace,
        decided_at = now(),
        decided_by = auth.uid()
    where id = target_access;
  end if;

  return query select target_workspace, target_code;
end;
$$;

revoke all on function public.new_service_workspace_code() from public, anon;
revoke all on function public.current_workspace_id(text) from public, anon;
revoke all on function public.has_service_workspace(text, uuid) from public, anon;
revoke all on function public.safe_workspace_uuid(text) from public, anon;
revoke all on function public.assign_insert_workspace() from public, anon;
revoke all on function public.assign_child_workspace() from public, anon;
revoke all on function public.assign_custom_option_workspace() from public, anon;
revoke all on function public.admin_resolve_service_access(uuid, uuid) from public, anon;
revoke all on function public.admin_grant_service(text, text) from public, anon;
grant execute on function public.current_workspace_id(text) to authenticated;
grant execute on function public.has_service_workspace(text, uuid) to authenticated;
grant execute on function public.safe_workspace_uuid(text) to authenticated;
grant execute on function public.admin_resolve_service_access(uuid, uuid) to authenticated;
grant execute on function public.admin_grant_service(text, text) to authenticated;

alter table public.service_workspaces enable row level security;
drop policy if exists "service_workspaces_select" on public.service_workspaces;
create policy "service_workspaces_select" on public.service_workspaces
  for select to authenticated
  using (
    public.is_app_admin()
    or exists (
      select 1 from public.service_access access
      where access.workspace_id = service_workspaces.id
        and access.status = 'approved'
        and (
          access.user_id = auth.uid()
          or lower(access.email) = lower(coalesce(auth.jwt() ->> 'email', ''))
        )
    )
  );
revoke all on public.service_workspaces from public, anon;
grant select on public.service_workspaces to authenticated;

drop policy if exists "service_access_insert" on public.service_access;
create policy "service_access_insert" on public.service_access
  for insert to authenticated
  with check (
    public.is_app_admin()
    or (
      status = 'pending'
      and workspace_id is null
      and user_id = auth.uid()
      and lower(email) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  );

drop policy if exists "surgery_patients_select" on public.surgery_patients;
drop policy if exists "surgery_patients_insert" on public.surgery_patients;
drop policy if exists "surgery_patients_update" on public.surgery_patients;
drop policy if exists "surgery_patients_delete" on public.surgery_patients;
create policy "surgery_patients_select" on public.surgery_patients
  for select to authenticated
  using (public.has_service_workspace(
    public.surgery_service_for_department(department), workspace_id
  ));
create policy "surgery_patients_insert" on public.surgery_patients
  for insert to authenticated
  with check (public.has_service_workspace(
    public.surgery_service_for_department(department), workspace_id
  ));
create policy "surgery_patients_update" on public.surgery_patients
  for update to authenticated
  using (public.has_service_workspace(
    public.surgery_service_for_department(department), workspace_id
  ))
  with check (public.has_service_workspace(
    public.surgery_service_for_department(department), workspace_id
  ));
create policy "surgery_patients_delete" on public.surgery_patients
  for delete to authenticated
  using (public.has_service_workspace(
    public.surgery_service_for_department(department), workspace_id
  ));

drop policy if exists "department_schedules_select" on public.department_schedules;
drop policy if exists "department_schedules_insert" on public.department_schedules;
drop policy if exists "department_schedules_delete" on public.department_schedules;
create policy "department_schedules_select" on public.department_schedules
  for select to authenticated
  using (public.has_service_workspace(
    public.surgery_service_for_department(department), workspace_id
  ));
create policy "department_schedules_insert" on public.department_schedules
  for insert to authenticated
  with check (public.has_service_workspace(
    public.surgery_service_for_department(department), workspace_id
  ));
create policy "department_schedules_delete" on public.department_schedules
  for delete to authenticated
  using (public.has_service_workspace(
    public.surgery_service_for_department(department), workspace_id
  ));

drop policy if exists "obgyn_patients_select" on public.obgyn_patients;
drop policy if exists "obgyn_patients_insert" on public.obgyn_patients;
drop policy if exists "obgyn_patients_update_images" on public.obgyn_patients;
drop policy if exists "obgyn_patients_delete" on public.obgyn_patients;
create policy "obgyn_patients_select" on public.obgyn_patients
  for select to authenticated
  using (public.has_service_workspace('obgyn_clinic', workspace_id));
create policy "obgyn_patients_insert" on public.obgyn_patients
  for insert to authenticated
  with check (
    public.has_service_workspace('obgyn_clinic', workspace_id)
    and created_by = auth.uid()
  );
create policy "obgyn_patients_update_images" on public.obgyn_patients
  for update to authenticated
  using (public.has_service_workspace('obgyn_clinic', workspace_id))
  with check (public.has_service_workspace('obgyn_clinic', workspace_id));
create policy "obgyn_patients_delete" on public.obgyn_patients
  for delete to authenticated
  using (public.has_service_workspace('obgyn_clinic', workspace_id));

drop policy if exists "obgyn_visits_select" on public.obgyn_visits;
drop policy if exists "obgyn_visits_insert" on public.obgyn_visits;
drop policy if exists "obgyn_visits_delete" on public.obgyn_visits;
create policy "obgyn_visits_select" on public.obgyn_visits
  for select to authenticated
  using (public.has_service_workspace('obgyn_clinic', workspace_id));
create policy "obgyn_visits_insert" on public.obgyn_visits
  for insert to authenticated
  with check (public.has_service_workspace('obgyn_clinic', workspace_id));
create policy "obgyn_visits_delete" on public.obgyn_visits
  for delete to authenticated
  using (public.has_service_workspace('obgyn_clinic', workspace_id));

drop policy if exists "obgyn_ultrasounds_select" on public.obgyn_ultrasounds;
drop policy if exists "obgyn_ultrasounds_insert" on public.obgyn_ultrasounds;
drop policy if exists "obgyn_ultrasounds_delete" on public.obgyn_ultrasounds;
create policy "obgyn_ultrasounds_select" on public.obgyn_ultrasounds
  for select to authenticated
  using (public.has_service_workspace('obgyn_clinic', workspace_id));
create policy "obgyn_ultrasounds_insert" on public.obgyn_ultrasounds
  for insert to authenticated
  with check (public.has_service_workspace('obgyn_clinic', workspace_id));
create policy "obgyn_ultrasounds_delete" on public.obgyn_ultrasounds
  for delete to authenticated
  using (public.has_service_workspace('obgyn_clinic', workspace_id));

drop policy if exists "pediatric_waiting_all"
  on public.pediatric_surgery_waiting_patients;
create policy "pediatric_waiting_all"
  on public.pediatric_surgery_waiting_patients
  for all to authenticated
  using (public.has_service_workspace('pediatric_surgery', workspace_id))
  with check (public.has_service_workspace('pediatric_surgery', workspace_id));

drop policy if exists "pediatric_doctors_select" on public.pediatric_surgery_doctors;
drop policy if exists "pediatric_doctors_insert" on public.pediatric_surgery_doctors;
drop policy if exists "pediatric_doctors_update" on public.pediatric_surgery_doctors;
drop policy if exists "pediatric_doctors_delete" on public.pediatric_surgery_doctors;
create policy "pediatric_doctors_select" on public.pediatric_surgery_doctors
  for select to authenticated
  using (public.has_service_workspace('pediatric_surgery', workspace_id));
create policy "pediatric_doctors_insert" on public.pediatric_surgery_doctors
  for insert to authenticated
  with check (public.has_service_workspace('pediatric_surgery', workspace_id));
create policy "pediatric_doctors_update" on public.pediatric_surgery_doctors
  for update to authenticated
  using (public.is_app_admin() and public.has_service_workspace('pediatric_surgery', workspace_id))
  with check (public.is_app_admin() and public.has_service_workspace('pediatric_surgery', workspace_id));
create policy "pediatric_doctors_delete" on public.pediatric_surgery_doctors
  for delete to authenticated
  using (public.is_app_admin() and public.has_service_workspace('pediatric_surgery', workspace_id));

drop policy if exists "waiting_lists_select" on public.waiting_lists;
drop policy if exists "waiting_lists_admin_insert" on public.waiting_lists;
drop policy if exists "waiting_lists_admin_update" on public.waiting_lists;
drop policy if exists "waiting_lists_admin_delete" on public.waiting_lists;
create policy "waiting_lists_select" on public.waiting_lists
  for select to authenticated
  using (public.has_service_workspace('other_waiting_lists', workspace_id));
create policy "waiting_lists_admin_insert" on public.waiting_lists
  for insert to authenticated
  with check (
    public.is_app_admin()
    and public.has_service_workspace('other_waiting_lists', workspace_id)
  );
create policy "waiting_lists_admin_update" on public.waiting_lists
  for update to authenticated
  using (
    public.is_app_admin()
    and public.has_service_workspace('other_waiting_lists', workspace_id)
  )
  with check (
    public.is_app_admin()
    and public.has_service_workspace('other_waiting_lists', workspace_id)
  );
create policy "waiting_lists_admin_delete" on public.waiting_lists
  for delete to authenticated
  using (
    public.is_app_admin()
    and public.has_service_workspace('other_waiting_lists', workspace_id)
  );

drop policy if exists "waiting_list_doctors_select" on public.waiting_list_doctors;
drop policy if exists "waiting_list_doctors_admin_insert" on public.waiting_list_doctors;
drop policy if exists "waiting_list_doctors_admin_update" on public.waiting_list_doctors;
drop policy if exists "waiting_list_doctors_admin_delete" on public.waiting_list_doctors;
create policy "waiting_list_doctors_select" on public.waiting_list_doctors
  for select to authenticated
  using (public.has_service_workspace('other_waiting_lists', workspace_id));
create policy "waiting_list_doctors_admin_insert" on public.waiting_list_doctors
  for insert to authenticated
  with check (
    public.is_app_admin()
    and public.has_service_workspace('other_waiting_lists', workspace_id)
  );
create policy "waiting_list_doctors_admin_update" on public.waiting_list_doctors
  for update to authenticated
  using (
    public.is_app_admin()
    and public.has_service_workspace('other_waiting_lists', workspace_id)
  )
  with check (
    public.is_app_admin()
    and public.has_service_workspace('other_waiting_lists', workspace_id)
  );
create policy "waiting_list_doctors_admin_delete" on public.waiting_list_doctors
  for delete to authenticated
  using (
    public.is_app_admin()
    and public.has_service_workspace('other_waiting_lists', workspace_id)
  );

drop policy if exists "waiting_list_patients_all" on public.waiting_list_patients;
create policy "waiting_list_patients_all" on public.waiting_list_patients
  for all to authenticated
  using (public.has_service_workspace('other_waiting_lists', workspace_id))
  with check (public.has_service_workspace('other_waiting_lists', workspace_id));

drop policy if exists "custom_field_options_select" on public.custom_field_options;
drop policy if exists "custom_field_options_insert" on public.custom_field_options;
create policy "custom_field_options_select" on public.custom_field_options
  for select to authenticated
  using (public.has_service_workspace(service, workspace_id));
create policy "custom_field_options_insert" on public.custom_field_options
  for insert to authenticated
  with check (public.has_service_workspace(service, workspace_id));

drop policy if exists "surgery_patient_files_all" on storage.objects;
create policy "surgery_patient_files_all" on storage.objects
  for all to authenticated
  using (
    bucket_id = 'surgery_patient_files'
    and (
      (
        (storage.foldername(name))[1] = 'workspaces'
        and (storage.foldername(name))[3] = 'patients'
        and public.has_service_workspace(
          public.surgery_service_for_department((storage.foldername(name))[4]),
          public.safe_workspace_uuid((storage.foldername(name))[2])
        )
      )
      or (
        (storage.foldername(name))[1] = 'patients'
        and public.has_service_workspace(
          public.surgery_service_for_department((storage.foldername(name))[2]),
          (
            select id from public.service_workspaces
            where service = public.surgery_service_for_department((storage.foldername(name))[2])
              and is_legacy
          )
        )
      )
    )
  )
  with check (
    bucket_id = 'surgery_patient_files'
    and (storage.foldername(name))[1] = 'workspaces'
    and (storage.foldername(name))[3] = 'patients'
    and public.has_service_workspace(
      public.surgery_service_for_department((storage.foldername(name))[4]),
      public.safe_workspace_uuid((storage.foldername(name))[2])
    )
  );

drop policy if exists "pediatric_surgery_patient_images_all" on storage.objects;
create policy "pediatric_surgery_patient_images_all" on storage.objects
  for all to authenticated
  using (
    bucket_id = 'pediatric_surgery_patient_images'
    and (
      (
        (storage.foldername(name))[1] = 'workspaces'
        and public.has_service_workspace(
          'pediatric_surgery', public.safe_workspace_uuid((storage.foldername(name))[2])
        )
      )
      or (
        (storage.foldername(name))[1] = 'patients'
        and public.has_service_workspace(
          'pediatric_surgery',
          (select id from public.service_workspaces
           where service = 'pediatric_surgery' and is_legacy)
        )
      )
    )
  )
  with check (
    bucket_id = 'pediatric_surgery_patient_images'
    and (storage.foldername(name))[1] = 'workspaces'
    and public.has_service_workspace(
      'pediatric_surgery', public.safe_workspace_uuid((storage.foldername(name))[2])
    )
  );

drop policy if exists "waiting_list_patient_images_all" on storage.objects;
create policy "waiting_list_patient_images_all" on storage.objects
  for all to authenticated
  using (
    bucket_id = 'waiting_list_patient_images'
    and (
      (
        (storage.foldername(name))[1] = 'workspaces'
        and public.has_service_workspace(
          'other_waiting_lists', public.safe_workspace_uuid((storage.foldername(name))[2])
        )
      )
      or (
        (storage.foldername(name))[1] = 'patients'
        and public.has_service_workspace(
          'other_waiting_lists',
          (select id from public.service_workspaces
           where service = 'other_waiting_lists' and is_legacy)
        )
      )
    )
  )
  with check (
    bucket_id = 'waiting_list_patient_images'
    and (storage.foldername(name))[1] = 'workspaces'
    and public.has_service_workspace(
      'other_waiting_lists', public.safe_workspace_uuid((storage.foldername(name))[2])
    )
  );

drop policy if exists "obgyn_patient_images_all" on storage.objects;
create policy "obgyn_patient_images_all" on storage.objects
  for all to authenticated
  using (
    bucket_id = 'obgyn_patient_images'
    and (
      (
        (storage.foldername(name))[1] = 'workspaces'
        and public.has_service_workspace(
          'obgyn_clinic', public.safe_workspace_uuid((storage.foldername(name))[2])
        )
      )
      or (
        (storage.foldername(name))[1] <> 'workspaces'
        and public.has_service_workspace(
          'obgyn_clinic',
          (select id from public.service_workspaces
           where service = 'obgyn_clinic' and is_legacy)
        )
      )
    )
  )
  with check (
    bucket_id = 'obgyn_patient_images'
    and (storage.foldername(name))[1] = 'workspaces'
    and public.has_service_workspace(
      'obgyn_clinic', public.safe_workspace_uuid((storage.foldername(name))[2])
    )
  );

notify pgrst, 'reload schema';
