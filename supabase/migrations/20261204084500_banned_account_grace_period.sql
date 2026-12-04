-- 14-day banned account grace period, write-block trigger, and admin ban RPC

alter table public.profiles
  add column if not exists account_status text not null default 'active'
    check (account_status in ('active', 'banned_grace', 'deleted'));

alter table public.profiles
  add column if not exists ban_reason text not null default '';

alter table public.profiles
  add column if not exists banned_at timestamptz;

alter table public.profiles
  add column if not exists deletion_scheduled_at timestamptz;

create index if not exists profiles_banned_grace_deletion_idx
  on public.profiles (deletion_scheduled_at)
  where account_status = 'banned_grace';

create or replace function public.ban_user_with_grace_period(
  p_uid uuid,
  p_reason text default '',
  p_grace_days int default 14
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.profiles
  set
    account_status = 'banned_grace',
    ban_reason = coalesce(p_reason, ''),
    banned_at = now(),
    deletion_scheduled_at = now() + make_interval(days => greatest(1, p_grace_days))
  where id = p_uid;
end;
$$;

revoke all on function public.ban_user_with_grace_period(uuid, text, int)
  from public, anon, authenticated;

create or replace function public.enforce_active_account_for_writes()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_status text;
begin
  if v_uid is null then
    return new;
  end if;

  select p.account_status
  into v_status
  from public.profiles p
  where p.id = v_uid;

  if v_status is not null and v_status <> 'active' then
    raise exception 'Account is not active and cannot perform write operations'
      using errcode = '42501';
  end if;

  return new;
end;
$$;

revoke all on function public.enforce_active_account_for_writes() from public;

drop trigger if exists enforce_active_account_posts_write on public.posts;
create trigger enforce_active_account_posts_write
  before insert or update on public.posts
  for each row
  execute function public.enforce_active_account_for_writes();

drop trigger if exists enforce_active_account_comments_write on public.comments;
create trigger enforce_active_account_comments_write
  before insert or update on public.comments
  for each row
  execute function public.enforce_active_account_for_writes();

drop trigger if exists enforce_active_account_communities_write on public.communities;
create trigger enforce_active_account_communities_write
  before insert or update on public.communities
  for each row
  execute function public.enforce_active_account_for_writes();
