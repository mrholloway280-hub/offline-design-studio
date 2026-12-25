revoke all on function public.lumina_owner_request_withdrawal_ngn(numeric,numeric,text,text,text,text) from anon, public;
revoke all on function public.lumina_owner_prepare_withdrawal_transfer(bigint) from anon, public;
revoke all on function public.lumina_owner_record_withdrawal_transfer(bigint,text,text,text) from anon, public;
grant execute on function public.lumina_owner_request_withdrawal_ngn(numeric,numeric,text,text,text,text) to authenticated;
grant execute on function public.lumina_owner_prepare_withdrawal_transfer(bigint) to authenticated;
grant execute on function public.lumina_owner_record_withdrawal_transfer(bigint,text,text,text) to authenticated;
