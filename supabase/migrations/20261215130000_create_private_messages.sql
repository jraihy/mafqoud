-- Create chat_conversations table for 1-on-1 private messaging between post authors and claimants
create table if not exists public.chat_conversations (
  id uuid primary key default gen_random_uuid(),
  post_id text not null references public.posts(id) on delete cascade,
  participant_one_uid text not null,
  participant_two_uid text not null,
  last_message_text text not null default '',
  last_message_time timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(post_id, participant_one_uid, participant_two_uid)
);

-- Create chat_messages table for individual messages in a conversation
create table if not exists public.chat_messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.chat_conversations(id) on delete cascade,
  sender_uid text not null,
  text text not null,
  created_at timestamptz not null default now(),
  is_read boolean not null default false
);

-- Enable RLS
alter table public.chat_conversations enable row level security;
alter table public.chat_messages enable row level security;

-- Policies for chat_conversations
create policy "Users can view their own conversations"
  on public.chat_conversations for select
  to authenticated
  using (auth.uid()::text = participant_one_uid or auth.uid()::text = participant_two_uid);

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

create policy "Participants can update their conversation info"
  on public.chat_conversations for update
  to authenticated
  using ((select auth.uid())::text = participant_one_uid or (select auth.uid())::text = participant_two_uid)
  with check ((select auth.uid())::text = participant_one_uid or (select auth.uid())::text = participant_two_uid);

-- Policies for chat_messages
create policy "Participants can view messages in their conversations"
  on public.chat_messages for select
  to authenticated
  using (
    exists (
      select 1 from public.chat_conversations c
      where c.id = chat_messages.conversation_id
      and (auth.uid()::text = c.participant_one_uid or auth.uid()::text = c.participant_two_uid)
    )
  );

create policy "Participants can send messages in their conversations"
  on public.chat_messages for insert
  to authenticated
  with check (
    auth.uid()::text = sender_uid and
    exists (
      select 1 from public.chat_conversations c
      where c.id = chat_messages.conversation_id
      and (auth.uid()::text = c.participant_one_uid or auth.uid()::text = c.participant_two_uid)
    )
  );
