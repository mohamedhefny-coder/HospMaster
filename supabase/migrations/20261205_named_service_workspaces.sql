-- Add human-readable service names and allow admins to assign users to a
-- named workspace or create a new one while granting access.
-- Run after 20261203_service_workspaces.sql.

alter table public.service_workspaces
  add column if not exists display_name text not null default '';

update public.service_workspaces workspace
set display_name = department.name
from public.surgery_departments department
where workspace.display_name = ''
  and workspace.service = 'surgery_department_' || department.id::text;

drop function if exists public.admin_resolve_service_access(uuid, uuid);
drop function if exists public.admin_grant_service(text, text);

create or replace function public.admin_resolve_service_access(
  p_access_id uuid,
  p_workspace_id uuid default null,
  p_display_name text default null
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
    insert into public.service_workspaces (service, display_name, created_by)
    values (
      requested_service,
      coalesce(nullif(btrim(p_display_name), ''), ''),
      auth.uid()
    )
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
  p_service text,
  p_workspace_id uuid default null,
  p_display_name text default null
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
begin
  if not public.is_app_admin() then
    raise exception 'Only admins can grant service access.'
      using errcode = '42501';
  end if;

  if p_workspace_id is null then
    insert into public.service_workspaces (service, display_name, created_by)
    values (
      p_service,
      coalesce(nullif(btrim(p_display_name), ''), ''),
      auth.uid()
    )
    returning id, code into target_workspace, target_code;
  else
    select id, code into target_workspace, target_code
    from public.service_workspaces
    where id = p_workspace_id
      and service = p_service;
    if target_workspace is null then
      raise exception 'Selected code does not belong to this service.';
    end if;
  end if;

  select id into target_access
  from public.service_access
  where lower(email) = target_email and service = p_service
  for update;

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

revoke all on function public.admin_resolve_service_access(uuid, uuid, text)
  from public, anon;
revoke all on function public.admin_grant_service(text, text, uuid, text)
  from public, anon;
grant execute on function public.admin_resolve_service_access(uuid, uuid, text)
  to authenticated;
grant execute on function public.admin_grant_service(text, text, uuid, text)
  to authenticated;

notify pgrst, 'reload schema';
