drop policy if exists "users read own activity events" on public.lumina_activity_events;
create policy "users read own activity events"
on public.lumina_activity_events for select to authenticated
using (user_id = (select auth.uid()));