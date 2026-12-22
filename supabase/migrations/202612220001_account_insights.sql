-- VELTRIX STUDIO account profiles and privacy-conscious usage analytics.
-- Apply in the Supabase SQL editor. Never grant owner privileges from client input.

create table if not exists public.veltrix_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  email text not null,
  analytics_consent boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists veltrix_profiles_created_at_idx
  on public.veltrix_profiles (created_at desc);

create table if not exists public.veltrix_usage_events (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  event_name text not null check (event_name in (
    'app_opened', 'session_started', 'session_ended',
    'project_created', 'project_saved', 'project_exported',
    'tool_used', 'cloud_sync_started', 'cloud_sync_completed'
  )),
  platform text not null default 'unknown'
    check (platform in ('android', 'ios', 'web', 'windows', 'macos', 'linux', 'unknown')),
  app_version text not null default 'unknown',
  occurred_at timestamptz not null default now(),
  -- Keep this limited to non-identifying counters/categories. Never put design content here.
  properties jsonb not null default '{}'::jsonb
    check (jsonb_typeof(properties) = 'object'
      and octet_length(properties::text) <= 1024)
);

create index if not exists veltrix_usage_events_user_time_idx
  on public.veltrix_usage_events (user_id, occurred_at desc);
create index if not exists veltrix_usage_events_name_time_idx
  on public.veltrix_usage_events (event_name, occurred_at desc);

create or replace function public.veltrix_is_owner()
returns boolean
language sql
stable
security invoker
set search_path = ''
as $$
  select coalesce((auth.jwt() -> 'app_metadata' ->> 'veltrix_role') = 'owner', false);
$$;

alter table public.veltrix_profiles enable row level security;
alter table public.veltrix_usage_events enable row level security;

drop policy if exists "Users read own VELTRIX profile" on public.veltrix_profiles;
create policy "Users read own VELTRIX profile"
  on public.veltrix_profiles for select to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists "Users update own VELTRIX profile" on public.veltrix_profiles;
create policy "Users update own VELTRIX profile"
  on public.veltrix_profiles for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

drop policy if exists "Owner reads all VELTRIX profiles" on public.veltrix_profiles;
create policy "Owner reads all VELTRIX profiles"
  on public.veltrix_profiles for select to authenticated
  using ((select public.veltrix_is_owner()));

drop policy if exists "Users read own usage events" on public.veltrix_usage_events;
create policy "Users read own usage events"
  on public.veltrix_usage_events for select to authenticated
  using (user_id = (select auth.uid()));

drop policy if exists "Consenting users add own usage events" on public.veltrix_usage_events;
create policy "Consenting users add own usage events"
  on public.veltrix_usage_events for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and exists (
      select 1 from public.veltrix_profiles p
      where p.user_id = (select auth.uid()) and p.analytics_consent = true
    )
  );

drop policy if exists "Owner reads all usage events" on public.veltrix_usage_events;
create policy "Owner reads all usage events"
  on public.veltrix_usage_events for select to authenticated
  using ((select public.veltrix_is_owner()));

create or replace function public.veltrix_handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.veltrix_profiles (user_id, display_name, email)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'display_name', ''),
    coalesce(new.email, '')
  )
  on conflict (user_id) do update
    set email = excluded.email,
        updated_at = now();
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_veltrix on auth.users;
create trigger on_auth_user_created_veltrix
  after insert or update of email on auth.users
  for each row execute procedure public.veltrix_handle_new_user();

-- No client role can set veltrix_role. Assign the single owner claim only
-- from the Supabase Dashboard / trusted server using the Auth Admin API.
