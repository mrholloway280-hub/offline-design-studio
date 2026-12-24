drop policy if exists "users submit own activity events" on public.lumina_activity_events;
create policy "users submit own consented activity events"
on public.lumina_activity_events for insert to authenticated
with check (
  user_id = (select auth.uid())
  and exists (
    select 1 from public.lumina_profiles p
    where p.user_id = (select auth.uid()) and p.analytics_consent = true
  )
);

create or replace function public.lumina_record_activity_event(
  p_event_key uuid, p_event_name text, p_platform text default 'unknown', p_properties jsonb default '{}'::jsonb
)
returns jsonb
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_event public.lumina_activity_events%rowtype;
begin
  if auth.uid() is null then raise exception 'Sign in required' using errcode = '42501'; end if;
  if p_event_key is null then raise exception 'Event idempotency key required'; end if;
  if pg_catalog.octet_length(coalesce(p_properties,'{}'::jsonb)::text) > 1024 then raise exception 'Activity properties too large'; end if;
  if not exists (
    select 1 from public.lumina_profiles p
    where p.user_id = auth.uid() and p.analytics_consent = true
  ) then
    return pg_catalog.jsonb_build_object('verification_status','not_recorded','reason','analytics_consent_required');
  end if;

  insert into public.lumina_activity_events(user_id,event_key,event_name,platform,properties)
  values (
    auth.uid(), p_event_key, p_event_name,
    case when p_platform in ('android','ios','web','windows','macos','linux') then p_platform else 'unknown' end,
    coalesce(p_properties,'{}'::jsonb)
  )
  on conflict (user_id,event_key) do nothing
  returning * into v_event;

  if v_event.id is null then
    select * into v_event from public.lumina_activity_events
      where user_id = auth.uid() and event_key = p_event_key;
  end if;

  return pg_catalog.jsonb_build_object(
    'event_id',v_event.id,'verification_status',v_event.verification_status,
    'points_awarded',v_event.points_awarded,'reason',v_event.rejection_reason
  );
end;
$$;

create or replace function public.lumina_owner_dashboard_summary()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_owner_id uuid;
  v_result jsonb;
begin
  if not coalesce((auth.jwt() -> 'app_metadata' ->> 'lumina_role') = 'owner', false) then
    raise exception 'Owner access required' using errcode = '42501';
  end if;
  v_owner_id := auth.uid();

  select pg_catalog.jsonb_build_object(
    'total_users', (select count(*) from auth.users),
    'registered_users', (select count(*) from auth.users where deleted_at is null),
    'daily_active_users', (select count(distinct user_id) from (
      select user_id from public.lumina_usage_events where occurred_at >= pg_catalog.now() - interval '1 day'
      union select user_id from public.lumina_activity_events where occurred_at >= pg_catalog.now() - interval '1 day'
    ) active_users),
    'weekly_active_users', (select count(distinct user_id) from (
      select user_id from public.lumina_usage_events where occurred_at >= pg_catalog.now() - interval '7 days'
      union select user_id from public.lumina_activity_events where occurred_at >= pg_catalog.now() - interval '7 days'
    ) active_users),
    'monthly_active_users', (select count(distinct user_id) from (
      select user_id from public.lumina_usage_events where occurred_at >= pg_catalog.now() - interval '30 days'
      union select user_id from public.lumina_activity_events where occurred_at >= pg_catalog.now() - interval '30 days'
    ) active_users),
    'new_users_30d', (select count(*) from auth.users where created_at >= pg_catalog.now() - interval '30 days'),
    'activity_events', (select count(*) from public.lumina_activity_events),
    'verified_activity_events', (select count(*) from public.lumina_activity_events where verification_status = 'verified'),
    'completed_designs', (select count(*) from public.lumina_activity_events where event_name = 'design_completed' and verification_status = 'verified'),
    'exports', (select count(*) from public.lumina_activity_events where event_name = 'project_exported' and verification_status = 'verified'),
    'lifetime_activity_points', coalesce((select lifetime_activity_points from public.lumina_owner_reward_wallet where owner_user_id = v_owner_id),0),
    'available_fund_usd', coalesce((select available_fund_usd from public.lumina_owner_reward_wallet where owner_user_id = v_owner_id),0),
    'withdrawn_usd', coalesce((select withdrawn_usd from public.lumina_owner_reward_wallet where owner_user_id = v_owner_id),0),
    'estimated_ad_revenue_usd', (select coalesce(sum(estimated_revenue_usd),0) from public.lumina_admob_revenue_reports),
    'finalized_ad_revenue_usd', (select coalesce(sum(finalized_revenue_usd),0) from public.lumina_admob_revenue_reports),
    'settled_ad_revenue_usd', (select coalesce(sum(settled_revenue_usd),0) from public.lumina_admob_revenue_reports where settlement_status = 'settled')
  ) into v_result;
  return v_result;
end;
$$;
revoke all on function public.lumina_owner_dashboard_summary() from public, anon;
grant execute on function public.lumina_owner_dashboard_summary() to authenticated;