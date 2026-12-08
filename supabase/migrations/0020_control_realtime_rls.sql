grant select on public.control_events to authenticated;
drop policy if exists control_events_target_read on public.control_events;
create policy control_events_target_read on public.control_events for select to authenticated using((target_type='user' and target_id=auth.uid()) or (target_type='org' and public.is_member(target_id)) or target_type='global');
do $$ begin if not exists(select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='control_events') then alter publication supabase_realtime add table public.control_events;end if;end $$;
grant all on public.control_events to service_role;
