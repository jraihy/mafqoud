-- Create contact_requests table to hide phone numbers until the post author approves contact requests
create table if not exists public.contact_requests (
  id uuid primary key default gen_random_uuid(),
  post_id text not null references public.posts(id) on delete cascade,
  requester_uid text not null,
  owner_uid text not null,
  status text not null default 'pending', -- 'pending', 'approved', 'rejected'
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(post_id, requester_uid)
);

-- Enable RLS
alter table public.contact_requests enable row level security;

-- Policies
create policy "Users can view contact requests they sent or received"
  on public.contact_requests for select
  to authenticated
  using (auth.uid()::text = requester_uid or auth.uid()::text = owner_uid);

create policy "Authenticated users can insert contact requests"
  on public.contact_requests for insert
  to authenticated
  with check (auth.uid()::text = requester_uid);

create policy "Post owners can update contact request status"
  on public.contact_requests for update
  to authenticated
  using (auth.uid()::text = owner_uid);
