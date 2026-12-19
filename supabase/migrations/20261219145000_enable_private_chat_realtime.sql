-- Chat tables were created after the initial Realtime publication setup.
-- Add them now so .stream() clients can load a snapshot and receive changes.
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'chat_conversations'
  ) then
    alter publication supabase_realtime add table public.chat_conversations;
  end if;

  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'chat_messages'
  ) then
    alter publication supabase_realtime add table public.chat_messages;
  end if;
end;
$$;

-- Support participant RLS checks, conversation sorting, and message history.
create index if not exists chat_conversations_participant_one_idx
  on public.chat_conversations (participant_one_uid, last_message_time desc);
create index if not exists chat_conversations_participant_two_idx
  on public.chat_conversations (participant_two_uid, last_message_time desc);
create index if not exists chat_messages_conversation_created_idx
  on public.chat_messages (conversation_id, created_at asc);
