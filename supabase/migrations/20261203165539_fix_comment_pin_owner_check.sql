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
      from public.posts as p
      where p.id = old.post_id
        and p.owner_uid = v_uid
    ) then
      raise exception 'Only the post owner can pin or unpin comments'
        using errcode = '42501';
    end if;
  end if;

  return new;
end;
$$;

revoke all on function public.enforce_comment_update_permissions()
  from public, anon, authenticated;