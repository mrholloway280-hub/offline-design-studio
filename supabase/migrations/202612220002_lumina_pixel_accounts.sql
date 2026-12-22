-- LUMINA PIXEL account profiles, consent-based analytics, and owner-only reporting.
-- The owner role is trusted only from Auth app_metadata set server-side.

create table if not exists public.lumina_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  email text not null,
  analytics_consent boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table if not exists public.lumina_usage_events (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  event_name text not null check (event_name in (
    'app_opened','session_started','session_ended','project_created',
    'project_saved','project_exported','tool_used','cloud_sync_started','cloud_sync_completed'
  )),
  platform text not null default 'unknown' check (platform in ('android','ios','web','windows','macos','linux','unknown')),
  app_version text,
  occurred_at timestamptz not null default now(),
  properties jsonb not null default '{}'::jsonb check (pg_column_size(properties) <= 1024)
);
create index if not exists lumina_usage_user_time_idx on public.lumina_usage_events(user_id, occurred_at desc);
create index if not exists lumina_usage_event_time_idx on public.lumina_usage_events(event_name, occurred_at desc);

create or replace function public.lumina_is_owner()
returns boolean language sql stable
as $$
  select coalesce((auth.jwt() -> 'app_metadata' ->> 'lumina_role') = 'owner', false);
$$;

alter table public.lumina_profiles enable row level security;
alter table public.lumina_usage_events enable row level security;

drop policy if exists "users_read_own_lumina_profile" on public.lumina_profiles;
create policy "users_read_own_lumina_profile" on public.lumina_profiles
for select to authenticated using (user_id = (select auth.uid()));
drop policy if exists "users_update_own_lumina_profile" on public.lumina_profiles;
create policy "users_update_own_lumina_profile" on public.lumina_profiles
for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
drop policy if exists "lumina_owner_read_all_profiles" on public.lumina_profiles;
create policy "lumina_owner_read_all_profiles" on public.lumina_profiles
for select to authenticated using (public.lumina_is_owner());

drop policy if exists "users_read_own_lumina_events" on public.lumina_usage_events;
create policy "users_read_own_lumina_events" on public.lumina_usage_events
for select to authenticated using (user_id = (select auth.uid()));
drop policy if exists "consenting_users_insert_lumina_events" on public.lumina_usage_events;
create policy "consenting_users_insert_lumina_events" on public.lumina_usage_events
for insert to authenticated with check (
  user_id = (select auth.uid()) and
  exists (select 1 from public.lumina_profiles p where p.user_id = (select auth.uid()) and p.analytics_consent = true)
);
drop policy if exists "lumina_owner_read_all_events" on public.lumina_usage_events;
create policy "lumina_owner_read_all_events" on public.lumina_usage_events
for select to authenticated using (public.lumina_is_owner());

create or replace function public.lumina_handle_new_user()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.lumina_profiles(user_id, display_name, email)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'display_name', ''), new.email)
  on conflict (user_id) do update set email = excluded.email, updated_at = now();
  return new;
end;
$$;
drop trigger if exists lumina_on_auth_user_created on auth.users;
create trigger lumina_on_auth_user_created
after insert or update of email on auth.users
for each row execute function public.lumina_handle_new_user();

revoke all on function public.lumina_handle_new_user() from public, anon, authenticated;
grant select on public.lumina_profiles, public.lumina_usage_events to authenticated;
revoke update on public.lumina_profiles from authenticated;
grant update (display_name, analytics_consent, updated_at) on public.lumina_profiles to authenticated;
grant insert (user_id, event_name, platform, app_version, occurred_at, properties) on public.lumina_usage_events to authenticated;
