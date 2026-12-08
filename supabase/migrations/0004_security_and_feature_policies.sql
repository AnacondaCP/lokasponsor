-- Tighten tenant policies and add the missing policies needed by complete feature flows.
create index if not exists pitches_org_updated on public.pitches(organization_id,updated_at desc) where deleted_at is null;
create index if not exists brands_org_name on public.brands(organization_id,name) where deleted_at is null;
create index if not exists subjects_org_created on public.subjects(organization_id,created_at desc);
create index if not exists pitch_events_org_time on public.pitch_events(organization_id,occurred_at desc);
create index if not exists audit_logs_org_time on public.audit_logs(organization_id,created_at desc);
create index if not exists jobs_ready on public.jobs(queue,run_at) where status='queued';
create index if not exists control_events_target on public.control_events(target_type,target_id,id);

alter table public.proposal_versions enable row level security;
alter table public.proposal_versions force row level security;
alter table public.admin_users force row level security;
alter table public.admin_action_requests force row level security;
alter table public.control_events force row level security;
alter table public.user_sessions force row level security;
alter table public.user_notes force row level security;
alter table public.user_tags force row level security;
alter table public.limit_overrides force row level security;
alter table public.admin_alerts force row level security;

create policy invitations_read_admin on public.invitations for select to authenticated
using(public.has_role(organization_id,array['owner','admin']) and revoked_at is null);
create policy invitations_create_admin on public.invitations for insert to authenticated
with check(public.has_role(organization_id,array['owner','admin']) and invited_by=auth.uid());
create policy invitations_revoke_admin on public.invitations for update to authenticated
using(public.has_role(organization_id,array['owner','admin'])) with check(public.has_role(organization_id,array['owner','admin']));

drop policy if exists pitches_write on public.pitches;
create policy pitch_insert_member on public.pitches for insert to authenticated
with check(public.has_role(organization_id,array['owner','admin','member']) and (owner_id is null or owner_id=auth.uid()));
create policy pitch_update_member on public.pitches for update to authenticated
using(public.has_role(organization_id,array['owner','admin']) or (public.has_role(organization_id,array['member']) and owner_id=auth.uid()))
with check(public.has_role(organization_id,array['owner','admin']) or (public.has_role(organization_id,array['member']) and owner_id=auth.uid()));
create policy pitch_delete_admin on public.pitches for delete to authenticated
using(public.has_role(organization_id,array['owner','admin']));

create policy pitch_event_insert_member on public.pitch_events for insert to authenticated
with check(public.has_role(organization_id,array['owner','admin','member']));
drop policy if exists brands_write on public.brands;
create policy brands_insert_member on public.brands for insert to authenticated with check(organization_id is not null and public.has_role(organization_id,array['owner','admin','member']));
create policy brands_update_member on public.brands for update to authenticated using(organization_id is not null and public.has_role(organization_id,array['owner','admin','member'])) with check(organization_id is not null and public.has_role(organization_id,array['owner','admin','member']));
create policy brand_delete_admin on public.brands for delete to authenticated
using(organization_id is not null and public.has_role(organization_id,array['owner','admin']));
drop policy if exists subjects_member on public.subjects;
create policy subjects_read_member on public.subjects for select to authenticated using(public.is_member(organization_id));
create policy subjects_insert_member on public.subjects for insert to authenticated with check(public.has_role(organization_id,array['owner','admin','member']));
create policy subjects_update_member on public.subjects for update to authenticated using(public.has_role(organization_id,array['owner','admin','member'])) with check(public.has_role(organization_id,array['owner','admin','member']));
create policy subject_delete_admin on public.subjects for delete to authenticated
using(public.has_role(organization_id,array['owner','admin']));

create policy audit_insert_member on public.audit_logs for insert to authenticated
with check(actor_id=auth.uid() and (organization_id is null or public.is_member(organization_id)));
create policy user_session_self_read on public.user_sessions for select to authenticated using(user_id=auth.uid());
create policy user_session_self_update on public.user_sessions for update to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());

create or replace function public.touch_updated_at() returns trigger language plpgsql set search_path='' as $$ begin new.updated_at=now(); return new; end $$;
drop trigger if exists proposals_touch_updated_at on public.proposals;
create trigger proposals_touch_updated_at before update on public.proposals for each row execute procedure public.touch_updated_at();
drop trigger if exists organizations_touch_updated_at on public.organizations;
create trigger organizations_touch_updated_at before update on public.organizations for each row execute procedure public.touch_updated_at();
drop trigger if exists subscriptions_touch_updated_at on public.subscriptions;
create trigger subscriptions_touch_updated_at before update on public.subscriptions for each row execute procedure public.touch_updated_at();

-- Admin-only tables remain inaccessible to authenticated browser sessions; server admin client uses service role.
revoke all on public.admin_users,public.admin_action_requests,public.control_events,public.user_sessions,public.user_notes,public.user_tags,public.limit_overrides,public.admin_alerts from anon;
