-- Audit security hardening and performance indexes

-- 1. Drop overly permissive direct UPDATE policy on posts (likes go through set_post_liked RPC)
drop policy if exists "Users like visible posts" on public.posts;

-- 2. Enforce community membership when creating or updating community-audience posts
drop policy if exists "Users create their own posts" on public.posts;
create policy "Users create their own posts" on public.posts
  for insert to authenticated
  with check (
    owner_uid = (select auth.uid())
    and (
      audience <> 'community'
      or (
        community_id is not null
        and exists (
          select 1
          from public.community_members m
          where m.community_id = posts.community_id
            and m.uid = (select auth.uid())
        )
      )
    )
  );

drop policy if exists "Owners update their own posts" on public.posts;
create policy "Owners update their own posts" on public.posts
  for update to authenticated
  using (owner_uid = (select auth.uid()))
  with check (
    owner_uid = (select auth.uid())
    and (
      audience <> 'community'
      or (
        community_id is not null
        and exists (
          select 1
          from public.community_members m
          where m.community_id = posts.community_id
            and m.uid = (select auth.uid())
        )
      )
    )
  );

-- 3. Add notifications user DELETE policy and comments author UPDATE policy
drop policy if exists "Users delete their notifications" on public.notifications;
create policy "Users delete their notifications" on public.notifications
  for delete to authenticated
  using (user_id = (select auth.uid()));
grant delete on public.notifications to authenticated;

drop policy if exists "Comment authors update their own comments" on public.comments;
create policy "Comment authors update their own comments" on public.comments
  for update to authenticated
  using (author_uid = (select auth.uid()))
  with check (author_uid = (select auth.uid()));
grant update (text) on public.comments to authenticated;

create or replace function public.enforce_comment_update_permissions()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    return new;
  end if;

  if new.text is distinct from old.text and old.author_uid <> v_uid then
    raise exception 'Only the comment author can edit comment text'
      using errcode = '42501';
  end if;

  if new.is_pinned is distinct from old.is_pinned then
    if not exists (
      select 1
      from public.posts p
      where p.id = old.post_id
        and p.author_uid = v_uid
    ) then
      raise exception 'Only the post owner can pin or unpin comments'
        using errcode = '42501';
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists trg_enforce_comment_update_permissions on public.comments;
create trigger trg_enforce_comment_update_permissions
  before update on public.comments
  for each row
  execute function public.enforce_comment_update_permissions();

-- 4. Harden mafqud-media storage bucket limits and allowed MIME types
update storage.buckets
set file_size_limit = 10485760,
    allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp']
where id = 'mafqud-media';

-- 5. Harden public.can_manage_media_object with exact avatar equality and capped post_images path depth
create or replace function public.can_manage_media_object(object_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select auth.uid() is not null and (
    (
      (storage.foldername(object_name))[1] = 'post_images'
      and (storage.foldername(object_name))[2] = (select auth.uid())::text
      and coalesce(array_length(string_to_array(object_name, '/'), 1), 0) between 3 and 4
      and split_part(object_name, '/', 3) <> ''
      and (
        coalesce(array_length(string_to_array(object_name, '/'), 1), 0) = 3
        or split_part(object_name, '/', 4) <> ''
      )
      and strpos(object_name, '..') = 0
    )
    or (
      object_name = 'user_avatars/' || (select auth.uid())::text || '.jpg'
    )
    or (
      (storage.foldername(object_name))[1] = 'community_images'
      and coalesce(array_length(string_to_array(object_name, '/'), 1), 0) = 3
      and split_part(object_name, '/', 2) <> ''
      and split_part(object_name, '/', 3) <> ''
      and strpos(object_name, '..') = 0
      and exists (
        select 1 from public.communities c
        where c.id = (storage.foldername(object_name))[2]
          and (c.creator_uid = (select auth.uid()) or (select auth.uid()) = any(c.admin_uids))
      )
    )
  );
$$;

-- 6. Update public.notify_nearby_report() to skip blocked users in either direction
create or replace function public.notify_nearby_report()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  nearby_profile record;
  distance_km double precision;
begin
  if new.latitude is null
    or new.longitude is null
    or new.latitude not between -90 and 90
    or new.longitude not between -180 and 180 then
    return new;
  end if;

  for nearby_profile in
    select p.id, p.home_latitude, p.home_longitude, p.notify_radius_km
    from public.profiles p
    where p.nearby_alerts_enabled
      and p.id <> new.owner_uid
      and p.home_latitude between -90 and 90
      and p.home_longitude between -180 and 180
      and not exists (
        select 1
        from public.blocked_users b
        where (b.uid = p.id and b.blocked_uid = new.owner_uid)
           or (b.uid = new.owner_uid and b.blocked_uid = p.id)
      )
  loop
    distance_km := 6371 * 2 * asin(sqrt(least(
      1::double precision,
      greatest(
        0::double precision,
        sin(radians((nearby_profile.home_latitude - new.latitude) / 2)) ^ 2
        + cos(radians(new.latitude))
          * cos(radians(nearby_profile.home_latitude))
          * sin(radians((nearby_profile.home_longitude - new.longitude) / 2)) ^ 2
      )
    )));

    if distance_km <= nearby_profile.notify_radius_km then
      insert into public.notifications (
        id, user_id, type, title, body, report_id, data, dedupe_key
      )
      values (
        'nearby_' || new.id || '_' || nearby_profile.id::text,
        nearby_profile.id,
        'nearby_report',
        'بلاغ جديد بالقرب منك',
        coalesce(nullif(new.title, ''), 'بلاغ جديد')
          || case
            when distance_km < 1
              then ' - على بعد ' || round(distance_km * 1000)::text || ' متر'
            else ' - على بعد ' || round(distance_km::numeric, 1)::text || ' كم'
          end,
        new.id,
        jsonb_build_object(
          'type', 'post',
          'postId', new.id,
          'distanceKm', round(distance_km::numeric, 2)
        ),
        'nearby_' || new.id || '_' || nearby_profile.id::text
      )
      on conflict (dedupe_key) do nothing;
    end if;
  end loop;

  return new;
end;
$$;

-- 7. Add missing GIN, partial B-tree, and B-tree indexes
create index if not exists posts_liked_by_gin_idx
  on public.posts using gin (liked_by);
create index if not exists posts_recipient_user_ids_gin_idx
  on public.posts using gin (recipient_user_ids);
create index if not exists communities_admin_uids_gin_idx
  on public.communities using gin (admin_uids);
create index if not exists profiles_nearby_alerts_coords_idx
  on public.profiles (home_latitude, home_longitude)
  where nearby_alerts_enabled = true;
create index if not exists community_members_uid_idx
  on public.community_members (uid);
create index if not exists comments_author_uid_idx
  on public.comments (author_uid);
create index if not exists notifications_report_id_idx
  on public.notifications (report_id);
create index if not exists reports_reporter_status_idx
  on public.reports (reporter_uid, status);

-- 8. Prevent send-notification webhook from stealing notify-new-post batch rows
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
  where id = p_id
    and sent = false
    and coalesce(data ->> 'source', '') <> 'notify-new-post'
    and (sending = false or sending_at < now() - interval '5 minutes');
  get diagnostics affected_rows = row_count;
  return affected_rows = 1;
end;
$$;
revoke all on function public.claim_notification(text) from public, anon, authenticated;
grant execute on function public.claim_notification(text) to service_role;

-- 9. Enforce blocked_users, fix Arabic fallback typo, and restrict resolution notifications to closed states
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
  if exists (
    select 1 from public.blocked_users b
    where (b.uid = post_owner and b.blocked_uid = new.author_uid)
       or (b.uid = new.author_uid and b.blocked_uid = post_owner)
  ) then
    return new;
  end if;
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
revoke all on function public.notify_new_comment() from public, anon, authenticated;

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
    if exists (
      select 1 from public.blocked_users b
      where (b.uid = new.owner_uid and b.blocked_uid = actor_uid)
         or (b.uid = actor_uid and b.blocked_uid = new.owner_uid)
    ) then
      continue;
    end if;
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
revoke all on function public.notify_new_likes() from public, anon, authenticated;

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
  if new.owner_uid is null
    or old.resolution is not distinct from new.resolution
    or new.resolution not in ('resolved', 'delivered', 'closed') then
    return new;
  end if;

  is_resolved := new.resolution in ('resolved', 'delivered');
  for recipient_uid in
    select distinct uid from (
      select unnest(new.liked_by) as uid
      union
      select c.author_uid from public.comments c where c.post_id = new.id
    ) recipients
    where uid is not null
      and uid <> new.owner_uid
      and not exists (
        select 1 from public.blocked_users b
        where (b.uid = recipients.uid and b.blocked_uid = new.owner_uid)
           or (b.uid = new.owner_uid and b.blocked_uid = recipients.uid)
      )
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
revoke all on function public.notify_post_resolution() from public, anon, authenticated;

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
      if exists (
        select 1 from public.blocked_users b
        where (b.uid = recipient_uid and b.blocked_uid = new.owner_uid)
           or (b.uid = new.owner_uid and b.blocked_uid = recipient_uid)
      ) then
        continue;
      end if;
      insert into public.notifications (id, user_id, type, title, body, report_id, data, dedupe_key)
      values (
        'post_' || new.id || '_' || recipient_uid::text,
        recipient_uid,
        notification_type,
        'بلاغ جديد',
        coalesce(nullif(new.title, ''), 'تم نشر بلاغ جديد'),
        new.id,
        jsonb_build_object(
          'type', 'post',
          'post_id', new.id,
          'source', 'notify-new-post'
        ),
        'post_' || new.id || '_' || recipient_uid::text
      )
      on conflict (dedupe_key) do nothing;
    end loop;
  elsif new.audience = 'community' and new.community_id is not null then
    for recipient_uid in
      select m.uid from public.community_members m
      where m.community_id = new.community_id
        and m.uid <> new.owner_uid
        and not exists (
          select 1 from public.blocked_users b
          where (b.uid = m.uid and b.blocked_uid = new.owner_uid)
             or (b.uid = new.owner_uid and b.blocked_uid = m.uid)
        )
    loop
      insert into public.notifications (id, user_id, type, title, body, report_id, data, dedupe_key)
      values (
        'post_' || new.id || '_' || recipient_uid::text,
        recipient_uid,
        notification_type,
        'بلاغ جديد',
        coalesce(nullif(new.title, ''), 'تم نشر بلاغ جديد'),
        new.id,
        jsonb_build_object(
          'type', 'post',
          'post_id', new.id,
          'source', 'notify-new-post'
        ),
        'post_' || new.id || '_' || recipient_uid::text
      )
      on conflict (dedupe_key) do nothing;
    end loop;
  end if;
  return new;
end;
$$;
revoke all on function public.notify_new_post() from public, anon, authenticated;
