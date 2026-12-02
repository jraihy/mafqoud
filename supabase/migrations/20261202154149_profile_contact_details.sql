alter table public.profiles
  add column if not exists profession text not null default '',
  add column if not exists address text not null default '',
  add column if not exists education text not null default '';

grant update (profession, address, education)
  on public.profiles to authenticated;