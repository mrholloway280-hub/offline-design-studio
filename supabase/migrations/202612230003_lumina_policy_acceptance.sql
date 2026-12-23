-- Record the versions of the policies accepted during account creation.
alter table public.lumina_profiles
  add column if not exists terms_accepted_at timestamptz,
  add column if not exists terms_version text,
  add column if not exists privacy_version text;

create or replace function public.lumina_handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.lumina_profiles (
    user_id, display_name, email, creative_role, experience_level, creative_interests,
    terms_accepted_at, terms_version, privacy_version
  )
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'display_name', ''),
    new.email,
    new.raw_user_meta_data ->> 'creative_role',
    new.raw_user_meta_data ->> 'experience_level',
    coalesce(
      array(
        select jsonb_array_elements_text(
          coalesce(new.raw_user_meta_data -> 'creative_interests', '[]'::jsonb)
        )
      ),
      '{}'::text[]
    ),
    nullif(new.raw_user_meta_data ->> 'terms_accepted_at', '')::timestamptz,
    new.raw_user_meta_data ->> 'terms_version',
    new.raw_user_meta_data ->> 'privacy_version'
  )
  on conflict (user_id) do update set
    email = excluded.email,
    display_name = excluded.display_name,
    creative_role = coalesce(excluded.creative_role, public.lumina_profiles.creative_role),
    experience_level = coalesce(excluded.experience_level, public.lumina_profiles.experience_level),
    creative_interests = case when cardinality(excluded.creative_interests) > 0
      then excluded.creative_interests else public.lumina_profiles.creative_interests end,
    terms_accepted_at = coalesce(excluded.terms_accepted_at, public.lumina_profiles.terms_accepted_at),
    terms_version = coalesce(excluded.terms_version, public.lumina_profiles.terms_version),
    privacy_version = coalesce(excluded.privacy_version, public.lumina_profiles.privacy_version),
    updated_at = now();
  return new;
end;
$$;
