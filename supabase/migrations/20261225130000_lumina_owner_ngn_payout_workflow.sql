alter table public.lumina_owner_withdrawals
  add column if not exists amount_ngn_kobo bigint,
  add column if not exists exchange_rate_ngn_per_usd numeric(18,4),
  add column if not exists bank_name text,
  add column if not exists account_name text,
  add column if not exists masked_account_number text,
  add column if not exists transfer_code text,
  add column if not exists provider_mode text;

alter table public.lumina_owner_reward_fund_ledger
  drop constraint if exists lumina_owner_reward_fund_ledger_status_check;
alter table public.lumina_owner_reward_fund_ledger
  add constraint lumina_owner_reward_fund_ledger_status_check
  check (status = any (array['pending','available','reserved','reversed','paid']));

create or replace function public.lumina_owner_request_withdrawal_ngn(
  p_amount_usd numeric,
  p_exchange_rate_ngn_per_usd numeric,
  p_recipient_code text,
  p_bank_name text,
  p_account_name text,
  p_masked_account_number text
) returns bigint
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_owner_id uuid;
  v_withdrawal_id bigint;
  v_available numeric(18,2);
  v_amount_kobo bigint;
  v_label text;
begin
  if not coalesce((auth.jwt() -> 'app_metadata' ->> 'lumina_role') = 'owner', false) then
    raise exception 'Owner access required' using errcode = '42501';
  end if;
  if p_amount_usd is null or p_amount_usd <= 0 or p_amount_usd > 1000000 then
    raise exception 'Invalid withdrawal amount';
  end if;
  if p_exchange_rate_ngn_per_usd is null or p_exchange_rate_ngn_per_usd < 1 or p_exchange_rate_ngn_per_usd > 10000 then
    raise exception 'Enter a valid NGN per USD exchange rate';
  end if;
  if p_recipient_code is null or p_recipient_code !~ '^RCP_[A-Za-z0-9]+$' then
    raise exception 'A verified Paystack bank recipient is required';
  end if;
  if p_bank_name is null or length(pg_catalog.btrim(p_bank_name)) < 2
     or p_account_name is null or length(pg_catalog.btrim(p_account_name)) < 2
     or p_masked_account_number is null or p_masked_account_number !~ '^\*{4,}[0-9]{4}$' then
    raise exception 'Verified bank account details are incomplete';
  end if;
  v_owner_id := auth.uid();
  v_amount_kobo := round(p_amount_usd * p_exchange_rate_ngn_per_usd * 100)::bigint;
  if v_amount_kobo <= 0 then raise exception 'NGN payout amount is invalid'; end if;
  v_label := pg_catalog.left(pg_catalog.btrim(p_bank_name) || ' • ' || p_masked_account_number, 120);
  select available_withdrawal_usd into v_available
  from public.lumina_owner_reward_wallet where owner_user_id = v_owner_id for update;
  if v_available is null or v_available < p_amount_usd then
    raise exception 'Insufficient converted, funded USD balance';
  end if;
  update public.lumina_owner_reward_wallet
  set available_withdrawal_usd = available_withdrawal_usd - p_amount_usd, updated_at = pg_catalog.now()
  where owner_user_id = v_owner_id;
  insert into public.lumina_owner_withdrawals(
    owner_user_id, amount_usd, currency, payout_destination_label, payout_destination_token,
    amount_ngn_kobo, exchange_rate_ngn_per_usd, bank_name, account_name,
    masked_account_number, status, provider_mode
  ) values (
    v_owner_id, p_amount_usd, 'USD', v_label, p_recipient_code, v_amount_kobo,
    p_exchange_rate_ngn_per_usd, pg_catalog.btrim(p_bank_name), pg_catalog.btrim(p_account_name),
    p_masked_account_number, 'pending', 'test'
  ) returning id into v_withdrawal_id;
  insert into public.lumina_owner_reward_fund_ledger(entry_type,amount_usd,status,idempotency_key,description)
  values('withdrawal_reservation',-p_amount_usd,'reserved','withdrawal:'||v_withdrawal_id::text,
    'Funded USD reserved for an owner-approved NGN payout request');
  insert into public.lumina_owner_reward_ledger(owner_user_id,entry_type,points_delta,usd_delta,description,idempotency_key)
  values(v_owner_id,'withdrawal_debit',0,-p_amount_usd,'Withdrawable USD reserved for NGN payout request',
    'withdrawal-debit:'||v_withdrawal_id::text);
  insert into public.lumina_owner_audit_logs(actor_user_id,action,entity_type,entity_id,details)
  values(v_owner_id,'withdrawal_requested','owner_withdrawal',v_withdrawal_id::text,
    pg_catalog.jsonb_build_object('amount_usd',p_amount_usd,'amount_ngn_kobo',v_amount_kobo,
      'exchange_rate_ngn_per_usd',p_exchange_rate_ngn_per_usd,'bank_name',p_bank_name,
      'masked_account_number',p_masked_account_number));
  return v_withdrawal_id;
end;
$function$;

create or replace function public.lumina_owner_prepare_withdrawal_transfer(p_withdrawal_id bigint)
returns jsonb language plpgsql security definer set search_path to ''
as $function$
declare v_row public.lumina_owner_withdrawals%rowtype; v_reference text;
begin
  if not coalesce((auth.jwt() -> 'app_metadata' ->> 'lumina_role') = 'owner', false) then
    raise exception 'Owner access required' using errcode = '42501';
  end if;
  select * into v_row from public.lumina_owner_withdrawals
  where id=p_withdrawal_id and owner_user_id=auth.uid() for update;
  if not found then raise exception 'Withdrawal request not found'; end if;
  if v_row.status not in ('pending','processing') then raise exception 'Only pending or processing requests can be approved or retried'; end if;
  if v_row.amount_ngn_kobo is null or v_row.amount_ngn_kobo <= 0 or v_row.payout_destination_token is null then
    raise exception 'Verified NGN destination or amount is missing';
  end if;
  v_reference := coalesce(v_row.provider_reference,'lumina-withdrawal-'||v_row.id::text);
  update public.lumina_owner_withdrawals set status='processing',provider_reference=v_reference,processed_at=null
  where id=p_withdrawal_id;
  insert into public.lumina_owner_audit_logs(actor_user_id,action,entity_type,entity_id,details)
  values(auth.uid(),'withdrawal_transfer_approved','owner_withdrawal',p_withdrawal_id::text,
    pg_catalog.jsonb_build_object('reference',v_reference,'amount_ngn_kobo',v_row.amount_ngn_kobo));
  return pg_catalog.jsonb_build_object('withdrawal_id',v_row.id,'reference',v_reference,
    'amount_ngn_kobo',v_row.amount_ngn_kobo,'recipient_code',v_row.payout_destination_token,'currency','NGN');
end;
$function$;

create or replace function public.lumina_owner_record_withdrawal_transfer(
  p_withdrawal_id bigint,p_provider_status text,p_transfer_code text default null,p_provider_message text default null
) returns text language plpgsql security definer set search_path to ''
as $function$
declare v_row public.lumina_owner_withdrawals%rowtype; v_status text;
begin
  if not coalesce((auth.jwt() -> 'app_metadata' ->> 'lumina_role') = 'owner', false) then
    raise exception 'Owner access required' using errcode = '42501';
  end if;
  if p_provider_status not in ('success','pending','otp','processing','failed','reversed') then
    raise exception 'Unsupported Paystack transfer status';
  end if;
  select * into v_row from public.lumina_owner_withdrawals
  where id=p_withdrawal_id and owner_user_id=auth.uid() for update;
  if not found then raise exception 'Withdrawal request not found'; end if;
  if v_row.status='completed' then return 'completed'; end if;
  if v_row.status='rejected' then return 'rejected'; end if;
  if p_provider_status='success' then
    v_status:='completed';
    update public.lumina_owner_withdrawals set status='completed',provider_status=p_provider_status,
      transfer_code=coalesce(p_transfer_code,transfer_code),processed_at=pg_catalog.now() where id=p_withdrawal_id;
    update public.lumina_owner_reward_wallet set withdrawn_usd=withdrawn_usd+v_row.amount_usd,
      updated_at=pg_catalog.now() where owner_user_id=auth.uid();
    update public.lumina_owner_reward_fund_ledger set status='paid',description='Paystack confirmed the NGN owner payout'
      where idempotency_key='withdrawal:'||p_withdrawal_id::text and status='reserved';
    insert into public.lumina_owner_audit_logs(actor_user_id,action,entity_type,entity_id,details)
    values(auth.uid(),'withdrawal_completed','owner_withdrawal',p_withdrawal_id::text,
      pg_catalog.jsonb_build_object('transfer_code',p_transfer_code,'provider_message',p_provider_message));
  elsif p_provider_status in ('failed','reversed') then
    v_status:='rejected';
    update public.lumina_owner_withdrawals set status='rejected',provider_status=p_provider_status,
      transfer_code=coalesce(p_transfer_code,transfer_code),processed_at=pg_catalog.now(),
      rejection_reason=pg_catalog.left(coalesce(p_provider_message,'Paystack transfer failed'),240)
      where id=p_withdrawal_id;
    update public.lumina_owner_reward_wallet set available_withdrawal_usd=available_withdrawal_usd+v_row.amount_usd,
      updated_at=pg_catalog.now() where owner_user_id=auth.uid();
    update public.lumina_owner_reward_fund_ledger set status='reversed',
      description='Reserved payout funds released after Paystack failure'
      where idempotency_key='withdrawal:'||p_withdrawal_id::text and status='reserved';
    insert into public.lumina_owner_reward_fund_ledger(entry_type,amount_usd,status,idempotency_key,description)
    values('withdrawal_release',v_row.amount_usd,'available','withdrawal-release:'||p_withdrawal_id::text,
      'Withdrawable funds restored after Paystack transfer failure') on conflict(idempotency_key) do nothing;
    insert into public.lumina_owner_reward_ledger(owner_user_id,entry_type,points_delta,usd_delta,description,idempotency_key)
    values(auth.uid(),'adjustment',0,v_row.amount_usd,'Withdrawable USD restored after Paystack transfer failure',
      'withdrawal-release:'||p_withdrawal_id::text) on conflict(idempotency_key) do nothing;
    insert into public.lumina_owner_audit_logs(actor_user_id,action,entity_type,entity_id,details)
    values(auth.uid(),'withdrawal_failed_and_refunded','owner_withdrawal',p_withdrawal_id::text,
      pg_catalog.jsonb_build_object('provider_status',p_provider_status,'provider_message',p_provider_message));
  else
    v_status:='processing';
    update public.lumina_owner_withdrawals set status='processing',provider_status=p_provider_status,
      transfer_code=coalesce(p_transfer_code,transfer_code) where id=p_withdrawal_id;
  end if;
  return v_status;
end;
$function$;

revoke all on function public.lumina_owner_request_withdrawal_ngn(numeric,numeric,text,text,text,text) from public;
revoke all on function public.lumina_owner_prepare_withdrawal_transfer(bigint) from public;
revoke all on function public.lumina_owner_record_withdrawal_transfer(bigint,text,text,text) from public;
grant execute on function public.lumina_owner_request_withdrawal_ngn(numeric,numeric,text,text,text,text) to authenticated;
grant execute on function public.lumina_owner_prepare_withdrawal_transfer(bigint) to authenticated;
grant execute on function public.lumina_owner_record_withdrawal_transfer(bigint,text,text,text) to authenticated;
