-- Create ownership_claims table for "I am the owner" claims with publisher approval
create table if not exists public.ownership_claims (
  id uuid primary key default gen_random_uuid(),
  post_id text not null references public.posts(id) on delete cascade,
  claimant_uid text not null,
  owner_uid text not null,
  proof_note text not null default '',
  status text not null default 'pending', -- 'pending', 'approved', 'rejected'
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(post_id, claimant_uid)
);

-- Create successful_handovers table to track verified real-world resolutions
create table if not exists public.successful_handovers (
  id uuid primary key default gen_random_uuid(),
  post_id text not null references public.posts(id) on delete cascade,
  claim_id uuid references public.ownership_claims(id) on delete set null,
  owner_uid text not null,
  claimant_uid text not null,
  handed_over_at timestamptz not null default now()
);

-- Enable RLS
alter table public.ownership_claims enable row level security;
alter table public.successful_handovers enable row level security;

-- Policies for ownership_claims
create policy "Users can view claims they sent or received"
  on public.ownership_claims for select
  to authenticated
  using (auth.uid()::text = claimant_uid or auth.uid()::text = owner_uid);

create policy "Authenticated users can create ownership claims"
  on public.ownership_claims for insert
  to authenticated
  with check (auth.uid()::text = claimant_uid);

create policy "Post owners can update claim status"
  on public.ownership_claims for update
  to authenticated
  using (auth.uid()::text = owner_uid);

-- Policies for successful_handovers
create policy "Anyone can view successful handovers count"
  on public.successful_handovers for select
  to authenticated, anon
  using (true);

create policy "Post owners can insert successful handovers"
  on public.successful_handovers for insert
  to authenticated
  with check (auth.uid()::text = owner_uid);
