-- Admin account controls: detailed user directory, suspend (freeze) and delete.
-- A suspended user can still sign in, but every service check fails so no
-- data is readable or writable until an admin lifts the suspension.
-- Run after 20261203_service_workspaces.sql and 20261127_admin_user_directory.sql.

create table if not exists public.account_status (
  user_id uuid primary key references auth.users (id) on delete cascade,
  suspended boolean not null default false,
  suspended_at timestamptz,
  suspended_by uuid references auth.users (id) on delete set null
);

alter table public.account_status enable row level security;
revoke all on public.account_status from anon, authenticated;

create or replace function public.is_suspended()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(
    (select s.suspended from public.account_status s where s.user_id = auth.uid()),
    false
  )
$$;

create or replace function public.my_account_suspended()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select public.is_suspended()
$$;

-- Service checks now fail for suspended accounts (admins are never frozen).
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
  select public.is_app_admin() or (
    not public.is_suspended()
    and exists (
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
  )
$$;

create or replace function public.has_service(p_service text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select public.is_app_admin() or (
    not public.is_suspended()
    and exists (
      select 1
      from public.service_access access
      where access.service = p_service
        and access.status = 'approved'
        and (
          access.user_id = auth.uid()
          or lower(access.email) = lower(coalesce(auth.jwt() ->> 'email', ''))
        )
    )
  )
$$;

create or replace function public.admin_list_users_detailed()
returns table (
  user_id uuid,
  email text,
  full_name text,
  phone text,
  provider text,
  created_at timestamptz,
  email_confirmed_at timestamptz,
  last_seen_at timestamptz,
  suspended boolean
)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not public.is_app_admin() then
    raise exception 'Only admins can list users.' using errcode = '42501';
  end if;
  return query
    select u.id,
           lower(u.email::text),
           coalesce(
             u.raw_user_meta_data ->> 'full_name',
             u.raw_user_meta_data ->> 'name'
           ),
           coalesce(nullif(u.phone, ''), u.raw_user_meta_data ->> 'phone'),
           u.raw_app_meta_data ->> 'provider',
           u.created_at,
           u.email_confirmed_at,
           greatest(p.last_seen_at, u.last_sign_in_at),
           coalesce(s.suspended, false)
    from auth.users u
    left join public.user_presence p on p.user_id = u.id
    left join public.account_status s on s.user_id = u.id
    where u.email is not null
    order by lower(u.email::text);
end;
$$;

create or replace function public.admin_set_suspended(
  p_user_id uuid,
  p_suspended boolean
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_app_admin() then
    raise exception 'Only admins can suspend accounts.' using errcode = '42501';
  end if;
  if p_user_id = auth.uid() then
    raise exception 'You cannot suspend your own account.' using errcode = '42501';
  end if;
  insert into public.account_status (user_id, suspended, suspended_at, suspended_by)
  values (
    p_user_id,
    p_suspended,
    case when p_suspended then now() end,
    case when p_suspended then auth.uid() end
  )
  on conflict (user_id) do update
    set suspended = excluded.suspended,
        suspended_at = excluded.suspended_at,
        suspended_by = excluded.suspended_by;
end;
$$;

create or replace function public.admin_delete_user(p_user_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  target_email text;
begin
  if not public.is_app_admin() then
    raise exception 'Only admins can delete accounts.' using errcode = '42501';
  end if;
  if p_user_id = auth.uid() then
    raise exception 'You cannot delete your own account.' using errcode = '42501';
  end if;
  select lower(email::text) into target_email from auth.users where id = p_user_id;
  if exists (
    select 1 from auth.users
    where id = p_user_id and raw_app_meta_data ->> 'role' = 'admin'
  ) then
    raise exception 'Admin accounts cannot be deleted here.' using errcode = '42501';
  end if;
  delete from public.service_access
  where user_id = p_user_id
     or (target_email is not null and lower(email) = target_email);
  delete from auth.users where id = p_user_id;
end;
$$;

revoke all on function public.is_suspended() from public, anon;
revoke all on function public.my_account_suspended() from public, anon;
revoke all on function public.admin_list_users_detailed() from public, anon;
revoke all on function public.admin_set_suspended(uuid, boolean) from public, anon;
revoke all on function public.admin_delete_user(uuid) from public, anon;
grant execute on function public.is_suspended() to authenticated;
grant execute on function public.my_account_suspended() to authenticated;
grant execute on function public.admin_list_users_detailed() to authenticated;
grant execute on function public.admin_set_suspended(uuid, boolean) to authenticated;
grant execute on function public.admin_delete_user(uuid) to authenticated;

notify pgrst, 'reload schema';
