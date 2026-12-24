create or replace function public.lumina_owner_dashboard_summary()
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_owner_id uuid;
  v_result jsonb;
begin
  if not coalesce((auth.jwt() -> 'app_metadata' ->> 'lumina_role') = 'owner', false) then
    raise exception 'Owner access required' using errcode = '42501';
  end if;
  v_owner_id := auth.uid();

  select pg_catalog.jsonb_build_object(
    'total_users',(select count(*) from auth.users),
    'registered_users',(select count(*) from auth.users where deleted_at is null),
    'daily_active_users',(select count(distinct user_id) from (
      select user_id from public.lumina_usage_events where occurred_at >= pg_catalog.now()-interval '1 day'
      union select user_id from public.lumina_activity_events where occurred_at >= pg_catalog.now()-interval '1 day'
    ) active_users),
    'weekly_active_users',(select count(distinct user_id) from (
      select user_id from public.lumina_usage_events where occurred_at >= pg_catalog.now()-interval '7 days'
      union select user_id from public.lumina_activity_events where occurred_at >= pg_catalog.now()-interval '7 days'
    ) active_users),
    'monthly_active_users',(select count(distinct user_id) from (
      select user_id from public.lumina_usage_events where occurred_at >= pg_catalog.now()-interval '30 days'
      union select user_id from public.lumina_activity_events where occurred_at >= pg_catalog.now()-interval '30 days'
    ) active_users),
    'new_users_30d',(select count(*) from auth.users where deleted_at is null and created_at >= pg_catalog.now()-interval '30 days'),
    'consented_sessions_30d',(select count(*) from public.lumina_usage_events
      where event_name='session_started' and occurred_at >= pg_catalog.now()-interval '30 days'),
    'consented_session_users_30d',(select count(distinct user_id) from public.lumina_usage_events
      where event_name='session_started' and occurred_at >= pg_catalog.now()-interval '30 days'),
    'activity_events',(select count(*) from public.lumina_activity_events),
    'verified_activity_events',(select count(*) from public.lumina_activity_events where verification_status='verified'),
    'completed_designs',(select count(*) from public.lumina_activity_events where event_name='design_completed' and verification_status='verified'),
    'exports',(select count(*) from public.lumina_activity_events where event_name='project_exported' and verification_status='verified'),
    'lifetime_activity_points',coalesce((select lifetime_activity_points from public.lumina_owner_reward_wallet where owner_user_id=v_owner_id),0),
    'redeemed_activity_points',coalesce((select redeemed_activity_points from public.lumina_owner_reward_wallet where owner_user_id=v_owner_id),0),
    'available_fund_usd',coalesce((select available_fund_usd from public.lumina_owner_reward_wallet where owner_user_id=v_owner_id),0),
    'available_withdrawal_usd',coalesce((select available_withdrawal_usd from public.lumina_owner_reward_wallet where owner_user_id=v_owner_id),0),
    'withdrawn_usd',coalesce((select withdrawn_usd from public.lumina_owner_reward_wallet where owner_user_id=v_owner_id),0),
    'estimated_ad_revenue_usd',(select coalesce(sum(estimated_revenue_usd),0) from public.lumina_admob_revenue_reports),
    'finalized_ad_revenue_usd',(select coalesce(sum(finalized_revenue_usd),0) from public.lumina_admob_revenue_reports),
    'settled_ad_revenue_usd',(select coalesce(sum(settled_revenue_usd),0) from public.lumina_admob_revenue_reports where settlement_status='settled'),
    'sdk_paid_event_estimate_usd',(select coalesce(sum(value_micros),0)::numeric/1000000 from public.lumina_admob_paid_events where currency_code='USD'),
    'funded_redeemable_points',coalesce((
      select least(
        greatest(w.lifetime_activity_points-w.redeemed_activity_points,0),
        w.available_fund_usd/s.usd_per_point
      ) from public.lumina_owner_reward_wallet w
      cross join public.lumina_owner_reward_settings s
      where w.owner_user_id=v_owner_id and s.singleton=true
    ),0)
  ) into v_result;

  return v_result;
end;
$function$;
