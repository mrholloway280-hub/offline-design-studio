
create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

create table if not exists public.lumina_owner_reward_settings (
  singleton boolean primary key default true check (singleton),
  usd_per_point numeric(18,6) not null default 1 check (usd_per_point > 0),
  ad_revenue_allocation_percent numeric(5,2) not null default 20 check (ad_revenue_allocation_percent between 0 and 100),
  updated_at timestamptz not null default now(),
  updated_by uuid references auth.users(id)
);

insert into public.lumina_owner_reward_settings(singleton)
values (true) on conflict (singleton) do nothing;

create table if not exists public.lumina_owner_reward_rules (
  activity_name text primary key,
  points_per_event numeric(18,4) not null default 0 check (points_per_event >= 0),
  daily_limit integer not null default 1 check (daily_limit between 0 and 1000),
  cooldown_seconds integer not null default 0 check (cooldown_seconds between 0 and 86400),
  enabled boolean not null default true,
  updated_at timestamptz not null default now()
);

insert into public.lumina_owner_reward_rules(activity_name, points_per_event, daily_limit, cooldown_seconds)
values
 ('tool_used', 1, 10, 300),
 ('project_created', 5, 5, 60),
 ('project_saved', 1, 10, 120),
 ('project_exported', 3, 10, 120),
 ('design_completed', 5, 5, 300),
 ('ai_operation', 5, 10, 120),
 ('image_edited', 1, 10, 120),
 ('background_removed', 2, 5, 300)
on conflict (activity_name) do nothing;

create table if not exists public.lumina_activity_events (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  event_key uuid not null,
  event_name text not null check (event_name in (
    'tool_used','project_created','project_saved','project_exported',
    'design_completed','ai_operation','image_edited','background_removed'
  )),
  platform text not null default 'unknown' check (platform in ('android','ios','web','windows','macos','linux','unknown')),
  properties jsonb not null default '{}'::jsonb check (jsonb_typeof(properties) = 'object' and pg_column_size(properties) <= 1024),
  verification_status text not null default 'pending' check (verification_status in ('pending','verified','rejected','ignored')),
  points_awarded numeric(18,4) not null default 0 check (points_awarded >= 0),
  rejection_reason text,
  occurred_at timestamptz not null default now(),
  verified_at timestamptz,
  unique(user_id, event_key)
);

create index if not exists lumina_activity_events_time_idx on public.lumina_activity_events(occurred_at desc);
create index if not exists lumina_activity_events_name_time_idx on public.lumina_activity_events(event_name, occurred_at desc);
create index if not exists lumina_activity_events_user_name_time_idx on public.lumina_activity_events(user_id, event_name, occurred_at desc);

create table if not exists public.lumina_owner_reward_wallet (
  owner_user_id uuid primary key references auth.users(id) on delete restrict,
  lifetime_activity_points numeric(18,4) not null default 0 check (lifetime_activity_points >= 0),
  redeemed_activity_points numeric(18,4) not null default 0 check (redeemed_activity_points >= 0),
  available_fund_usd numeric(18,2) not null default 0 check (available_fund_usd >= 0),
  withdrawn_usd numeric(18,2) not null default 0 check (withdrawn_usd >= 0),
  updated_at timestamptz not null default now()
);

insert into public.lumina_owner_reward_wallet(owner_user_id)
select id from auth.users
where raw_app_meta_data ->> 'lumina_role' = 'owner'
  and email_confirmed_at is not null
on conflict (owner_user_id) do nothing;

create table if not exists public.lumina_owner_reward_ledger (
  id bigint generated always as identity primary key,
  owner_user_id uuid not null references auth.users(id) on delete restrict,
  activity_event_id bigint unique references public.lumina_activity_events(id) on delete restrict,
  entry_type text not null check (entry_type in ('activity_credit','activity_reversal','funded_conversion','withdrawal_debit','adjustment')),
  points_delta numeric(18,4) not null default 0,
  usd_delta numeric(18,2) not null default 0,
  description text not null,
  idempotency_key text not null unique,
  created_at timestamptz not null default now()
);

create index if not exists lumina_owner_reward_ledger_time_idx on public.lumina_owner_reward_ledger(created_at desc);

create table if not exists public.lumina_admob_revenue_reports (
  id bigint generated always as identity primary key,
  provider text not null default 'admob' check (provider = 'admob'),
  report_date date not null,
  placement_key text,
  impressions bigint not null default 0 check (impressions >= 0),
  clicks bigint not null default 0 check (clicks >= 0),
  estimated_revenue_usd numeric(18,6) not null default 0 check (estimated_revenue_usd >= 0),
  finalized_revenue_usd numeric(18,6) not null default 0 check (finalized_revenue_usd >= 0),
  settled_revenue_usd numeric(18,6) not null default 0 check (settled_revenue_usd >= 0),
  settlement_status text not null default 'estimated' check (settlement_status in ('estimated','finalized','settled','adjusted','reversed')),
  source_reference text not null unique,
  source_payload jsonb not null default '{}'::jsonb check (jsonb_typeof(source_payload) = 'object' and pg_column_size(source_payload) <= 8192),
  imported_at timestamptz not null default now(),
  settled_at timestamptz,
  created_by uuid references auth.users(id)
);

create index if not exists lumina_admob_reports_date_idx on public.lumina_admob_revenue_reports(report_date desc);

create table if not exists public.lumina_owner_reward_fund_ledger (
  id bigint generated always as identity primary key,
  source_report_id bigint unique references public.lumina_admob_revenue_reports(id) on delete restrict,
  entry_type text not null check (entry_type in ('ad_revenue_allocation','adjustment','withdrawal_reservation','withdrawal_release')),
  gross_settled_usd numeric(18,2) not null default 0 check (gross_settled_usd >= 0),
  allocation_percent numeric(5,2) not null default 0 check (allocation_percent between 0 and 100),
  amount_usd numeric(18,2) not null check (amount_usd <> 0),
  status text not null default 'available' check (status in ('pending','available','reserved','reversed')),
  idempotency_key text not null unique,
  description text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.lumina_owner_withdrawals (
  id bigint generated always as identity primary key,
  owner_user_id uuid not null references auth.users(id) on delete restrict,
  amount_usd numeric(18,2) not null check (amount_usd > 0),
  currency text not null default 'USD' check (currency = 'USD'),
  payout_destination_label text not null,
  payout_destination_token text,
  status text not null default 'pending' check (status in ('pending','processing','completed','rejected')),
  provider_reference text unique,
  requested_at timestamptz not null default now(),
  processed_at timestamptz,
  rejection_reason text
);

create index if not exists lumina_owner_withdrawals_owner_time_idx on public.lumina_owner_withdrawals(owner_user_id, requested_at desc);

create table if not exists public.lumina_owner_audit_logs (
  id bigint generated always as identity primary key,
  actor_user_id uuid references auth.users(id),
  action text not null,
  entity_type text not null,
  entity_id text,
  details jsonb not null default '{}'::jsonb check (jsonb_typeof(details) = 'object' and pg_column_size(details) <= 4096),
  created_at timestamptz not null default now()
);

-- All exposed financial/analytics tables use RLS. Only the signed-in owner sees private finance data.
alter table public.lumina_owner_reward_settings enable row level security;
alter table public.lumina_owner_reward_rules enable row level security;
alter table public.lumina_activity_events enable row level security;
alter table public.lumina_owner_reward_wallet enable row level security;
alter table public.lumina_owner_reward_ledger enable row level security;
alter table public.lumina_admob_revenue_reports enable row level security;
alter table public.lumina_owner_reward_fund_ledger enable row level security;
alter table public.lumina_owner_withdrawals enable row level security;
alter table public.lumina_owner_audit_logs enable row level security;

drop policy if exists "owner reads reward settings" on public.lumina_owner_reward_settings;
create policy "owner reads reward settings" on public.lumina_owner_reward_settings for select to authenticated using ((select public.lumina_is_owner()));
drop policy if exists "owner updates reward settings" on public.lumina_owner_reward_settings;
create policy "owner updates reward settings" on public.lumina_owner_reward_settings for update to authenticated using ((select public.lumina_is_owner())) with check ((select public.lumina_is_owner()));

drop policy if exists "owner manages reward rules" on public.lumina_owner_reward_rules;
create policy "owner manages reward rules" on public.lumina_owner_reward_rules for all to authenticated using ((select public.lumina_is_owner())) with check ((select public.lumina_is_owner()));

drop policy if exists "owner reads activity events" on public.lumina_activity_events;
create policy "owner reads activity events" on public.lumina_activity_events for select to authenticated using ((select public.lumina_is_owner()));
drop policy if exists "users submit own activity events" on public.lumina_activity_events;
create policy "users submit own activity events" on public.lumina_activity_events for insert to authenticated with check (user_id = (select auth.uid()));

drop policy if exists "owner reads reward wallet" on public.lumina_owner_reward_wallet;
create policy "owner reads reward wallet" on public.lumina_owner_reward_wallet for select to authenticated using ((select public.lumina_is_owner()));
drop policy if exists "owner reads reward ledger" on public.lumina_owner_reward_ledger;
create policy "owner reads reward ledger" on public.lumina_owner_reward_ledger for select to authenticated using ((select public.lumina_is_owner()));
drop policy if exists "owner reads admob reports" on public.lumina_admob_revenue_reports;
create policy "owner reads admob reports" on public.lumina_admob_revenue_reports for select to authenticated using ((select public.lumina_is_owner()));
drop policy if exists "owner manages admob reports" on public.lumina_admob_revenue_reports;
create policy "owner manages admob reports" on public.lumina_admob_revenue_reports for all to authenticated using ((select public.lumina_is_owner())) with check ((select public.lumina_is_owner()));
drop policy if exists "owner reads reward fund ledger" on public.lumina_owner_reward_fund_ledger;
create policy "owner reads reward fund ledger" on public.lumina_owner_reward_fund_ledger for select to authenticated using ((select public.lumina_is_owner()));
drop policy if exists "owner reads withdrawals" on public.lumina_owner_withdrawals;
create policy "owner reads withdrawals" on public.lumina_owner_withdrawals for select to authenticated using ((select public.lumina_is_owner()));
drop policy if exists "owner requests withdrawals" on public.lumina_owner_withdrawals;
create policy "owner requests withdrawals" on public.lumina_owner_withdrawals for insert to authenticated with check (owner_user_id = (select auth.uid()) and (select public.lumina_is_owner()));
drop policy if exists "owner reads audit logs" on public.lumina_owner_audit_logs;
create policy "owner reads audit logs" on public.lumina_owner_audit_logs for select to authenticated using ((select public.lumina_is_owner()));

grant select on public.lumina_owner_reward_settings, public.lumina_owner_reward_rules,
 public.lumina_owner_reward_wallet, public.lumina_owner_reward_ledger,
 public.lumina_admob_revenue_reports, public.lumina_owner_reward_fund_ledger,
 public.lumina_owner_withdrawals, public.lumina_owner_audit_logs to authenticated;
grant update on public.lumina_owner_reward_settings to authenticated;
grant select, update on public.lumina_owner_reward_rules to authenticated;
grant select, insert, update on public.lumina_admob_revenue_reports to authenticated;
grant select, insert on public.lumina_owner_withdrawals to authenticated;
grant select on public.lumina_activity_events to authenticated;
grant insert (user_id,event_key,event_name,platform,properties) on public.lumina_activity_events to authenticated;
grant usage, select on sequence public.lumina_activity_events_id_seq to authenticated;

create or replace function private.process_lumina_activity_event()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_rule public.lumina_owner_reward_rules%rowtype;
  v_owner_id uuid;
  v_daily_count integer;
  v_last_event timestamptz;
begin
  new.occurred_at := pg_catalog.now();
  new.verification_status := 'pending';
  new.points_awarded := 0;
  new.verified_at := null;
  new.rejection_reason := null;

  select id into v_owner_id
  from auth.users
  where raw_app_meta_data ->> 'lumina_role' = 'owner'
    and email_confirmed_at is not null
  order by created_at
  limit 1;

  if new.user_id = v_owner_id then
    new.verification_status := 'ignored';
    new.rejection_reason := 'Owner activity does not generate platform usage rewards.';
    return new;
  end if;

  select * into v_rule
  from public.lumina_owner_reward_rules
  where activity_name = new.event_name and enabled = true;

  if not found or v_rule.points_per_event <= 0 or v_rule.daily_limit = 0 then
    new.verification_status := 'ignored';
    new.rejection_reason := 'Activity is not currently reward eligible.';
    return new;
  end if;

  select count(*), max(occurred_at)
    into v_daily_count, v_last_event
  from public.lumina_activity_events
  where user_id = new.user_id
    and event_name = new.event_name
    and verification_status = 'verified'
    and occurred_at >= date_trunc('day', pg_catalog.now());

  if v_daily_count >= v_rule.daily_limit then
    new.verification_status := 'rejected';
    new.rejection_reason := 'Daily activity reward limit reached.';
    return new;
  end if;

  if v_last_event is not null
     and v_rule.cooldown_seconds > 0
     and v_last_event > pg_catalog.now() - pg_catalog.make_interval(secs => v_rule.cooldown_seconds) then
    new.verification_status := 'rejected';
    new.rejection_reason := 'Activity cooldown has not elapsed.';
    return new;
  end if;

  new.verification_status := 'verified';
  new.points_awarded := v_rule.points_per_event;
  new.verified_at := pg_catalog.now();

  if v_owner_id is not null and new.points_awarded > 0 then
    insert into public.lumina_owner_reward_wallet(owner_user_id)
      values (v_owner_id) on conflict (owner_user_id) do nothing;

    update public.lumina_owner_reward_wallet
      set lifetime_activity_points = lifetime_activity_points + new.points_awarded,
          updated_at = pg_catalog.now()
      where owner_user_id = v_owner_id;

    insert into public.lumina_owner_reward_ledger(
      owner_user_id, entry_type, points_delta, usd_delta, description, idempotency_key
    ) values (
      v_owner_id, 'activity_credit', new.points_awarded, 0,
      'Verified platform activity: ' || new.event_name,
      'activity:' || new.user_id::text || ':' || new.event_key::text
    ) on conflict (idempotency_key) do nothing;
  end if;

  return new;
end;
$$;

drop trigger if exists lumina_activity_event_reward_trigger on public.lumina_activity_events;
create trigger lumina_activity_event_reward_trigger
before insert on public.lumina_activity_events
for each row execute function private.process_lumina_activity_event();

revoke all on function private.process_lumina_activity_event() from public, anon, authenticated;

create or replace function public.lumina_owner_allocate_settled_ad_revenue(p_report_id bigint)
returns numeric
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_report public.lumina_admob_revenue_reports%rowtype;
  v_percent numeric(5,2);
  v_amount numeric(18,2);
  v_owner_id uuid;
begin
  if not coalesce((auth.jwt() -> 'app_metadata' ->> 'lumina_role') = 'owner', false) then
    raise exception 'Owner access required' using errcode = '42501';
  end if;

  select * into v_report
  from public.lumina_admob_revenue_reports
  where id = p_report_id
  for update;

  if not found or v_report.settlement_status <> 'settled' or v_report.settled_revenue_usd <= 0 then
    raise exception 'Only settled AdMob revenue can fund rewards';
  end if;

  select ad_revenue_allocation_percent into v_percent
  from public.lumina_owner_reward_settings where singleton = true;

  v_amount := round(v_report.settled_revenue_usd * v_percent / 100, 2);
  if v_amount <= 0 then
    raise exception 'Reward allocation is zero';
  end if;

  select id into v_owner_id from auth.users
  where raw_app_meta_data ->> 'lumina_role' = 'owner' and email_confirmed_at is not null
  order by created_at limit 1;

  if v_owner_id is null then raise exception 'Owner account not configured'; end if;

  insert into public.lumina_owner_reward_fund_ledger(
    source_report_id, entry_type, gross_settled_usd, allocation_percent,
    amount_usd, status, idempotency_key, description
  ) values (
    v_report.id, 'ad_revenue_allocation', v_report.settled_revenue_usd,
    v_percent, v_amount, 'available', 'admob-report:' || v_report.id::text,
    'Reward fund allocation from settled AdMob revenue'
  ) on conflict (idempotency_key) do nothing;

  if found then
    insert into public.lumina_owner_reward_wallet(owner_user_id)
      values (v_owner_id) on conflict (owner_user_id) do nothing;
    update public.lumina_owner_reward_wallet
      set available_fund_usd = available_fund_usd + v_amount,
          updated_at = pg_catalog.now()
      where owner_user_id = v_owner_id;
  end if;

  insert into public.lumina_owner_audit_logs(actor_user_id, action, entity_type, entity_id, details)
  values (auth.uid(), 'allocate_ad_revenue', 'admob_report', p_report_id::text,
    pg_catalog.jsonb_build_object('settled_usd',v_report.settled_revenue_usd,'allocation_percent',v_percent,'allocated_usd',v_amount));

  return v_amount;
end;
$$;

revoke all on function public.lumina_owner_allocate_settled_ad_revenue(bigint) from public, anon;
grant execute on function public.lumina_owner_allocate_settled_ad_revenue(bigint) to authenticated;

create or replace function public.lumina_owner_request_withdrawal(p_amount_usd numeric, p_destination_label text, p_destination_token text default null)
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
  select available_fund_usd into v_available from public.lumina_owner_reward_wallet
    where owner_user_id = v_owner_id for update;
  if v_available is null or v_available < p_amount_usd then
    raise exception 'Insufficient settled reward funds';
  end if;

  update public.lumina_owner_reward_wallet
    set available_fund_usd = available_fund_usd - p_amount_usd,
        updated_at = pg_catalog.now()
    where owner_user_id = v_owner_id;

  insert into public.lumina_owner_withdrawals(owner_user_id, amount_usd, payout_destination_label, payout_destination_token)
    values (v_owner_id, p_amount_usd, pg_catalog.btrim(p_destination_label), p_destination_token)
    returning id into v_withdrawal_id;

  insert into public.lumina_owner_reward_fund_ledger(
    entry_type, amount_usd, status, idempotency_key, description
  ) values (
    'withdrawal_reservation', -p_amount_usd, 'reserved',
    'withdrawal:' || v_withdrawal_id::text,
    'Reward funds reserved for owner withdrawal request'
  );

  insert into public.lumina_owner_audit_logs(actor_user_id, action, entity_type, entity_id, details)
    values (v_owner_id, 'withdrawal_requested', 'owner_withdrawal', v_withdrawal_id::text,
      pg_catalog.jsonb_build_object('amount_usd',p_amount_usd));

  return v_withdrawal_id;
end;
$$;

revoke all on function public.lumina_owner_request_withdrawal(numeric,text,text) from public, anon;
grant execute on function public.lumina_owner_request_withdrawal(numeric,text,text) to authenticated;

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
    'daily_active_users', (select count(distinct user_id) from public.lumina_usage_events where occurred_at >= pg_catalog.now() - interval '1 day'),
    'weekly_active_users', (select count(distinct user_id) from public.lumina_usage_events where occurred_at >= pg_catalog.now() - interval '7 days'),
    'monthly_active_users', (select count(distinct user_id) from public.lumina_usage_events where occurred_at >= pg_catalog.now() - interval '30 days'),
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

revoke all on function public.lumina_record_activity_event(uuid,text,text,jsonb) from public, anon;
grant execute on function public.lumina_record_activity_event(uuid,text,text,jsonb) to authenticated;
