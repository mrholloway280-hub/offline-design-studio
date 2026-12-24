create table if not exists public.lumina_admob_paid_events (
  id bigint generated always as identity primary key,
  event_key uuid not null unique,
  user_id uuid not null references auth.users(id) on delete cascade,
  ad_unit_id text not null,
  mediation_adapter text,
  value_micros bigint not null default 0 check (value_micros >= 0),
  currency_code text not null check (currency_code ~ '^[A-Z]{3}$'),
  precision_type text not null check (precision_type in ('unknown','estimated','publisher_provided','precise')),
  platform text not null default 'unknown' check (platform in ('android','ios','web','windows','macos','linux','unknown')),
  recorded_at timestamptz not null default now()
);
create index if not exists lumina_admob_paid_events_time_idx on public.lumina_admob_paid_events(recorded_at desc);
alter table public.lumina_admob_paid_events enable row level security;
drop policy if exists "owner reads admob paid events" on public.lumina_admob_paid_events;
create policy "owner reads admob paid events" on public.lumina_admob_paid_events for select to authenticated using ((select public.lumina_is_owner()));
drop policy if exists "users insert own consented admob paid events" on public.lumina_admob_paid_events;
create policy "users insert own consented admob paid events" on public.lumina_admob_paid_events for insert to authenticated
with check (
 user_id = (select auth.uid())
 and exists (select 1 from public.lumina_profiles p where p.user_id = (select auth.uid()) and p.analytics_consent = true)
);
grant select on public.lumina_admob_paid_events to authenticated;
grant insert (event_key,user_id,ad_unit_id,mediation_adapter,value_micros,currency_code,precision_type,platform) on public.lumina_admob_paid_events to authenticated;
grant usage, select on sequence public.lumina_admob_paid_events_id_seq to authenticated;

create or replace function public.lumina_record_admob_paid_event(
 p_event_key uuid, p_ad_unit_id text, p_value_micros bigint, p_currency_code text,
 p_precision_type text, p_platform text default 'unknown', p_mediation_adapter text default null
)
returns boolean
language plpgsql
security invoker
set search_path = ''
as $$
begin
 if auth.uid() is null then return false; end if;
 if p_event_key is null or p_ad_unit_id is null or length(p_ad_unit_id) > 160 then return false; end if;
 if p_value_micros is null or p_value_micros < 0 then return false; end if;
 if p_currency_code is null or p_currency_code !~ '^[A-Z]{3}$' then return false; end if;
 if not exists (select 1 from public.lumina_profiles p where p.user_id = auth.uid() and p.analytics_consent = true) then
   return false;
 end if;
 insert into public.lumina_admob_paid_events(
   event_key,user_id,ad_unit_id,mediation_adapter,value_micros,currency_code,precision_type,platform
 ) values (
   p_event_key,auth.uid(),p_ad_unit_id,left(p_mediation_adapter,160),p_value_micros,p_currency_code,
   case when p_precision_type in ('unknown','estimated','publisher_provided','precise') then p_precision_type else 'unknown' end,
   case when p_platform in ('android','ios','web','windows','macos','linux') then p_platform else 'unknown' end
 ) on conflict (event_key) do nothing;
 return true;
end;
$$;
revoke all on function public.lumina_record_admob_paid_event(uuid,text,bigint,text,text,text,text) from public, anon;
grant execute on function public.lumina_record_admob_paid_event(uuid,text,bigint,text,text,text,text) to authenticated;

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
   'new_users_30d',(select count(*) from auth.users where created_at >= pg_catalog.now()-interval '30 days'),
   'activity_events',(select count(*) from public.lumina_activity_events),
   'verified_activity_events',(select count(*) from public.lumina_activity_events where verification_status='verified'),
   'completed_designs',(select count(*) from public.lumina_activity_events where event_name='design_completed' and verification_status='verified'),
   'exports',(select count(*) from public.lumina_activity_events where event_name='project_exported' and verification_status='verified'),
   'lifetime_activity_points',coalesce((select lifetime_activity_points from public.lumina_owner_reward_wallet where owner_user_id=v_owner_id),0),
   'available_fund_usd',coalesce((select available_fund_usd from public.lumina_owner_reward_wallet where owner_user_id=v_owner_id),0),
   'withdrawn_usd',coalesce((select withdrawn_usd from public.lumina_owner_reward_wallet where owner_user_id=v_owner_id),0),
   'estimated_ad_revenue_usd',(select coalesce(sum(estimated_revenue_usd),0) from public.lumina_admob_revenue_reports),
   'finalized_ad_revenue_usd',(select coalesce(sum(finalized_revenue_usd),0) from public.lumina_admob_revenue_reports),
   'settled_ad_revenue_usd',(select coalesce(sum(settled_revenue_usd),0) from public.lumina_admob_revenue_reports where settlement_status='settled'),
   'sdk_paid_event_estimate_usd',(select coalesce(sum(value_micros),0)::numeric/1000000 from public.lumina_admob_paid_events where currency_code='USD')
 ) into v_result;
 return v_result;
end;
$$;
revoke all on function public.lumina_owner_dashboard_summary() from public, anon;
grant execute on function public.lumina_owner_dashboard_summary() to authenticated;