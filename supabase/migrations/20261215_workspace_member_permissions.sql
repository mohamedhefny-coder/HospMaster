-- Account management: lets the owner of a service workspace see the other
-- subscribers who share it and choose who may open the Statistics and Revenue
-- tabs. The owner is the earliest approved member of the workspace.
-- Run after 20261205_named_service_workspaces.sql.

alter table public.service_access
  add column if not exists can_view_accounts boolean not null default true;

create or replace function public.workspace_owner_access_id(p_workspace_id uuid)
returns uuid
language sql
stable
security definer
set search_path = public
as $$
  select id
  from public.service_access
  where workspace_id = p_workspace_id
    and status = 'approved'
  order by requested_at, id
  limit 1
$$;

create or replace function public.workspace_members(p_service text)
returns table (
  access_id uuid,
  email text,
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
  workspace uuid := public.current_workspace_id(p_service);
  owner_id uuid := public.workspace_owner_access_id(workspace);
  my_email text := lower(coalesce(auth.jwt() ->> 'email', ''));
begin
  return query
  select
    access.id,
    access.email,
    access.id = owner_id,
    lower(access.email) = my_email,
    access.can_view_accounts
  from public.service_access access
  where access.workspace_id = workspace
    and access.status = 'approved'
  order by (access.id = owner_id) desc, access.requested_at, access.id;
end;
$$;

create or replace function public.set_member_accounts_permission(
  p_access_id uuid,
  p_allowed boolean
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  target_workspace uuid;
  owner_id uuid;
  my_email text := lower(coalesce(auth.jwt() ->> 'email', ''));
begin
  select workspace_id into target_workspace
  from public.service_access
  where id = p_access_id;
  if target_workspace is null then
    raise exception 'Subscriber not found.';
  end if;

  owner_id := public.workspace_owner_access_id(target_workspace);
  if p_access_id = owner_id then
    raise exception 'The owner always has access to the accounts.';
  end if;

  if not public.is_app_admin() and not exists (
    select 1
    from public.service_access
    where id = owner_id
      and (user_id = auth.uid() or lower(email) = my_email)
  ) then
    raise exception 'Only the workspace owner can change permissions.'
      using errcode = '42501';
  end if;

  update public.service_access
  set can_view_accounts = p_allowed
  where id = p_access_id;
end;
$$;

create or replace function public.my_accounts_permission(p_service text)
returns boolean
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  my_email text := lower(coalesce(auth.jwt() ->> 'email', ''));
  allowed boolean;
begin
  if public.is_app_admin() then
    return true;
  end if;
  select access.can_view_accounts or access.id = public.workspace_owner_access_id(access.workspace_id)
  into allowed
  from public.service_access access
  where access.service = p_service
    and access.status = 'approved'
    and (access.user_id = auth.uid() or lower(access.email) = my_email)
  order by access.requested_at
  limit 1;
  return coalesce(allowed, true);
end;
$$;

revoke all on function public.workspace_owner_access_id(uuid) from public, anon;
revoke all on function public.workspace_members(text) from public, anon;
revoke all on function public.set_member_accounts_permission(uuid, boolean)
  from public, anon;
revoke all on function public.my_accounts_permission(text) from public, anon;
grant execute on function public.workspace_members(text) to authenticated;
grant execute on function public.set_member_accounts_permission(uuid, boolean)
  to authenticated;
grant execute on function public.my_accounts_permission(text) to authenticated;

notify pgrst, 'reload schema';
