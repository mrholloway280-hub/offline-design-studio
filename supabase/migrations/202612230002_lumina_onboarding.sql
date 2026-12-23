-- LUMINA PIXEL production onboarding profile and private avatar storage.
alter table public.lumina_profiles
  add column if not exists username text,
  add column if not exists country text,
  add column if not exists preferred_language text not null default 'English',
  add column if not exists bio text,
  add column if not exists avatar_path text,
  add column if not exists onboarding_step smallint not null default 1,
  add column if not exists onboarding_completed boolean not null default false,
  add column if not exists workspace_name text,
  add column if not exists theme_preference text not null default 'system',
  add column if not exists workspace_experience text,
  add column if not exists measurement_unit text not null default 'px',
  add column if not exists default_canvas_width integer not null default 1080,
  add column if not exists default_canvas_height integer not null default 1080,
  add column if not exists workspace_layout text not null default 'standard';

alter table public.lumina_profiles
  drop constraint if exists lumina_profiles_onboarding_step_check,
  add constraint lumina_profiles_onboarding_step_check check (onboarding_step between 1 and 5),
  drop constraint if exists lumina_profiles_theme_preference_check,
  add constraint lumina_profiles_theme_preference_check check (theme_preference in ('dark','light','system')),
  drop constraint if exists lumina_profiles_workspace_experience_check,
  add constraint lumina_profiles_workspace_experience_check check (workspace_experience is null or workspace_experience in ('Beginner','Intermediate','Professional')),
  drop constraint if exists lumina_profiles_measurement_unit_check,
  add constraint lumina_profiles_measurement_unit_check check (measurement_unit in ('px','in','cm','mm')),
  drop constraint if exists lumina_profiles_canvas_dimensions_check,
  add constraint lumina_profiles_canvas_dimensions_check check (default_canvas_width between 16 and 12000 and default_canvas_height between 16 and 12000);

create unique index if not exists lumina_profiles_username_lower_unique
  on public.lumina_profiles (lower(username))
  where username is not null;

create or replace function public.lumina_username_available(candidate text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select candidate ~ '^[a-zA-Z0-9_]{3,24}$'
    and not exists (
      select 1 from public.lumina_profiles p
      where lower(p.username) = lower(candidate)
        and p.user_id <> (select auth.uid())
    );
$$;
revoke all on function public.lumina_username_available(text) from public, anon;
grant execute on function public.lumina_username_available(text) to authenticated;

grant update (
  display_name, analytics_consent, updated_at,
  creative_role, experience_level, creative_interests,
  username, country, preferred_language, bio, avatar_path,
  onboarding_step, onboarding_completed,
  workspace_name, theme_preference, workspace_experience,
  measurement_unit, default_canvas_width, default_canvas_height, workspace_layout
) on public.lumina_profiles to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('lumina-avatars', 'lumina-avatars', false, 5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set
  public = false,
  file_size_limit = 5242880,
  allowed_mime_types = array['image/jpeg','image/png','image/webp'];

drop policy if exists "lumina_avatar_read_own" on storage.objects;
create policy "lumina_avatar_read_own" on storage.objects
for select to authenticated
using (bucket_id = 'lumina-avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

drop policy if exists "lumina_avatar_insert_own" on storage.objects;
create policy "lumina_avatar_insert_own" on storage.objects
for insert to authenticated
with check (bucket_id = 'lumina-avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

drop policy if exists "lumina_avatar_update_own" on storage.objects;
create policy "lumina_avatar_update_own" on storage.objects
for update to authenticated
using (bucket_id = 'lumina-avatars' and (storage.foldername(name))[1] = (select auth.uid())::text)
with check (bucket_id = 'lumina-avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

drop policy if exists "lumina_avatar_delete_own" on storage.objects;
create policy "lumina_avatar_delete_own" on storage.objects
for delete to authenticated
using (bucket_id = 'lumina-avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);
