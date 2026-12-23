-- Store each new member's creative identity on their private account profile.
alter table public.lumina_profiles
  add column if not exists creative_role text,
  add column if not exists experience_level text,
  add column if not exists creative_interests text[] not null default '{}'::text[];

create or replace function public.lumina_handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.lumina_profiles (
    user_id, display_name, email, creative_role, experience_level, creative_interests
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
    )
  )
  on conflict (user_id) do update set
    email = excluded.email,
    display_name = excluded.display_name,
    creative_role = excluded.creative_role,
    experience_level = excluded.experience_level,
    creative_interests = excluded.creative_interests,
    updated_at = now();
  return new;
end;
$$;
