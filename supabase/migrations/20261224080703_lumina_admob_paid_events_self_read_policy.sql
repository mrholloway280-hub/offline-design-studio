drop policy if exists "users read own admob paid events" on public.lumina_admob_paid_events;
create policy "users read own admob paid events" on public.lumina_admob_paid_events
for select to authenticated using (user_id = (select auth.uid()));