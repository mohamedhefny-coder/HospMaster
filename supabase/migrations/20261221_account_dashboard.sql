-- Run after 20261215_workspace_member_permissions.sql and
-- 20261220_account_controls.sql. Shared clinical records are never deleted.

alter table public.service_access
  add column if not exists workspace_joined_at timestamptz;

update public.service_access
set workspace_joined_at = coalesce(decided_at, requested_at)
where status = 'approved' and workspace_joined_at is null;

create or replace function public.record_workspace_joined_at()
returns trigger
language plpgsql security definer
set search_path = public
as $$
begin
  if new.status = 'approved' then
    if tg_op = 'INSERT' then
      new.workspace_joined_at := coalesce(new.decided_at, new.requested_at, now());
    elsif old.status <> 'approved' or old.workspace_id is distinct from new.workspace_id then
      new.workspace_joined_at := case
        when new.decided_at is distinct from old.decided_at then coalesce(new.decided_at, now())
        else now()
      end;
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists service_access_record_joined_at on public.service_access;
create trigger service_access_record_joined_at
  before insert or update of status, workspace_id, decided_at on public.service_access
  for each row execute function public.record_workspace_joined_at();

alter table public.service_workspaces
  add column if not exists owner_access_id uuid
  references public.service_access(id) on delete set null;

update public.service_workspaces workspace
set owner_access_id = (
  select access.id
  from public.service_access access
  where access.workspace_id = workspace.id and access.status = 'approved'
  order by access.workspace_joined_at, access.requested_at, access.id
  limit 1
)
where workspace.owner_access_id is null;

create or replace function public.workspace_owner_access_id(p_workspace_id uuid)
returns uuid
language sql stable security definer
set search_path = public
as $$
  select owner_access_id from public.service_workspaces where id = p_workspace_id
$$;

create or replace function public.guard_workspace_owner()
returns trigger
language plpgsql security definer
set search_path = public
as $$
declare
  current_owner uuid;
begin
  if old.status <> 'approved' or old.workspace_id is null then
    if tg_op = 'DELETE' then return old; else return new; end if;
  end if;
  if tg_op = 'UPDATE' then
    if new.status = 'approved' and new.workspace_id = old.workspace_id then
      return new;
    end if;
  end if;
  select owner_access_id into current_owner
  from public.service_workspaces where id = old.workspace_id for update;
  if current_owner = old.id then
    if exists (
      select 1 from public.service_access
      where workspace_id = old.workspace_id and status = 'approved' and id <> old.id
    ) then
      raise exception 'Transfer workspace ownership before removing the owner.'
        using errcode = 'P0001';
    end if;
    update public.service_workspaces set owner_access_id = null
    where id = old.workspace_id;
  end if;
  if tg_op = 'DELETE' then return old; else return new; end if;
end;
$$;

create or replace function public.assign_workspace_owner()
returns trigger
language plpgsql security definer
set search_path = public
as $$
begin
  if new.status = 'approved' and new.workspace_id is not null then
    update public.service_workspaces set owner_access_id = new.id
    where id = new.workspace_id and owner_access_id is null;
  end if;
  return new;
end;
$$;

drop trigger if exists service_access_guard_owner on public.service_access;
create trigger service_access_guard_owner
  before update of status, workspace_id or delete on public.service_access
  for each row execute function public.guard_workspace_owner();
drop trigger if exists service_access_assign_owner on public.service_access;
create trigger service_access_assign_owner
  after insert or update of status, workspace_id on public.service_access
  for each row execute function public.assign_workspace_owner();

drop function if exists public.workspace_members(text);
create function public.workspace_members(p_service text)
returns table (
  access_id uuid, email text, full_name text, is_owner boolean,
  is_me boolean, can_view_accounts boolean
)
language plpgsql stable security definer
set search_path = public
as $$
declare
  workspace uuid;
  my_email text := lower(coalesce(auth.jwt() ->> 'email', ''));
begin
  if auth.uid() is null or public.is_suspended() then
    raise exception 'Account is not authorized.' using errcode = '42501';
  end if;
  select a.workspace_id into workspace
  from public.service_access a
  where a.service = p_service and a.status = 'approved'
    and (a.user_id = auth.uid() or lower(a.email) = my_email)
  limit 1;
  if workspace is null then
    raise exception 'No approved workspace.' using errcode = '42501';
  end if;
  return query
  select a.id, a.email,
    coalesce(nullif(u.raw_user_meta_data ->> 'full_name', ''),
             nullif(u.raw_user_meta_data ->> 'name', ''), a.requester_name),
    a.id = w.owner_access_id,
    (a.user_id = auth.uid() or lower(a.email) = my_email),
    a.can_view_accounts
  from public.service_access a
  join public.service_workspaces w on w.id = a.workspace_id
  left join lateral (
    select candidate.raw_user_meta_data
    from auth.users candidate
    where candidate.id = a.user_id or lower(candidate.email::text) = lower(a.email)
    order by (candidate.id = a.user_id) desc nulls last
    limit 1
  ) u on true
  where a.workspace_id = workspace and a.status = 'approved'
  order by (a.id = w.owner_access_id) desc, a.workspace_joined_at, a.requested_at, a.id;
end;
$$;

create or replace function public.transfer_workspace_owner(p_access_id uuid)
returns void
language plpgsql security definer
set search_path = public
as $$
declare
  target public.service_access%rowtype;
  current_owner uuid;
  my_email text := lower(coalesce(auth.jwt() ->> 'email', ''));
begin
  if auth.uid() is null or public.is_suspended() then
    raise exception 'Account is not authorized.' using errcode = '42501';
  end if;
  select * into target from public.service_access where id = p_access_id;
  if target.id is null or target.status <> 'approved' then
    raise exception 'Approved subscriber not found.';
  end if;
  select owner_access_id into current_owner from public.service_workspaces
  where id = target.workspace_id for update;
  if not exists (
    select 1 from public.service_access a
    where a.id = current_owner and a.status = 'approved'
      and (a.user_id = auth.uid() or lower(a.email) = my_email)
  ) then
    raise exception 'Only the owner can transfer ownership.' using errcode = '42501';
  end if;
  if target.id = current_owner or not exists (
    select 1 from public.service_access a
    where a.id = target.id and a.workspace_id = target.workspace_id and a.status = 'approved'
  ) then
    raise exception 'Select another approved subscriber.';
  end if;
  if not exists (
    select 1 from auth.users u
    left join public.account_status s on s.user_id = u.id
    where (u.id = target.user_id or lower(u.email::text) = lower(target.email))
      and not coalesce(s.suspended, false)
  ) then
    raise exception 'The new owner must be an active registered account.';
  end if;
  update public.service_workspaces set owner_access_id = target.id
  where id = target.workspace_id;
end;
$$;

create or replace function public.set_member_accounts_permission(p_access_id uuid, p_allowed boolean)
returns void
language plpgsql security definer
set search_path = public
as $$
declare
  target_workspace uuid;
  owner_id uuid;
  my_email text := lower(coalesce(auth.jwt() ->> 'email', ''));
begin
  if auth.uid() is null or public.is_suspended() then
    raise exception 'Account is not authorized.' using errcode = '42501';
  end if;
  select workspace_id into target_workspace from public.service_access
  where id = p_access_id and status = 'approved';
  if target_workspace is null then raise exception 'Subscriber not found.'; end if;
  select owner_access_id into owner_id from public.service_workspaces
  where id = target_workspace for update;
  if p_access_id = owner_id then raise exception 'The owner always has access.'; end if;
  if not public.is_app_admin() and not exists (
    select 1 from public.service_access
    where id = owner_id and status = 'approved'
      and (user_id = auth.uid() or lower(email) = my_email)
  ) then
    raise exception 'Only the workspace owner can change permissions.' using errcode = '42501';
  end if;
  update public.service_access set can_view_accounts = p_allowed
  where id = p_access_id and workspace_id = target_workspace and status = 'approved';
  if not found then raise exception 'Subscriber not found.'; end if;
end;
$$;

create or replace function public.my_accounts_permission(p_service text)
returns boolean
language sql stable security definer
set search_path = public
as $$
  select auth.uid() is not null and not public.is_suspended() and (
    public.is_app_admin() or exists (
      select 1 from public.service_access a
      join public.service_workspaces w on w.id = a.workspace_id
      where a.service = p_service and a.status = 'approved'
        and (a.user_id = auth.uid()
             or lower(a.email) = lower(coalesce(auth.jwt() ->> 'email', '')))
        and (a.can_view_accounts or a.id = w.owner_access_id)
    )
  )
$$;

create table if not exists public.account_management_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete set null,
  email text not null,
  kind text not null check (kind in ('delete_account', 'cancel_service')),
  access_id uuid references public.service_access(id) on delete set null,
  service text,
  status text not null default 'pending'
    check (status in ('pending', 'approved', 'rejected', 'withdrawn')),
  requested_at timestamptz not null default now(),
  decided_at timestamptz,
  decided_by uuid references auth.users(id) on delete set null
);
create unique index if not exists account_request_pending_delete
  on public.account_management_requests(user_id)
  where kind = 'delete_account' and status = 'pending';
create unique index if not exists account_request_pending_cancel
  on public.account_management_requests(access_id)
  where kind = 'cancel_service' and status = 'pending';
alter table public.account_management_requests enable row level security;
revoke all on public.account_management_requests from public, anon, authenticated;
grant select on public.account_management_requests to authenticated;
drop policy if exists account_requests_read on public.account_management_requests;
create policy account_requests_read on public.account_management_requests
  for select to authenticated using (user_id = auth.uid() or public.is_app_admin());

create or replace function public.request_account_deletion()
returns void
language plpgsql security definer
set search_path = public
as $$
declare
  my_email text := lower(coalesce(auth.jwt() ->> 'email', ''));
begin
  if auth.uid() is null or my_email = '' or public.is_app_admin() then
    raise exception 'This account cannot request deletion here.' using errcode = '42501';
  end if;
  insert into public.account_management_requests(user_id, email, kind)
  values (auth.uid(), my_email, 'delete_account')
  on conflict (user_id) where kind = 'delete_account' and status = 'pending'
  do nothing;
end;
$$;

create or replace function public.cancel_my_service(p_access_id uuid)
returns text
language plpgsql security definer
set search_path = public
as $$
declare
  access_row public.service_access%rowtype;
  current_owner uuid;
  my_email text := lower(coalesce(auth.jwt() ->> 'email', ''));
begin
  if auth.uid() is null or my_email = '' then
    raise exception 'Sign in first.' using errcode = '42501';
  end if;
  select * into access_row from public.service_access
  where id = p_access_id and status = 'approved'
    and (user_id = auth.uid() or lower(email) = my_email) for update;
  if access_row.id is null then
    raise exception 'Approved subscription not found.' using errcode = '42501';
  end if;
  select owner_access_id into current_owner from public.service_workspaces
  where id = access_row.workspace_id for update;
  if current_owner = access_row.id then
    insert into public.account_management_requests(user_id, email, kind, access_id, service)
    values (auth.uid(), my_email, 'cancel_service', access_row.id, access_row.service)
    on conflict (access_id) where kind = 'cancel_service' and status = 'pending'
    do nothing;
    return 'requested';
  end if;
  update public.account_management_requests set status = 'withdrawn'
  where access_id = access_row.id and kind = 'cancel_service' and status = 'pending';
  delete from public.service_access where id = access_row.id;
  return 'cancelled';
end;
$$;

create or replace function public.admin_resolve_account_request(p_request_id uuid, p_approve boolean)
returns void
language plpgsql security definer
set search_path = public
as $$
declare
  request_row public.account_management_requests%rowtype;
begin
  if not public.is_app_admin() then
    raise exception 'Only admins can review requests.' using errcode = '42501';
  end if;
  select * into request_row from public.account_management_requests
  where id = p_request_id and status = 'pending' for update;
  if request_row.id is null then raise exception 'Pending request not found.'; end if;
  if p_approve then
    if request_row.kind = 'delete_account' then
      if request_row.user_id is null then raise exception 'Account not found.'; end if;
      update public.account_management_requests set status = 'withdrawn'
      where id <> request_row.id and status = 'pending'
        and (user_id = request_row.user_id or lower(email) = lower(request_row.email));
      begin
        perform public.admin_delete_user(request_row.user_id);
      exception when foreign_key_violation then
        raise exception 'Account has dependent records or owned storage objects; resolve them before deletion.'
          using errcode = 'P0001';
      end;
      update public.account_management_requests set email = '[deleted]'
      where lower(email) = lower(request_row.email);
    else
      if request_row.access_id is null then raise exception 'Subscription not found.'; end if;
      delete from public.service_access
      where id = request_row.access_id and status = 'approved'
        and (user_id = request_row.user_id or lower(email) = lower(request_row.email));
      if not found then raise exception 'Subscription not found.'; end if;
    end if;
  end if;
  update public.account_management_requests
  set status = case when p_approve then 'approved' else 'rejected' end,
      decided_at = now(), decided_by = auth.uid()
  where id = p_request_id;
end;
$$;

revoke all on function public.workspace_members(text) from public, anon;
revoke all on function public.record_workspace_joined_at() from public, anon, authenticated;
revoke all on function public.guard_workspace_owner() from public, anon, authenticated;
revoke all on function public.assign_workspace_owner() from public, anon, authenticated;
revoke all on function public.transfer_workspace_owner(uuid) from public, anon;
revoke all on function public.set_member_accounts_permission(uuid, boolean) from public, anon;
revoke all on function public.my_accounts_permission(text) from public, anon;
revoke all on function public.request_account_deletion() from public, anon;
revoke all on function public.cancel_my_service(uuid) from public, anon;
revoke all on function public.admin_resolve_account_request(uuid, boolean) from public, anon;
grant execute on function public.workspace_members(text) to authenticated;
grant execute on function public.transfer_workspace_owner(uuid) to authenticated;
grant execute on function public.set_member_accounts_permission(uuid, boolean) to authenticated;
grant execute on function public.my_accounts_permission(text) to authenticated;
grant execute on function public.request_account_deletion() to authenticated;
grant execute on function public.cancel_my_service(uuid) to authenticated;
grant execute on function public.admin_resolve_account_request(uuid, boolean) to authenticated;
notify pgrst, 'reload schema';
