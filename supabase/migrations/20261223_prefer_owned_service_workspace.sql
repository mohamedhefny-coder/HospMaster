-- Prefer the workspace owned by the signed-in user when legacy or duplicate
-- service-access rows match the same identity.
-- Run after 20261222_manager_service_workspaces.sql.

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
  join public.service_workspaces service_workspace
    on service_workspace.id = access.workspace_id
  where access.service = p_service
    and access.status = 'approved'
    and (
      access.user_id = auth.uid()
      or lower(access.email) = lower(coalesce(auth.jwt() ->> 'email', ''))
    )
  order by
    (service_workspace.owner_access_id = access.id) desc nulls last,
    (access.user_id = auth.uid()) desc nulls last,
    access.requested_at desc,
    access.id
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

create or replace function public.workspace_members(p_service text)
returns table (
  access_id uuid,
  email text,
  full_name text,
  is_owner boolean,
  is_me boolean,
  can_view_accounts boolean
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  workspace uuid;
  my_email text := lower(coalesce(auth.jwt() ->> 'email', ''));
begin
  if auth.uid() is null or public.is_suspended() then
    raise exception 'Account is not authorized.' using errcode = '42501';
  end if;

  workspace := public.current_workspace_id(p_service);
  if workspace is null then
    raise exception 'No approved workspace.' using errcode = '42501';
  end if;

  return query
  select
    access.id,
    access.email,
    coalesce(
      nullif(user_info.raw_user_meta_data ->> 'full_name', ''),
      nullif(user_info.raw_user_meta_data ->> 'name', ''),
      access.requester_name
    ),
    access.id = service_workspace.owner_access_id,
    (access.user_id = auth.uid() or lower(access.email) = my_email),
    access.can_view_accounts
  from public.service_access access
  join public.service_workspaces service_workspace
    on service_workspace.id = access.workspace_id
  left join lateral (
    select candidate.raw_user_meta_data
    from auth.users candidate
    where candidate.id = access.user_id
      or lower(candidate.email::text) = lower(access.email)
    order by (candidate.id = access.user_id) desc nulls last
    limit 1
  ) user_info on true
  where access.workspace_id = workspace
    and access.status = 'approved'
  order by
    (access.id = service_workspace.owner_access_id) desc nulls last,
    access.workspace_joined_at,
    access.requested_at,
    access.id;
end;
$$;

notify pgrst, 'reload schema';
