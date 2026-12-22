-- Give the app manager a private code for every service, and allow each
-- workspace owner to manage subscribers on that code.
-- Run after 20261221_account_dashboard.sql.

create or replace function public.ensure_admin_service_workspaces(p_services text[])
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  service_key text;
  target public.service_access%rowtype;
  workspace uuid;
  owner_id uuid;
  replacement_owner uuid;
begin
  if auth.uid() is null
    or lower(coalesce(auth.jwt() ->> 'email', '')) = ''
    or not public.is_app_admin() then
    raise exception 'Only admins can create manager workspaces.'
      using errcode = '42501';
  end if;
  perform pg_advisory_xact_lock(hashtext(auth.uid()::text));

  foreach service_key in array coalesce(p_services, array[]::text[])
  loop
    select * into target
    from public.service_access
    where lower(email) = lower(coalesce(auth.jwt() ->> 'email', ''))
      and service = service_key
    for update;

    if target.id is not null
      and target.status = 'approved'
      and target.workspace_id is not null then
      select owner_access_id into owner_id
      from public.service_workspaces
      where id = target.workspace_id
      for update;

      if exists (
        select 1 from public.service_access
        where workspace_id = target.workspace_id
          and status = 'approved'
          and id <> target.id
      ) then
        if owner_id = target.id then
          select id into replacement_owner
          from public.service_access
          where workspace_id = target.workspace_id
            and status = 'approved'
            and id <> target.id
          order by workspace_joined_at nulls last, requested_at, id
          limit 1;
          update public.service_workspaces
          set owner_access_id = replacement_owner
          where id = target.workspace_id;
        end if;

        insert into public.service_workspaces (service, display_name, created_by)
        values (service_key, '', auth.uid())
        returning id into workspace;
        update public.service_access
        set user_id = auth.uid(),
            workspace_id = workspace,
            decided_at = now(),
            decided_by = auth.uid()
        where id = target.id;
      else
        update public.service_access
        set user_id = auth.uid()
        where id = target.id and user_id is distinct from auth.uid();
        update public.service_workspaces
        set owner_access_id = target.id
        where id = target.workspace_id and owner_access_id is null;
      end if;
    else
      insert into public.service_workspaces (service, display_name, created_by)
      values (service_key, '', auth.uid())
      returning id into workspace;

      if target.id is null then
        insert into public.service_access (
          user_id, email, service, status, workspace_id, decided_at, decided_by
        )
        values (
          auth.uid(),
          lower(coalesce(auth.jwt() ->> 'email', '')),
          service_key,
          'approved',
          workspace,
          now(),
          auth.uid()
        );
      else
        update public.service_access
        set user_id = auth.uid(),
            status = 'approved',
            workspace_id = workspace,
            decided_at = now(),
            decided_by = auth.uid()
        where id = target.id;
      end if;
    end if;
  end loop;
end;
$$;

create or replace function public.owner_add_workspace_member(
  p_email text,
  p_service text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  target_email text := lower(btrim(p_email));
  my_email text := lower(coalesce(auth.jwt() ->> 'email', ''));
  my_access_id uuid;
  workspace uuid;
  owner_id uuid;
  target_access public.service_access%rowtype;
  target_user uuid;
begin
  if auth.uid() is null or public.is_suspended() then
    raise exception 'Account is not authorized.' using errcode = '42501';
  end if;
  if target_email !~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$' then
    raise exception 'Enter a valid email address.';
  end if;

  select id, workspace_id into my_access_id, workspace
  from public.service_access
  where service = p_service and status = 'approved'
    and (user_id = auth.uid() or lower(email) = my_email)
  order by requested_at
  limit 1;
  select owner_access_id into owner_id
  from public.service_workspaces
  where id = workspace
  for update;
  if workspace is null or my_access_id is distinct from owner_id then
    raise exception 'Only the workspace owner can add subscribers.'
      using errcode = '42501';
  end if;

  select * into target_access
  from public.service_access
  where lower(email) = target_email and service = p_service
  for update;
  if target_access.id is not null
    and target_access.status = 'approved'
    and target_access.workspace_id = workspace then
    return;
  end if;
  if target_access.id is not null and target_access.status = 'approved' then
    raise exception 'This user already has access to a different code.';
  end if;

  select id into target_user
  from auth.users
  where lower(email::text) = target_email
  limit 1;

  if target_access.id is null then
    insert into public.service_access (
      user_id, email, service, status, workspace_id, decided_at, decided_by
    )
    values (
      target_user, target_email, p_service, 'approved', workspace, now(), auth.uid()
    );
  else
    update public.service_access
    set user_id = coalesce(target_access.user_id, target_user),
        email = target_email,
        status = 'approved',
        workspace_id = workspace,
        decided_at = now(),
        decided_by = auth.uid()
    where id = target_access.id;
  end if;
end;
$$;

create or replace function public.owner_remove_workspace_member(p_access_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  target public.service_access%rowtype;
  my_email text := lower(coalesce(auth.jwt() ->> 'email', ''));
  owner_id uuid;
begin
  if auth.uid() is null or public.is_suspended() then
    raise exception 'Account is not authorized.' using errcode = '42501';
  end if;

  select * into target
  from public.service_access
  where id = p_access_id and status = 'approved'
  for update;
  if target.id is null then raise exception 'Subscriber not found.'; end if;

  select owner_access_id into owner_id
  from public.service_workspaces
  where id = target.workspace_id
  for update;
  if not exists (
    select 1 from public.service_access
    where id = owner_id and status = 'approved'
      and (user_id = auth.uid() or lower(email) = my_email)
  ) then
    raise exception 'Only the workspace owner can remove subscribers.'
      using errcode = '42501';
  end if;
  if target.id = owner_id then
    raise exception 'The workspace owner cannot remove themselves.';
  end if;

  delete from public.service_access where id = target.id;
end;
$$;

revoke all on function public.ensure_admin_service_workspaces(text[])
  from public, anon;
revoke all on function public.owner_add_workspace_member(text, text)
  from public, anon;
revoke all on function public.owner_remove_workspace_member(uuid)
  from public, anon;
grant execute on function public.ensure_admin_service_workspaces(text[])
  to authenticated;
grant execute on function public.owner_add_workspace_member(text, text)
  to authenticated;
grant execute on function public.owner_remove_workspace_member(uuid)
  to authenticated;

notify pgrst, 'reload schema';
