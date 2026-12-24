-- Consolidate owner and self-read policies to avoid duplicate permissive SELECT checks.
drop policy if exists "owner reads activity events" on public.lumina_activity_events;
drop policy if exists "users read own activity events" on public.lumina_activity_events;
create policy "owners and users read permitted activity events"
on public.lumina_activity_events for select to authenticated
using (public.lumina_is_owner() or user_id = (select auth.uid()));

drop policy if exists "owner reads admob paid events" on public.lumina_admob_paid_events;
drop policy if exists "users read own admob paid events" on public.lumina_admob_paid_events;
create policy "owners and users read permitted admob paid events"
on public.lumina_admob_paid_events for select to authenticated
using (public.lumina_is_owner() or user_id = (select auth.uid()));

-- The owner ALL policy already includes SELECT; this separate SELECT policy was redundant.
drop policy if exists "owner reads admob reports" on public.lumina_admob_revenue_reports;

drop policy if exists "lumina_owner_read_all_profiles" on public.lumina_profiles;
drop policy if exists "users_read_own_lumina_profile" on public.lumina_profiles;
create policy "owners and users read permitted lumina profiles"
on public.lumina_profiles for select to authenticated
using (public.lumina_is_owner() or user_id = (select auth.uid()));

drop policy if exists "lumina_owner_read_all_events" on public.lumina_usage_events;
drop policy if exists "users_read_own_lumina_events" on public.lumina_usage_events;
create policy "owners and users read permitted lumina usage events"
on public.lumina_usage_events for select to authenticated
using (public.lumina_is_owner() or user_id = (select auth.uid()));
