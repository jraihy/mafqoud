-- Profile privacy/digest flags and server-side report statistics RPCs

alter table public.profiles
  add column if not exists hide_phone boolean not null default false,
  add column if not exists hide_email boolean not null default false,
  add column if not exists email_digest_enabled boolean not null default false;

grant update (hide_phone, hide_email, email_digest_enabled)
  on public.profiles to authenticated;

create or replace function public.get_public_report_stats()
returns table (
  total_count bigint,
  active_missing_count bigint,
  active_found_count bigint,
  resolved_count bigint
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    count(*)::bigint as total_count,
    count(*) filter (
      where p.status = 'missing'
        and p.resolution not in ('resolved', 'closed', 'delivered')
    )::bigint as active_missing_count,
    count(*) filter (
      where p.status = 'found'
        and p.resolution not in ('resolved', 'closed', 'delivered')
    )::bigint as active_found_count,
    count(*) filter (
      where p.resolution in ('resolved', 'closed', 'delivered')
    )::bigint as resolved_count
  from public.posts p
  where p.audience = 'public';
$$;

revoke all on function public.get_public_report_stats() from public;
grant execute on function public.get_public_report_stats() to anon, authenticated;

create or replace function public.get_community_report_stats(p_community_id text)
returns table (
  total_count bigint,
  active_missing_count bigint,
  active_found_count bigint,
  resolved_count bigint
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null
    or p_community_id is null
    or not (
      exists (
        select 1
        from public.community_members m
        where m.community_id = p_community_id
          and m.uid = v_uid
      )
      or exists (
        select 1
        from public.communities c
        where c.id = p_community_id
          and (c.creator_uid = v_uid or v_uid = any(c.admin_uids))
      )
    ) then
    raise exception 'Not authorized to view statistics for this community'
      using errcode = '42501';
  end if;

  return query
  select
    count(*)::bigint as total_count,
    count(*) filter (
      where p.status = 'missing'
        and p.resolution not in ('resolved', 'closed', 'delivered')
    )::bigint as active_missing_count,
    count(*) filter (
      where p.status = 'found'
        and p.resolution not in ('resolved', 'closed', 'delivered')
    )::bigint as active_found_count,
    count(*) filter (
      where p.resolution in ('resolved', 'closed', 'delivered')
    )::bigint as resolved_count
  from public.posts p
  where p.audience = 'community'
    and p.community_id = p_community_id;
end;
$$;

revoke all on function public.get_community_report_stats(text) from public;
grant execute on function public.get_community_report_stats(text) to authenticated;
