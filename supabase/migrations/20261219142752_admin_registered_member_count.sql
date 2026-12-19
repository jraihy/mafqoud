-- Maintain a count-only projection so admins can receive signup/deletion
-- updates without access to every member's private profile row.
create table if not exists public.admin_member_stats (
  id text primary key check (id = 'registered_members'),
  registered_count bigint not null check (registered_count >= 0),
  updated_at timestamptz not null default now()
);

alter table public.admin_member_stats enable row level security;
revoke all on public.admin_member_stats from public, anon, authenticated;
grant select on public.admin_member_stats to authenticated;

drop policy if exists "Platform administrators read member statistics"
  on public.admin_member_stats;
create policy "Platform administrators read member statistics"
  on public.admin_member_stats for select to authenticated
  using (exists (
    select 1
    from public.profiles p
    where p.id = (select auth.uid())
      and (p.is_super_admin or p.role in ('admin', 'super_admin'))
  ));

insert into public.admin_member_stats (id, registered_count)
select 'registered_members', count(*)::bigint from public.profiles
on conflict (id) do update
set registered_count = excluded.registered_count,
    updated_at = now();

create or replace function private.update_registered_member_count()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    update public.admin_member_stats
    set registered_count = registered_count + 1,
        updated_at = now()
    where id = 'registered_members';
    return new;
  end if;

  update public.admin_member_stats
  set registered_count = greatest(registered_count - 1, 0),
      updated_at = now()
  where id = 'registered_members';
  return old;
end;
$$;

revoke all on function private.update_registered_member_count()
  from public, anon, authenticated;
drop trigger if exists update_registered_member_count on public.profiles;
create trigger update_registered_member_count
  after insert or delete on public.profiles
  for each row execute function private.update_registered_member_count();

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'admin_member_stats'
  ) then
    execute 'alter publication supabase_realtime add table public.admin_member_stats';
  end if;
end;
$$;

-- Expose the initial count only to authenticated platform administrators.
create or replace function public.admin_registered_member_count()
returns table (registered_count bigint)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not private.is_platform_admin(false) then
    raise exception 'Not authorized to view member statistics'
      using errcode = '42501';
  end if;

  return query
  select s.registered_count
  from public.admin_member_stats s
  where s.id = 'registered_members';
end;
$$;

revoke all on function public.admin_registered_member_count()
  from public, anon, authenticated;
grant execute on function public.admin_registered_member_count()
  to authenticated;
