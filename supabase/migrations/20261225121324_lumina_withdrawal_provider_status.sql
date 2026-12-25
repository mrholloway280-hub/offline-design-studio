alter table public.lumina_owner_withdrawals add column if not exists provider_status text;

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
