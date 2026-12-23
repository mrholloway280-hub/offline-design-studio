-- Enforce onboarding completion server-side so a client cannot bypass the
-- required profile, creative preferences, or workspace stages.
alter table public.lumina_profiles
  drop constraint if exists lumina_profiles_username_format_check,
  add constraint lumina_profiles_username_format_check
    check (username is null or username ~ '^[A-Za-z0-9_]{3,24}$');

revoke update (onboarding_completed) on public.lumina_profiles from authenticated;

create or replace function public.lumina_complete_onboarding()
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  completed boolean := false;
begin
  if (select auth.uid()) is null then
    return false;
  end if;

  update public.lumina_profiles
  set onboarding_completed = true,
      onboarding_step = 5,
      updated_at = now()
  where user_id = (select auth.uid())
    and nullif(trim(display_name), '') is not null
    and username is not null
    and country is not null
    and nullif(trim(preferred_language), '') is not null
    and cardinality(creative_interests) > 0
    and nullif(trim(workspace_name), '') is not null
    and workspace_experience in ('Beginner','Intermediate','Professional')
    and theme_preference in ('dark','light','system')
    and measurement_unit in ('px','in','cm','mm')
    and default_canvas_width between 16 and 12000
    and default_canvas_height between 16 and 12000
  returning true into completed;

  return coalesce(completed, false);
end;
$$;

revoke all on function public.lumina_complete_onboarding() from public, anon;
grant execute on function public.lumina_complete_onboarding() to authenticated;
