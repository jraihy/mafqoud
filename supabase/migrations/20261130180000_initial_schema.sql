create extension if not exists pgcrypto;

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  legacy_firebase_uid text unique,
  full_name text not null default '',
  email text not null default '',
  phone text not null default '',
  photo_url text,
  created_at timestamptz not null default now(),
  nearby_alerts_enabled boolean not null default false,
  notify_radius_km integer not null default 10 check (notify_radius_km between 1 and 500),
  home_latitude double precision,
  home_longitude double precision,
  is_verified boolean not null default false,
  role text not null default 'user',
  is_super_admin boolean not null default false
);

create table public.communities (
  id text primary key,
  name text not null,
  description text not null default '',
  creator_uid uuid not null references auth.users(id) on delete cascade,
  admin_uids uuid[] not null default '{}',
  member_count integer not null default 0 check (member_count >= 0),
  created_at timestamptz not null default now(),
  image_url text,
  rules text[] not null default '{}'
);

create table public.community_members (
  community_id text not null references public.communities(id) on delete cascade,
  uid uuid not null references auth.users(id) on delete cascade,
  display_name text not null default 'Member',
  photo_url text,
  joined_at timestamptz not null default now(),
  primary key (community_id, uid)
);

create table public.posts (
  id text primary key,
  owner_uid uuid not null references auth.users(id) on delete cascade,
  title text not null,
  body text not null default '',
  category text not null,
  status text not null,
  location text not null default '',
  image_urls text[] not null default '{}',
  created_at timestamptz not null default now(),
  phone text not null default '',
  reporter_name text not null default '',
  liked_by uuid[] not null default '{}',
  comments_count integer not null default 0 check (comments_count >= 0),
  community_id text references public.communities(id) on delete set null,
  audience text not null default 'public' check (audience in ('public', 'community', 'specific')),
  recipient_user_ids uuid[] not null default '{}',
  latitude double precision,
  longitude double precision,
  resolution text not null default 'open',
  resolved_at timestamptz,
  is_author_verified boolean not null default false,
  comments_only boolean not null default false,
  views_count integer not null default 0,
  closing_reason text not null default '',
  search_keywords text[] not null default '{}'
);

create index posts_public_created_at_idx on public.posts (created_at desc) where audience = 'public';
create index posts_owner_created_at_idx on public.posts (owner_uid, created_at desc);
create index posts_community_created_at_idx on public.posts (community_id, created_at desc);
create index posts_search_keywords_idx on public.posts using gin (search_keywords);

create table public.comments (
  id text primary key default gen_random_uuid()::text,
  post_id text not null references public.posts(id) on delete cascade,
  author_uid uuid not null references auth.users(id) on delete cascade,
  author_name text not null default '',
  text text not null,
  created_at timestamptz not null default now(),
  is_clue boolean not null default false,
  is_pinned boolean not null default false
);

create index comments_post_created_at_idx on public.comments (post_id, created_at desc);

create table public.saved_posts (
  uid uuid not null references auth.users(id) on delete cascade,
  post_id text not null references public.posts(id) on delete cascade,
  saved_at timestamptz not null default now(),
  primary key (uid, post_id)
);

create table public.notifications (
  id text primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  type text not null,
  title text not null,
  body text not null default '',
  report_id text references public.posts(id) on delete set null,
  data jsonb not null default '{}',
  dedupe_key text unique,
  sent boolean not null default false,
  sending boolean not null default false,
  sending_at timestamptz,
  attempts integer not null default 0,
  provider_response jsonb,
  last_error text,
  is_read boolean not null default false,
  created_at timestamptz not null default now(),
  sent_at timestamptz
);

create index notifications_user_created_idx on public.notifications (user_id, created_at desc);

create table public.reports (
  id text primary key default gen_random_uuid()::text,
  reporter_uid uuid not null references auth.users(id) on delete cascade,
  target_type text not null check (target_type in ('post', 'user')),
  target_id text not null,
  reason text not null,
  details text not null default '',
  status text not null default 'pending',
  created_at timestamptz not null default now()
);

create table public.blocked_users (
  uid uuid not null references auth.users(id) on delete cascade,
  blocked_uid uuid not null references auth.users(id) on delete cascade,
  blocked_at timestamptz not null default now(),
  primary key (uid, blocked_uid),
  check (uid <> blocked_uid)
);

create or replace function public.create_profile_for_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, email, full_name, photo_url)
  values (
    new.id,
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    new.raw_user_meta_data ->> 'avatar_url'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.create_profile_for_new_user();

create or replace function public.sync_profile_from_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.profiles
  set email = coalesce(new.email, ''),
      full_name = coalesce(new.raw_user_meta_data ->> 'full_name', full_name),
      photo_url = coalesce(new.raw_user_meta_data ->> 'avatar_url', photo_url)
  where id = new.id;
  return new;
end;
$$;

create trigger on_auth_user_updated
  after update of email, raw_user_meta_data on auth.users
  for each row execute procedure public.sync_profile_from_auth_user();

create or replace function public.clean_deleted_user_references()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.posts
  set liked_by = array_remove(liked_by, old.id),
      recipient_user_ids = array_remove(recipient_user_ids, old.id)
  where old.id = any(liked_by) or old.id = any(recipient_user_ids);
  update public.communities
  set admin_uids = array_remove(admin_uids, old.id)
  where old.id = any(admin_uids);
  return old;
end;
$$;

create trigger on_auth_user_deleted
  after delete on auth.users
  for each row execute procedure public.clean_deleted_user_references();

create or replace function public.set_post_author_verified()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  select p.is_verified into new.is_author_verified
  from public.profiles p
  where p.id = new.owner_uid;
  new.is_author_verified := coalesce(new.is_author_verified, false);
  return new;
end;
$$;

create trigger set_post_author_verified
  before insert on public.posts
  for each row execute procedure public.set_post_author_verified();

create or replace function public.sync_community_member_count()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    update public.communities set member_count = member_count + 1 where id = new.community_id;
    return new;
  end if;
  update public.communities set
    member_count = greatest(member_count - 1, 0),
    admin_uids = array_remove(admin_uids, old.uid)
  where id = old.community_id;
  return old;
end;
$$;

create trigger community_member_count
  after insert or delete on public.community_members
  for each row execute procedure public.sync_community_member_count();

create or replace function public.sync_comment_count()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    update public.posts set comments_count = comments_count + 1 where id = new.post_id;
    return new;
  end if;
  update public.posts set comments_count = greatest(comments_count - 1, 0) where id = old.post_id;
  return old;
end;
$$;

create trigger comment_count
  after insert or delete on public.comments
  for each row execute procedure public.sync_comment_count();

create or replace function public.notify_new_comment()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  post_owner uuid;
begin
  select owner_uid into post_owner from public.posts where id = new.post_id;
  if post_owner is null or post_owner = new.author_uid then return new; end if;
  insert into public.notifications (id, user_id, type, title, body, report_id, data, dedupe_key)
  values (
    'comment_' || new.id::text,
    post_owner,
    'comment',
    'تعليق جديد',
    coalesce(nullif(new.author_name, ''), 'أحد المستخدمين') || ' علّق على بلاغك',
    new.post_id,
    jsonb_build_object('type', 'post', 'postId', new.post_id, 'commentId', new.id),
    'comment_' || new.id::text
  )
  on conflict (dedupe_key) do nothing;
  return new;
end;
$$;

create trigger notify_comment_owner
  after insert on public.comments
  for each row execute procedure public.notify_new_comment();

create or replace function public.notify_new_likes()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  actor_uid uuid;
  notification_key text;
begin
  if new.owner_uid is null or new.owner_uid <> old.owner_uid then return new; end if;
  foreach actor_uid in array new.liked_by loop
    if actor_uid = any(old.liked_by) or actor_uid = new.owner_uid then continue; end if;
    notification_key := 'like_' || new.id || '_' || actor_uid::text;
    insert into public.notifications (id, user_id, type, title, body, report_id, data, dedupe_key)
    values (
      notification_key,
      new.owner_uid,
      'like',
      'إعجاب جديد',
      'أحد المستخدمين أعجب ببلاغك',
      new.id,
      jsonb_build_object('type', 'post', 'postId', new.id),
      notification_key
    )
    on conflict (dedupe_key) do nothing;
  end loop;
  return new;
end;
$$;

create trigger notify_post_likes
  after update of liked_by on public.posts
  for each row execute procedure public.notify_new_likes();

create or replace function public.notify_post_resolution()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  recipient_uid uuid;
  is_resolved boolean;
begin
  if new.owner_uid is null or old.resolution is not distinct from new.resolution
    or new.resolution = 'open' then
    return new;
  end if;

  is_resolved := new.resolution = 'resolved';
  for recipient_uid in
    select distinct uid from (
      select unnest(new.liked_by) as uid
      union
      select c.author_uid from public.comments c where c.post_id = new.id
    ) recipients
    where uid is not null and uid <> new.owner_uid
  loop
    insert into public.notifications (id, user_id, type, title, body, report_id, data, dedupe_key)
    values (
      'resolution_' || new.id || '_' || new.resolution || '_' || recipient_uid::text,
      recipient_uid,
      'post_update',
      case when is_resolved then 'تمت استعادة البلاغ' else 'تم إغلاق البلاغ' end,
      coalesce(nullif(new.title, ''), 'تم تحديث حالة بلاغ تفاعلت معه'),
      new.id,
      jsonb_build_object('type', 'post', 'postId', new.id, 'resolution', new.resolution),
      'resolution_' || new.id || '_' || new.resolution || '_' || recipient_uid::text
    )
    on conflict (dedupe_key) do nothing;
  end loop;
  return new;
end;
$$;

create trigger notify_post_resolution
  after update of resolution on public.posts
  for each row execute procedure public.notify_post_resolution();

create or replace function public.notify_new_post()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  recipient_uid uuid;
  notification_type text;
begin
  if new.owner_uid is null or new.audience = 'public' then return new; end if;
  notification_type := case when new.audience = 'community' then 'community_post' else 'post' end;

  if new.audience = 'specific' then
    for recipient_uid in select unnest(new.recipient_user_ids) loop
      if recipient_uid = new.owner_uid then continue; end if;
      insert into public.notifications (id, user_id, type, title, body, report_id, data, dedupe_key)
      values (
        'post_' || new.id || '_' || recipient_uid::text,
        recipient_uid,
        notification_type,
        'بلاغ جديد',
        coalesce(nullif(new.title, ''), 'تم نشر بلاغ جديد'),
        new.id,
        jsonb_build_object('type', 'post', 'postId', new.id),
        'post_' || new.id || '_' || recipient_uid::text
      )
      on conflict (dedupe_key) do nothing;
    end loop;
  elsif new.audience = 'community' and new.community_id is not null then
    for recipient_uid in
      select m.uid from public.community_members m
      where m.community_id = new.community_id and m.uid <> new.owner_uid
    loop
      insert into public.notifications (id, user_id, type, title, body, report_id, data, dedupe_key)
      values (
        'post_' || new.id || '_' || recipient_uid::text,
        recipient_uid,
        notification_type,
        'بلاغ جديد',
        coalesce(nullif(new.title, ''), 'تم نشر بلاغ جديد'),
        new.id,
        jsonb_build_object('type', 'post', 'postId', new.id),
        'post_' || new.id || '_' || recipient_uid::text
      )
      on conflict (dedupe_key) do nothing;
    end loop;
  end if;
  return new;
end;
$$;

create trigger notify_new_post
  after insert on public.posts
  for each row execute procedure public.notify_new_post();

create or replace function public.claim_notification(p_id text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  affected_rows integer;
begin
  update public.notifications
  set sending = true, sending_at = now()
  where id = p_id and sent = false
    and (sending = false or sending_at < now() - interval '5 minutes');
  get diagnostics affected_rows = row_count;
  return affected_rows = 1;
end;
$$;
revoke all on function public.claim_notification(text) from public, anon, authenticated;
grant execute on function public.claim_notification(text) to service_role;

create or replace function public.fail_notification(p_id text, p_error text)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.notifications
  set sent = false,
      sending = false,
      sending_at = null,
      attempts = attempts + 1,
      last_error = left(p_error, 1000)
  where id = p_id;
$$;
revoke all on function public.fail_notification(text, text) from public, anon, authenticated;
grant execute on function public.fail_notification(text, text) to service_role;

create or replace function public.set_post_liked(p_post_id text, p_liked boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if not exists (
    select 1
    from public.posts p
    where p.id = p_post_id
      and (
        p.owner_uid = auth.uid()
        or p.audience = 'public'
        or (p.audience = 'specific' and auth.uid() = any(p.recipient_user_ids))
        or (p.audience = 'community' and exists (
          select 1
          from public.community_members m
          where m.community_id = p.community_id and m.uid = auth.uid()
        ))
      )
  ) then
    raise exception 'post_not_found_or_not_visible' using errcode = '42501';
  end if;
  if p_liked then
    update public.posts
    set liked_by = array_append(liked_by, auth.uid())
    where id = p_post_id and not (auth.uid() = any(liked_by));
  else
    update public.posts
    set liked_by = array_remove(liked_by, auth.uid())
    where id = p_post_id;
  end if;
end;
$$;
revoke all on function public.set_post_liked(text, boolean) from public, anon, authenticated;
grant execute on function public.set_post_liked(text, boolean) to authenticated;

create or replace function public.promote_community_admin(p_community_id text, p_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null or not exists (
    select 1 from public.communities c
    where c.id = p_community_id
      and (c.creator_uid = auth.uid() or auth.uid() = any(c.admin_uids))
  ) then
    raise exception 'not_authorized' using errcode = '42501';
  end if;
  if not exists (
    select 1 from public.community_members m
    where m.community_id = p_community_id and m.uid = p_user_id
  ) then
    raise exception 'target_must_be_member' using errcode = '23503';
  end if;
  update public.communities
  set admin_uids = array_append(admin_uids, p_user_id)
  where id = p_community_id and not (p_user_id = any(admin_uids));
end;
$$;
revoke all on function public.promote_community_admin(text, uuid) from public, anon, authenticated;
grant execute on function public.promote_community_admin(text, uuid) to authenticated;

create or replace function public.demote_community_admin(p_community_id text, p_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null or not exists (
    select 1 from public.communities c
    where c.id = p_community_id
      and (c.creator_uid = auth.uid() or auth.uid() = any(c.admin_uids))
  ) then
    raise exception 'not_authorized' using errcode = '42501';
  end if;
  update public.communities
  set admin_uids = array_remove(admin_uids, p_user_id)
  where id = p_community_id and creator_uid <> p_user_id;
end;
$$;
revoke all on function public.demote_community_admin(text, uuid) from public, anon, authenticated;
grant execute on function public.demote_community_admin(text, uuid) to authenticated;

alter table public.profiles enable row level security;
alter table public.communities enable row level security;
alter table public.community_members enable row level security;
alter table public.posts enable row level security;
alter table public.comments enable row level security;
alter table public.saved_posts enable row level security;
alter table public.notifications enable row level security;
alter table public.reports enable row level security;
alter table public.blocked_users enable row level security;

create policy "Profiles are readable by their owner" on public.profiles
  for select to authenticated using (id = (select auth.uid()));
create policy "Users update their own profile" on public.profiles
  for update to authenticated using (id = (select auth.uid()))
  with check (id = (select auth.uid()));
create policy "Users create their own profile" on public.profiles
  for insert to authenticated with check (id = (select auth.uid()));
revoke insert, update on public.profiles from authenticated;
grant insert (id, full_name, email, phone, photo_url) on public.profiles to authenticated;
grant update (
  full_name, email, phone, photo_url, nearby_alerts_enabled,
  notify_radius_km, home_latitude, home_longitude
) on public.profiles to authenticated;

create policy "Communities are readable by authenticated users" on public.communities
  for select to authenticated using (true);
create policy "Members create communities" on public.communities
  for insert to authenticated with check (creator_uid = (select auth.uid()));
create policy "Admins update communities" on public.communities
  for update to authenticated using (
    creator_uid = (select auth.uid()) or (select auth.uid()) = any(admin_uids)
  ) with check (
    creator_uid = (select auth.uid()) or (select auth.uid()) = any(admin_uids)
  );
create policy "Creator deletes community" on public.communities
  for delete to authenticated using (creator_uid = (select auth.uid()));
revoke insert, update on public.communities from authenticated;
grant insert (id, name, description, creator_uid, image_url, rules)
  on public.communities to authenticated;
grant update (name, description, image_url, rules)
  on public.communities to authenticated;

create policy "Community members are visible to signed-in users" on public.community_members
  for select to authenticated using (true);
create policy "Users join as themselves" on public.community_members
  for insert to authenticated with check (uid = (select auth.uid()));
create policy "Members or community admins remove memberships" on public.community_members
  for delete to authenticated using (
    uid = (select auth.uid()) or exists (
      select 1 from public.communities c
      where c.id = community_id
        and (c.creator_uid = (select auth.uid()) or (select auth.uid()) = any(c.admin_uids))
    )
  );
revoke insert, update on public.community_members from authenticated;
grant insert (community_id, uid, display_name, photo_url) on public.community_members to authenticated;

create policy "Posts visible by audience" on public.posts
  for select to authenticated using (
    owner_uid = (select auth.uid())
    or audience = 'public'
    or (audience = 'specific' and (select auth.uid()) = any(recipient_user_ids))
    or (audience = 'community' and exists (
      select 1 from public.community_members m
      where m.community_id = posts.community_id and m.uid = (select auth.uid())
    ))
  );
create policy "Users create their own posts" on public.posts
  for insert to authenticated with check (owner_uid = (select auth.uid()));
create policy "Owners update their own posts" on public.posts
  for update to authenticated using (owner_uid = (select auth.uid()))
  with check (owner_uid = (select auth.uid()));
create policy "Users like visible posts" on public.posts
  for update to authenticated using (
    owner_uid = (select auth.uid())
    or audience = 'public'
    or (audience = 'specific' and (select auth.uid()) = any(recipient_user_ids))
    or (audience = 'community' and exists (
      select 1 from public.community_members m
      where m.community_id = posts.community_id and m.uid = (select auth.uid())
    ))
  ) with check (
    owner_uid = (select auth.uid())
    or audience = 'public'
    or (audience = 'specific' and (select auth.uid()) = any(recipient_user_ids))
    or (audience = 'community' and exists (
      select 1 from public.community_members m
      where m.community_id = posts.community_id and m.uid = (select auth.uid())
    ))
  );
create policy "Owners delete their own posts" on public.posts
  for delete to authenticated using (owner_uid = (select auth.uid()));
revoke insert, update on public.posts from authenticated;
grant insert (
  id, owner_uid, title, body, category, status, location, image_urls, phone,
  reporter_name, community_id, audience, recipient_user_ids, latitude,
  longitude, resolution, resolved_at, comments_only, closing_reason, search_keywords
) on public.posts to authenticated;
grant update (
  title, body, category, status, location, image_urls, phone, reporter_name,
  community_id, audience, recipient_user_ids, latitude, longitude, resolution,
  resolved_at, comments_only, closing_reason, search_keywords
) on public.posts to authenticated;

create policy "Comments follow post visibility" on public.comments
  for select to authenticated using (exists (
    select 1 from public.posts p where p.id = post_id
  ));
create policy "Signed-in users comment as themselves" on public.comments
  for insert to authenticated with check (
    author_uid = (select auth.uid()) and exists (
      select 1 from public.posts p
      where p.id = post_id and (not p.comments_only or p.owner_uid = (select auth.uid()))
    )
  );
create policy "Comment authors or post owners delete comments" on public.comments
  for delete to authenticated using (
    author_uid = (select auth.uid()) or exists (
      select 1 from public.posts p where p.id = post_id and p.owner_uid = (select auth.uid())
    )
  );
create policy "Post owners pin comments" on public.comments
  for update to authenticated using (exists (
    select 1 from public.posts p where p.id = post_id and p.owner_uid = (select auth.uid())
  )) with check (exists (
    select 1 from public.posts p where p.id = post_id and p.owner_uid = (select auth.uid())
  ));
revoke insert, update on public.comments from authenticated;
grant insert (post_id, author_uid, author_name, text, is_clue) on public.comments to authenticated;
grant update (is_pinned) on public.comments to authenticated;

create policy "Users read their saved posts" on public.saved_posts
  for select to authenticated using (uid = (select auth.uid()));
create policy "Users save their own posts" on public.saved_posts
  for insert to authenticated with check (uid = (select auth.uid()));
create policy "Users unsave their own posts" on public.saved_posts
  for delete to authenticated using (uid = (select auth.uid()));

create policy "Users read their notifications" on public.notifications
  for select to authenticated using (user_id = (select auth.uid()));
create policy "Users mark their notifications read" on public.notifications
  for update to authenticated using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));
revoke update on public.notifications from authenticated;
grant update (is_read) on public.notifications to authenticated;

create policy "Users submit reports" on public.reports
  for insert to authenticated with check (reporter_uid = (select auth.uid()));
create policy "Users view their own reports" on public.reports
  for select to authenticated using (reporter_uid = (select auth.uid()));
revoke insert, update on public.reports from authenticated;
grant insert (reporter_uid, target_type, target_id, reason, details)
  on public.reports to authenticated;

create policy "Users manage their own blocked users" on public.blocked_users
  for all to authenticated using (uid = (select auth.uid()))
  with check (uid = (select auth.uid()));

insert into storage.buckets (id, name, public)
values ('mafqud-media', 'mafqud-media', true)
on conflict (id) do update set public = excluded.public;

create or replace function public.can_manage_media_object(object_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select auth.uid() is not null and (
    ((storage.foldername(object_name))[1] = 'post_images' and
      (storage.foldername(object_name))[2] = (select auth.uid())::text)
    or ((storage.foldername(object_name))[1] = 'user_avatars' and
      split_part(object_name, '/', 2) = (select auth.uid())::text || '.jpg')
    or ((storage.foldername(object_name))[1] = 'community_images' and exists (
      select 1 from public.communities c
      where c.id = (storage.foldername(object_name))[2]
        and (c.creator_uid = (select auth.uid()) or (select auth.uid()) = any(c.admin_uids))
    ))
  );
$$;
revoke all on function public.can_manage_media_object(text) from public;
grant execute on function public.can_manage_media_object(text) to authenticated;

create policy "Public can read Mafqud media" on storage.objects
  for select using (bucket_id = 'mafqud-media');
create policy "Owners can upload Mafqud media" on storage.objects
  for insert to authenticated with check (
    bucket_id = 'mafqud-media' and public.can_manage_media_object(name)
  );
create policy "Owners can update Mafqud media" on storage.objects
  for update to authenticated using (
    bucket_id = 'mafqud-media' and public.can_manage_media_object(name)
  ) with check (
    bucket_id = 'mafqud-media' and public.can_manage_media_object(name)
  );
create policy "Owners can delete Mafqud media" on storage.objects
  for delete to authenticated using (
    bucket_id = 'mafqud-media' and public.can_manage_media_object(name)
  );

alter publication supabase_realtime add table public.profiles;
alter publication supabase_realtime add table public.communities;
alter publication supabase_realtime add table public.community_members;
alter publication supabase_realtime add table public.posts;
alter publication supabase_realtime add table public.comments;
alter publication supabase_realtime add table public.saved_posts;
alter publication supabase_realtime add table public.notifications;
alter publication supabase_realtime add table public.blocked_users;
