create or replace function public.lumina_owner_activity_leaderboard()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
 v_result jsonb;
begin
 if not coalesce((auth.jwt() -> 'app_metadata' ->> 'lumina_role') = 'owner', false) then
   raise exception 'Owner access required' using errcode='42501';
 end if;
 select pg_catalog.jsonb_build_object(
  'designers',coalesce((
    select pg_catalog.jsonb_agg(pg_catalog.to_jsonb(d))
    from (
      select e.user_id,
        coalesce(nullif(pg_catalog.btrim(p.display_name),''),nullif(pg_catalog.btrim(p.username),''),'Designer') as designer_name,
        count(*)::integer as verified_activities,
        count(*) filter (where e.event_name='design_completed')::integer as completed_designs,
        count(*) filter (where e.event_name='project_exported')::integer as exports
      from public.lumina_activity_events e
      join public.lumina_profiles p on p.user_id=e.user_id
      where e.verification_status='verified'
        and e.occurred_at >= pg_catalog.now()-interval '30 days'
      group by e.user_id,p.display_name,p.username
      order by count(*) desc
      limit 10
    ) d
  ),'[]'::jsonb),
  'tools',coalesce((
    select pg_catalog.jsonb_agg(pg_catalog.to_jsonb(t))
    from (
      select e.properties ->> 'tool' as tool_name,count(*)::integer as usage_count
      from public.lumina_activity_events e
      where e.verification_status='verified'
        and e.event_name='tool_used'
        and e.properties ? 'tool'
        and e.occurred_at >= pg_catalog.now()-interval '30 days'
      group by e.properties ->> 'tool'
      order by count(*) desc
      limit 10
    ) t
  ),'[]'::jsonb)
 ) into v_result;
 return v_result;
end;
$$;
revoke all on function public.lumina_owner_activity_leaderboard() from public, anon;
grant execute on function public.lumina_owner_activity_leaderboard() to authenticated;