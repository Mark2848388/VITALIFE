-- VITALIFE initial schema. All user-owned rows are protected by RLS.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text unique,
  display_name text,
  avatar_url text,
  bio text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.entries (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  kind text not null check (kind in ('habit','study','workout','meal','goal','note')),
  payload jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists entries_user_kind_created_idx on public.entries(user_id, kind, created_at desc);

create table if not exists public.friendships (
  id uuid primary key default gen_random_uuid(),
  requester_id uuid not null references auth.users(id) on delete cascade,
  addressee_id uuid not null references auth.users(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending','accepted','declined','blocked')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint friendships_no_self check (requester_id <> addressee_id),
  constraint friendships_pair_unique unique(requester_id, addressee_id)
);

create table if not exists public.challenges (
  id uuid primary key default gen_random_uuid(),
  creator_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  description text,
  category text not null default 'general',
  starts_at timestamptz not null default now(),
  ends_at timestamptz,
  created_at timestamptz not null default now()
);
create table if not exists public.challenge_members (
  challenge_id uuid not null references public.challenges(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  progress jsonb not null default '{}'::jsonb,
  joined_at timestamptz not null default now(),
  primary key(challenge_id, user_id)
);

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles(id, display_name)
  values(new.id, coalesce(new.raw_user_meta_data->>'display_name', split_part(coalesce(new.email,''),'@',1)))
  on conflict (id) do nothing;
  return new;
end;
$$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.entries enable row level security;
alter table public.friendships enable row level security;
alter table public.challenges enable row level security;
alter table public.challenge_members enable row level security;

grant select, insert, update on public.profiles to authenticated;
grant select, insert, update, delete on public.entries to authenticated;
grant select, insert, update on public.friendships to authenticated;
grant select, insert, update, delete on public.challenges to authenticated;
grant select, insert, update, delete on public.challenge_members to authenticated;

create policy "Profiles visible to signed-in users" on public.profiles for select to authenticated using (true);
create policy "Users create own profile" on public.profiles for insert to authenticated with check ((select auth.uid()) = id);
create policy "Users update own profile" on public.profiles for update to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

create policy "Users read own entries" on public.entries for select to authenticated using ((select auth.uid()) = user_id);
create policy "Users add own entries" on public.entries for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "Users update own entries" on public.entries for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "Users delete own entries" on public.entries for delete to authenticated using ((select auth.uid()) = user_id);

create policy "Participants read friendship" on public.friendships for select to authenticated using ((select auth.uid()) in (requester_id, addressee_id));
create policy "Users send own requests" on public.friendships for insert to authenticated with check ((select auth.uid()) = requester_id);
create policy "Participants update friendship" on public.friendships for update to authenticated using ((select auth.uid()) in (requester_id, addressee_id)) with check ((select auth.uid()) in (requester_id, addressee_id));

create policy "Signed-in users read challenges" on public.challenges for select to authenticated using (true);
create policy "Users create challenges" on public.challenges for insert to authenticated with check ((select auth.uid()) = creator_id);
create policy "Creators update challenges" on public.challenges for update to authenticated using ((select auth.uid()) = creator_id) with check ((select auth.uid()) = creator_id);
create policy "Creators delete challenges" on public.challenges for delete to authenticated using ((select auth.uid()) = creator_id);

create policy "Challenge members visible to signed-in users" on public.challenge_members for select to authenticated using (true);
create policy "Users join as themselves" on public.challenge_members for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "Users update own challenge progress" on public.challenge_members for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "Users leave own challenges" on public.challenge_members for delete to authenticated using ((select auth.uid()) = user_id);

-- Enable realtime updates for user entries (safe to run more than once).
do $$ begin
  alter publication supabase_realtime add table public.entries;
exception when duplicate_object then null;
when undefined_object then null;
end $$;
