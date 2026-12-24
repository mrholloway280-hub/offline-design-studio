revoke insert, update, delete on public.lumina_admob_revenue_reports from authenticated;
revoke insert, update, delete on public.lumina_owner_withdrawals from authenticated;
grant select on public.lumina_owner_withdrawals to authenticated;
grant execute on function public.lumina_owner_request_withdrawal(numeric,text,text) to authenticated;