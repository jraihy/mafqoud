create or replace function public.get_visible_post_author_photos(p_post_ids text[])
returns table (post_id text, photo_url text)
language sql
stable
security definer
set search_path = ''
as $$
  select p.id as post_id, profile.photo_url
  from public.posts as p
  left join public.profiles as profile on profile.id = p.owner_uid
  where p.id = any(coalesce(p_post_ids, array[]::text[]))
    and (select auth.uid()) is not null
    and (
      p.owner_uid = (select auth.uid())
      or p.audience = 'public'
      or (
        p.audience = 'specific'
        and (select auth.uid()) = any(p.recipient_user_ids)
      )
      or (
        p.audience = 'community'
        and exists (
          select 1
          from public.community_members as m
          where m.community_id = p.community_id
            and m.uid = (select auth.uid())
        )
      )
    );
$$;

revoke all on function public.get_visible_post_author_photos(text[])
  from public, anon, authenticated;
grant execute on function public.get_visible_post_author_photos(text[])
  to authenticated;