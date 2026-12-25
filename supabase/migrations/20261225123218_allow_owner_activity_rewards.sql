create or replace function private.process_lumina_activity_event()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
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

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('event-key:' || new.user_id::text || ':' || new.event_key::text, 0)
  );
  if exists (
    select 1 from public.lumina_activity_events
    where user_id = new.user_id and event_key = new.event_key
  ) then
    new.verification_status := 'ignored';
    new.rejection_reason := 'Duplicate activity event key.';
    return new;
  end if;

  select id into v_owner_id
  from auth.users
  where raw_app_meta_data ->> 'lumina_role' = 'owner'
    and email_confirmed_at is not null
  order by created_at
  limit 1;

  -- Owner activity is eligible under the same configured rules and anti-abuse
  -- limits as every other account. Activity points are not cash; conversion
  -- remains limited to the genuinely funded reward balance.

  select * into v_rule
  from public.lumina_owner_reward_rules
  where activity_name = new.event_name and enabled = true;

  if not found or v_rule.points_per_event <= 0 or v_rule.daily_limit = 0 then
    new.verification_status := 'ignored';
    new.rejection_reason := 'Activity is not currently reward eligible.';
    return new;
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(new.user_id::text || ':' || new.event_name, 0)
  );

  select count(*), max(occurred_at)
    into v_daily_count, v_last_event
  from public.lumina_activity_events
  where user_id = new.user_id
    and event_name = new.event_name
    and verification_status = 'verified'
    and occurred_at >= pg_catalog.date_trunc('day', pg_catalog.now());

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
$function$;
