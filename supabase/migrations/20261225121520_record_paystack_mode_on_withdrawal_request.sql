
drop function if exists public.lumina_owner_request_withdrawal_ngn(numeric,numeric,text,text,text,text);
create or replace function public.lumina_owner_request_withdrawal_ngn(
  p_amount_usd numeric,
  p_exchange_rate_ngn_per_usd numeric,
  p_recipient_code text,
  p_bank_name text,
  p_account_name text,
  p_masked_account_number text,
  p_provider_mode text
) returns bigint
language plpgsql security definer set search_path to ''
as $function$
declare
  v_owner_id uuid; v_withdrawal_id bigint; v_available numeric(18,2);
  v_amount_kobo bigint; v_label text;
begin
  if not coalesce((auth.jwt() -> 'app_metadata' ->> 'lumina_role')='owner',false) then
    raise exception 'Owner access required' using errcode='42501';
  end if;
  if p_amount_usd is null or p_amount_usd<=0 or p_amount_usd>1000000 then raise exception 'Invalid withdrawal amount'; end if;
  if p_exchange_rate_ngn_per_usd is null or p_exchange_rate_ngn_per_usd<1 or p_exchange_rate_ngn_per_usd>10000 then
    raise exception 'Enter a valid NGN per USD exchange rate';
  end if;
  if p_provider_mode not in ('test','live') then raise exception 'Invalid Paystack mode'; end if;
  if p_recipient_code is null or p_recipient_code !~ '^RCP_[A-Za-z0-9]+$' then raise exception 'A verified Paystack bank recipient is required'; end if;
  if p_bank_name is null or length(pg_catalog.btrim(p_bank_name))<2
     or p_account_name is null or length(pg_catalog.btrim(p_account_name))<2
     or p_masked_account_number is null or p_masked_account_number !~ '^\*{4,}[0-9]{4}$' then
    raise exception 'Verified bank account details are incomplete';
  end if;
  v_owner_id:=auth.uid();
  v_amount_kobo:=round(p_amount_usd*p_exchange_rate_ngn_per_usd*100)::bigint;
  if v_amount_kobo<=0 then raise exception 'NGN payout amount is invalid'; end if;
  v_label:=pg_catalog.left(pg_catalog.btrim(p_bank_name)||' • '||p_masked_account_number,120);
  select available_withdrawal_usd into v_available from public.lumina_owner_reward_wallet
    where owner_user_id=v_owner_id for update;
  if v_available is null or v_available<p_amount_usd then raise exception 'Insufficient converted, funded USD balance'; end if;
  update public.lumina_owner_reward_wallet set available_withdrawal_usd=available_withdrawal_usd-p_amount_usd,
    updated_at=pg_catalog.now() where owner_user_id=v_owner_id;
  insert into public.lumina_owner_withdrawals(owner_user_id,amount_usd,currency,payout_destination_label,
    payout_destination_token,amount_ngn_kobo,exchange_rate_ngn_per_usd,bank_name,account_name,
    masked_account_number,status,provider_mode)
  values(v_owner_id,p_amount_usd,'USD',v_label,p_recipient_code,v_amount_kobo,p_exchange_rate_ngn_per_usd,
    pg_catalog.btrim(p_bank_name),pg_catalog.btrim(p_account_name),p_masked_account_number,'pending',p_provider_mode)
  returning id into v_withdrawal_id;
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
      'masked_account_number',p_masked_account_number,'provider_mode',p_provider_mode));
  return v_withdrawal_id;
end;
$function$;
revoke all on function public.lumina_owner_request_withdrawal_ngn(numeric,numeric,text,text,text,text,text) from anon,public;
grant execute on function public.lumina_owner_request_withdrawal_ngn(numeric,numeric,text,text,text,text,text) to authenticated;
