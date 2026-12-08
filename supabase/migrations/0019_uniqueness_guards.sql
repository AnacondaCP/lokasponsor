create unique index if not exists feature_flags_global_unique on public.feature_flags(key) where scope='global';
create unique index if not exists feature_flags_org_unique on public.feature_flags(key,organization_id) where scope='org';
do $$ begin if not exists(select 1 from pg_constraint where conname='feature_flags_scope_org_check') then alter table public.feature_flags add constraint feature_flags_scope_org_check check((scope='global' and organization_id is null) or (scope='org' and organization_id is not null));end if;end $$;
create unique index if not exists invitations_pending_unique on public.invitations(organization_id,email) where accepted_at is null and revoked_at is null;
create unique index if not exists data_requests_active_unique on public.data_requests(user_id,request_type) where status in ('pending','processing');
do $$ begin if not exists(select 1 from pg_constraint where conname='announcements_time_window_check') then alter table public.announcements add constraint announcements_time_window_check check(ends_at is null or ends_at>starts_at);end if;end $$;
revoke all on public.feature_flags,public.data_requests,public.announcement_reads from public,anon,authenticated;
grant all on public.feature_flags,public.data_requests,public.announcement_reads to service_role;
grant select on public.data_requests to authenticated;
