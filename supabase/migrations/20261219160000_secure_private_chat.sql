-- Restrict private chat to a report's owner and another authenticated user.
-- Also grant only the table operations and columns used by the application.

drop policy if exists "Users can create conversations they belong to"
  on public.chat_conversations;
create policy "Users can start conversations with the report owner"
  on public.chat_conversations for insert
  to authenticated
  with check (
    (select auth.uid())::text in (participant_one_uid, participant_two_uid)
    and participant_one_uid <> participant_two_uid
    and exists (
      select 1
      from public.posts p
      where p.id = chat_conversations.post_id
        and p.owner_uid::text = case
          when participant_one_uid = (select auth.uid())::text
            then participant_two_uid
          else participant_one_uid
        end
    )
  );

drop policy if exists "Participants can update their conversation info"
  on public.chat_conversations;
create policy "Participants can update their conversation info"
  on public.chat_conversations for update
  to authenticated
  using (
    (select auth.uid())::text = participant_one_uid
    or (select auth.uid())::text = participant_two_uid
  )
  with check (
    (select auth.uid())::text = participant_one_uid
    or (select auth.uid())::text = participant_two_uid
  );

revoke all on public.chat_conversations from anon, authenticated;
revoke all on public.chat_messages from anon, authenticated;

grant select, insert on public.chat_conversations to authenticated;
grant update (last_message_text, last_message_time, updated_at)
  on public.chat_conversations to authenticated;
grant select, insert on public.chat_messages to authenticated;
