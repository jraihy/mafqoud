create extension if not exists pg_net with schema extensions;

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;
alter table public.notifications enable row level security;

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

create or replace function public.claim_post_notifications(p_ids text[])
returns table (id text, user_id uuid)
language sql
security definer
set search_path = ''
as $$
  update public.notifications n
  set sending = true,
      sending_at = now(),
      attempts = n.attempts + 1
  where n.id = any(p_ids)
    and n.sent = false
    and (n.sending = false or n.sending_at < now() - interval '5 minutes')
    and n.data ->> 'source' = 'notify-new-post'
  returning n.id, n.user_id;
$$;
revoke all on function public.claim_post_notifications(text[]) from public, anon, authenticated;
grant execute on function public.claim_post_notifications(text[]) to service_role;

create or replace function private.enqueue_new_post_notification()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  project_url text;
  publishable_key text;
  webhook_secret text;
begin
  select decrypted_secret into project_url
  from vault.decrypted_secrets
  where name = 'mafqud_supabase_url';

  select decrypted_secret into publishable_key
  from vault.decrypted_secrets
  where name = 'mafqud_supabase_api_key';

  select decrypted_secret into webhook_secret
  from vault.decrypted_secrets
  where name = 'mafqud_notification_webhook_secret';

  if project_url is null or publishable_key is null or webhook_secret is null then
    raise warning 'notify-new-post Vault settings are missing; post % was not enqueued', new.id;
    return new;
  end if;

  perform net.http_post(
    url := rtrim(project_url, '/') || '/functions/v1/notify-new-post',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'apikey', publishable_key,
      'x-notification-secret', webhook_secret
    ),
    body := jsonb_build_object('post_id', new.id),
    timeout_milliseconds := 5000
  );
  return new;
exception
  when others then
    raise warning 'Could not enqueue notify-new-post for post %: %', new.id, sqlerrm;
    return new;
end;
$$;

revoke all on function private.enqueue_new_post_notification()
  from public, anon, authenticated;

create trigger notify_new_post_push
  after insert on public.posts
  for each row execute function private.enqueue_new_post_notification();