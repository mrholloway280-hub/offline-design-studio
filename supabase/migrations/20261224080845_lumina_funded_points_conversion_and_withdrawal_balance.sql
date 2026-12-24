alter table public.lumina_owner_reward_wallet
  add column if not exists available_withdrawal_usd numeric(18,2) not null default 0
  check (available_withdrawal_usd >= 0);

create or replace function public.lumina_owner_convert_funded_points(
  p_points numeric, p_request_key uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_owner_id uuid;
  v_rate numeric(18,6);
  v_wallet public.lumina_owner_reward_wallet%rowtype;
  v_unredeemed numeric(18,4);
  v_funded_points numeric(18,4);
  v_amount numeric(18,2);
  v_existing public.lumina_owner_reward_ledger%rowtype;
begin
  if not coalesce((auth.jwt() -> 'app_metadata' ->> 'lumina_role') = 'owner', false) then
    raise exception 'Owner access required' using errcode = '42501';
  end if;
  if p_request_key is null or p_points is null or p_points <= 0 or p_points > 1000000 then
    raise exception 'Invalid funded points conversion request';
  end if;
  v_owner_id := auth.uid();

  select * into v_existing
  from public.lumina_owner_reward_ledger
  where idempotency_key = 'convert:' || p_request_key::text;
  if found then
    return pg_catalog.jsonb_build_object(
      'converted_points', -v_existing.points_delta,
      'amount_usd', v_existing.usd_delta,
      'idempotent_replay', true
    );
  end if;

  select usd_per_point into v_rate
  from public.lumina_owner_reward_settings where singleton = true;
  if v_rate is null or v_rate <= 0 then raise exception 'USD point conversion rate is not configured'; end if;

  select * into v_wallet
  from public.lumina_owner_reward_wallet
  where owner_user_id = v_owner_id
  for update;
  if not found then raise exception 'Owner reward wallet not found'; end if;

  v_unredeemed := greatest(v_wallet.lifetime_activity_points - v_wallet.redeemed_activity_points, 0);
  v_funded_points := least(v_unredeemed, v_wallet.available_fund_usd / v_rate);
  v_amount := round(p_points * v_rate, 2);

  if p_points > v_funded_points or v_amount <= 0 or v_amount > v_wallet.available_fund_usd then
    raise exception 'Insufficient funded redeemable points or reward fund balance';
  end if;

  update public.lumina_owner_reward_wallet
  set available_fund_usd = available_fund_usd - v_amount,
      available_withdrawal_usd = available_withdrawal_usd + v_amount,
      redeemed_activity_points = redeemed_activity_points + p_points,
      updated_at = pg_catalog.now()
  where owner_user_id = v_owner_id;

  insert into public.lumina_owner_reward_ledger(
    owner_user_id, entry_type, points_delta, usd_delta, description, idempotency_key
  ) values (
    v_owner_id, 'funded_conversion', -p_points, v_amount,
    'Converted funded activity points to withdrawable USD',
    'convert:' || p_request_key::text
  );

  insert into public.lumina_owner_audit_logs(actor_user_id, action, entity_type, details)
  values (v_owner_id, 'funded_points_converted', 'owner_reward_wallet',
    pg_catalog.jsonb_build_object('points',p_points,'usd',v_amount,'usd_per_point',v_rate));

  return pg_catalog.jsonb_build_object(
    'converted_points',p_points,
    'amount_usd',v_amount,
    'available_withdrawal_usd',v_wallet.available_withdrawal_usd + v_amount,
    'remaining_reward_fund_usd',v_wallet.available_fund_usd - v_amount,
    'idempotent_replay',false
  );
end;
$$;
revoke all on function public.lumina_owner_convert_funded_points(numeric,uuid) from public, anon;
grant execute on function public.lumina_owner_convert_funded_points(numeric,uuid) to authenticated;

create or replace function public.lumina_owner_request_withdrawal(
 p_amount_usd numeric, p_destination_label text, p_destination_token text default null
)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
 v_owner_id uuid;
 v_withdrawal_id bigint;
 v_available numeric(18,2);
begin
 if not coalesce((auth.jwt() -> 'app_metadata' ->> 'lumina_role') = 'owner', false) then
   raise exception 'Owner access required' using errcode = '42501';
 end if;
 if p_amount_usd is null or p_amount_usd <= 0 or p_amount_usd > 1000000 then
   raise exception 'Invalid withdrawal amount';
 end if;
 if p_destination_label is null or length(pg_catalog.btrim(p_destination_label)) < 3 or length(p_destination_label) > 120 then
   raise exception 'A valid payout destination label is required';
 end if;
 v_owner_id := auth.uid();
 select available_withdrawal_usd into v_available
 from public.lumina_owner_reward_wallet where owner_user_id=v_owner_id for update;
 if v_available is null or v_available < p_amount_usd then
   raise exception 'Insufficient converted, funded USD balance';
 end if;

 update public.lumina_owner_reward_wallet
 set available_withdrawal_usd=available_withdrawal_usd-p_amount_usd, updated_at=pg_catalog.now()
 where owner_user_id=v_owner_id;

 insert into public.lumina_owner_withdrawals(owner_user_id,amount_usd,payout_destination_label,payout_destination_token)
 values (v_owner_id,p_amount_usd,pg_catalog.btrim(p_destination_label),p_destination_token)
 returning id into v_withdrawal_id;

 insert into public.lumina_owner_reward_fund_ledger(
   entry_type,amount_usd,status,idempotency_key,description
 ) values (
   'withdrawal_reservation',-p_amount_usd,'reserved',
   'withdrawal:'||v_withdrawal_id::text,
   'Converted USD reserved for owner withdrawal request'
 );

 insert into public.lumina_owner_reward_ledger(
   owner_user_id,entry_type,points_delta,usd_delta,description,idempotency_key
 ) values (
   v_owner_id,'withdrawal_debit',0,-p_amount_usd,
   'Withdrawable USD reserved for payout request',
   'withdrawal-debit:'||v_withdrawal_id::text
 );

 insert into public.lumina_owner_audit_logs(actor_user_id,action,entity_type,entity_id,details)
 values (v_owner_id,'withdrawal_requested','owner_withdrawal',v_withdrawal_id::text,
   pg_catalog.jsonb_build_object('amount_usd',p_amount_usd));

 return v_withdrawal_id;
end;
$$;
revoke all on function public.lumina_owner_request_withdrawal(numeric,text,text) from public, anon;
grant execute on function public.lumina_owner_request_withdrawal(numeric,text,text) to authenticated;

create or replace function public.lumina_owner_cancel_withdrawal(p_withdrawal_id bigint)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
 v_withdrawal public.lumina_owner_withdrawals%rowtype;
begin
 if not coalesce((auth.jwt() -> 'app_metadata' ->> 'lumina_role') = 'owner', false) then
   raise exception 'Owner access required' using errcode = '42501';
 end if;
 select * into v_withdrawal
 from public.lumina_owner_withdrawals
 where id=p_withdrawal_id and owner_user_id=auth.uid()
 for update;
 if not found then raise exception 'Withdrawal request not found'; end if;
 if v_withdrawal.status <> 'pending' then
   raise exception 'Only pending withdrawals can be cancelled';
 end if;

 update public.lumina_owner_withdrawals
 set status='rejected', rejection_reason='Cancelled by owner', processed_at=pg_catalog.now()
 where id=p_withdrawal_id;

 update public.lumina_owner_reward_wallet
 set available_withdrawal_usd=available_withdrawal_usd+v_withdrawal.amount_usd,
     updated_at=pg_catalog.now()
 where owner_user_id=auth.uid();

 insert into public.lumina_owner_reward_fund_ledger(
   entry_type,amount_usd,status,idempotency_key,description
 ) values (
   'withdrawal_release',v_withdrawal.amount_usd,'available',
   'withdrawal-release:'||p_withdrawal_id::text,
   'Funds released after owner cancelled pending withdrawal'
 ) on conflict (idempotency_key) do nothing;

 insert into public.lumina_owner_reward_ledger(
   owner_user_id,entry_type,points_delta,usd_delta,description,idempotency_key
 ) values (
   auth.uid(),'adjustment',0,v_withdrawal.amount_usd,
   'USD returned after withdrawal cancellation',
   'withdrawal-release:'||p_withdrawal_id::text
 ) on conflict (idempotency_key) do nothing;

 insert into public.lumina_owner_audit_logs(actor_user_id,action,entity_type,entity_id,details)
 values (auth.uid(),'withdrawal_cancelled','owner_withdrawal',p_withdrawal_id::text,
   pg_catalog.jsonb_build_object('amount_usd',v_withdrawal.amount_usd));

 return true;
end;
$$;
revoke all on function public.lumina_owner_cancel_withdrawal(bigint) from public, anon;
grant execute on function public.lumina_owner_cancel_withdrawal(bigint) to authenticated;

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
   raise exception 'Owner access required' using errcode='42501';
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
$$;
revoke all on function public.lumina_owner_dashboard_summary() from public, anon;
grant execute on function public.lumina_owner_dashboard_summary() to authenticated;