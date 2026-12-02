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
