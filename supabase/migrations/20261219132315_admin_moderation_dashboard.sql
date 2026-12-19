-- Secure platform administration, report triage, and member role management.

create schema if not exists private;

create or replace function private.is_platform_admin(p_super_admin_only boolean default false)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = (select auth.uid())
      and (
        p.is_super_admin
        or p.role = 'super_admin'
        or (not p_super_admin_only and p.role = 'admin')
      )
  );
$$;

revoke all on function private.is_platform_admin(boolean)
  from public, anon, authenticated;

create or replace function private.enforce_admin_announcement()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.status = 'announcement' then
    if (select auth.uid()) is null or not private.is_platform_admin(false) then
      raise exception 'Only platform administrators can publish admin posts'
        using errcode = '42501';
    end if;
  end if;
  return new;
end;
$$;

revoke all on function private.enforce_admin_announcement()
  from public, anon, authenticated;

drop trigger if exists enforce_admin_announcement on public.posts;
create trigger enforce_admin_announcement
  before insert or update of status on public.posts
  for each row execute function private.enforce_admin_announcement();

-- Bootstrap the requested account as the initial trusted platform administrator.
update public.profiles
set role = 'super_admin',
    is_super_admin = true
where lower(email) = lower('mahmoudeljraihy@gmail.com');

create index if not exists reports_status_created_at_idx
  on public.reports (status, created_at desc);

create or replace function public.admin_list_reports(p_status text default 'pending')
returns table (
  id text,
  reporter_uid uuid,
  reporter_name text,
  target_type text,
  target_id text,
  target_title text,
  target_owner_uid uuid,
  target_image_urls text[],
  reason text,
  details text,
  status text,
  created_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not private.is_platform_admin(false) then
    raise exception 'Not authorized to review reports' using errcode = '42501';
  end if;

  if p_status not in ('pending', 'reviewed', 'dismissed', 'all') then
    raise exception 'Invalid report status' using errcode = '22023';
  end if;

  return query
  select
    r.id,
    r.reporter_uid,
    coalesce(reporter.full_name, ''),
    r.target_type,
    r.target_id,
    case
      when r.target_type = 'user' then coalesce(target_user.full_name, 'Unknown user')
      else coalesce(target_post.title, 'Removed post')
    end,
    case
      when r.target_type = 'user' then target_user.id
      else target_post.owner_uid
    end,
    coalesce(target_post.image_urls, array[]::text[]),
    r.reason,
    r.details,
    r.status,
    r.created_at
  from public.reports r
  left join public.profiles reporter on reporter.id = r.reporter_uid
  left join public.profiles target_user
    on r.target_type = 'user' and target_user.id::text = r.target_id
  left join public.posts target_post
    on r.target_type = 'post' and target_post.id = r.target_id
  where p_status = 'all' or r.status = p_status
  order by r.created_at desc
  limit 250;
end;
$$;

create or replace function public.admin_list_members()
returns table (
  id uuid,
  full_name text,
  email text,
  photo_url text,
  role text,
  is_super_admin boolean,
  account_status text,
  created_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not private.is_platform_admin(false) then
    raise exception 'Not authorized to view administrators' using errcode = '42501';
  end if;

  return query
  select p.id, p.full_name, p.email, p.photo_url, p.role,
         p.is_super_admin, coalesce(p.account_status, 'active'), p.created_at
  from public.profiles p
  where p.is_super_admin or p.role in ('admin', 'super_admin')
  order by p.is_super_admin desc, p.full_name asc
  limit 250;
end;
$$;

create or replace function public.admin_search_members(p_query text)
returns table (
  id uuid,
  full_name text,
  email text,
  photo_url text,
  role text,
  is_super_admin boolean,
  account_status text,
  created_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_query text := lower(trim(coalesce(p_query, '')));
begin
  if not private.is_platform_admin(true) then
    raise exception 'Only a super administrator can add administrators'
      using errcode = '42501';
  end if;
  if length(v_query) < 3 then
    return;
  end if;

  return query
  select p.id, p.full_name, p.email, p.photo_url, p.role,
         p.is_super_admin, coalesce(p.account_status, 'active'), p.created_at
  from public.profiles p
  where lower(p.email) like '%' || v_query || '%'
     or lower(p.full_name) like '%' || v_query || '%'
  order by
    case when lower(p.email) = v_query then 0 else 1 end,
    p.full_name asc
  limit 25;
end;
$$;

create or replace function public.admin_set_member_admin(
  p_email text,
  p_enabled boolean
)
returns table (
  member_id uuid,
  member_name text,
  member_email text,
  is_admin boolean
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_target_id uuid;
begin
  if not private.is_platform_admin(true) then
    raise exception 'Only a super administrator can change administrator roles'
      using errcode = '42501';
  end if;

  select p.id into v_target_id
  from public.profiles p
  where lower(p.email) = lower(trim(coalesce(p_email, '')))
  limit 1;

  if v_target_id is null then
    raise exception 'No account found for that email' using errcode = 'P0002';
  end if;

  if exists (
    select 1 from public.profiles p
    where p.id = v_target_id and (p.is_super_admin or p.role = 'super_admin')
  ) then
    raise exception 'The primary super administrator cannot be changed here'
      using errcode = '42501';
  end if;

  update public.profiles p
  set role = case when p_enabled then 'admin' else 'user' end
  where p.id = v_target_id
  returning p.id, p.full_name, p.email, (p.role = 'admin')
  into member_id, member_name, member_email, is_admin;

  return next;
end;
$$;

create or replace function public.admin_moderate_report(
  p_report_id text,
  p_action text,
  p_reason text default ''
)
returns text[]
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_report public.reports%rowtype;
  v_images text[] := array[]::text[];
  v_uid uuid;
begin
  if not private.is_platform_admin(false) then
    raise exception 'Not authorized to moderate content' using errcode = '42501';
  end if;

  select r.* into v_report
  from public.reports r
  where r.id = p_report_id
  for update;

  if not found then
    raise exception 'Report not found' using errcode = 'P0002';
  end if;

  if p_action not in ('reviewed', 'dismissed', 'ban_user', 'delete_post') then
    raise exception 'Invalid moderation action' using errcode = '22023';
  end if;

  if p_action = 'ban_user' then
    if v_report.target_type <> 'user'
       or v_report.target_id !~* '^[0-9a-f-]{36}$' then
      raise exception 'This report does not reference a user'
        using errcode = '22023';
    end if;
    v_uid := v_report.target_id::uuid;
    if exists (
      select 1 from public.profiles p
      where p.id = v_uid and (p.is_super_admin or p.role = 'super_admin')
    ) then
      raise exception 'A super administrator cannot be suspended through reports'
        using errcode = '42501';
    end if;
    if exists (
      select 1 from public.profiles p
      where p.id = v_uid and p.role = 'admin'
    ) and not private.is_platform_admin(true) then
      raise exception 'Only a super administrator can suspend another administrator'
        using errcode = '42501';
    end if;
    update public.profiles p
    set account_status = 'banned_grace',
        ban_reason = coalesce(nullif(trim(p_reason), ''), v_report.reason),
        banned_at = now(),
        deletion_scheduled_at = now() + interval '14 days'
    where p.id = v_uid;
    if not found then
      raise exception 'Reported user no longer exists' using errcode = 'P0002';
    end if;
    update public.reports r set status = 'reviewed' where r.id = v_report.id;
  elsif p_action = 'delete_post' then
    if v_report.target_type <> 'post' then
      raise exception 'This report does not reference a post'
        using errcode = '22023';
    end if;
    select p.image_urls into v_images
    from public.posts p where p.id = v_report.target_id;
    delete from public.posts p where p.id = v_report.target_id;
    update public.reports r set status = 'reviewed' where r.id = v_report.id;
  else
    update public.reports r set status = p_action where r.id = v_report.id;
  end if;

  return coalesce(v_images, array[]::text[]);
end;
$$;

revoke all on function public.admin_list_reports(text)
  from public, anon, authenticated;
revoke all on function public.admin_list_members()
  from public, anon, authenticated;
revoke all on function public.admin_search_members(text)
  from public, anon, authenticated;
revoke all on function public.admin_set_member_admin(text, boolean)
  from public, anon, authenticated;
revoke all on function public.admin_moderate_report(text, text, text)
  from public, anon, authenticated;

grant execute on function public.admin_list_reports(text) to authenticated;
grant execute on function public.admin_list_members() to authenticated;
grant execute on function public.admin_search_members(text) to authenticated;
grant execute on function public.admin_set_member_admin(text, boolean) to authenticated;
grant execute on function public.admin_moderate_report(text, text, text)
  to authenticated;
