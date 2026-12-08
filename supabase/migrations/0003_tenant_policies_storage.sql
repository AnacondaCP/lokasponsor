-- Complete baseline tenant policies for supporting records.
create policy invitations_admin_read on public.invitations for select to authenticated using(public.has_role(organization_id,array['owner','admin']));
create policy templates_public_read on public.templates for select to authenticated using(is_active=true);
create policy proposal_versions_read on public.proposal_versions for select to authenticated using(exists(select 1 from public.proposals p where p.id=proposal_id and public.is_member(p.organization_id)));
create policy proposal_versions_insert on public.proposal_versions for insert to authenticated with check(exists(select 1 from public.proposals p where p.id=proposal_id and public.has_role(p.organization_id,array['owner','admin','member'])) and created_by=auth.uid());
create policy packages_read on public.sponsorship_packages for select to authenticated using(public.is_member(organization_id));
create policy packages_write on public.sponsorship_packages for all to authenticated using(public.has_role(organization_id,array['owner','admin','member'])) with check(public.has_role(organization_id,array['owner','admin','member']));
create policy organizations_update on public.organizations for update to authenticated using(public.has_role(id,array['owner','admin'])) with check(public.has_role(id,array['owner','admin']));
create policy memberships_admin_manage on public.memberships for all to authenticated using(public.has_role(organization_id,array['owner','admin'])) with check(public.has_role(organization_id,array['owner','admin']));
-- Announcements and platform flags are served through filtered server endpoints; no direct table reads.
revoke all on public.announcements from anon,authenticated;
revoke all on public.admin_users,public.admin_action_requests,public.control_events,public.user_sessions,public.user_notes,public.user_tags,public.limit_overrides,public.admin_alerts from anon,authenticated;
-- Private storage buckets. Object policies check the organization UUID in path segment 2.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values
('documents','documents',false,20971520,array['application/pdf','application/vnd.openxmlformats-officedocument.wordprocessingml.document']),
('branding','branding',false,5242880,array['image/png','image/jpeg','image/webp','image/svg+xml']),
('exports','exports',false,52428800,array['application/pdf','text/csv','application/zip']),
('media','media',false,10485760,array['image/png','image/jpeg','image/webp'])
on conflict(id) do nothing;
create policy org_storage_read on storage.objects for select to authenticated using(bucket_id in ('documents','branding','exports','media') and public.is_member(((storage.foldername(name))[2])::uuid));
create policy org_storage_insert on storage.objects for insert to authenticated with check(bucket_id in ('documents','branding','exports','media') and public.has_role(((storage.foldername(name))[2])::uuid,array['owner','admin','member']));
create policy org_storage_delete on storage.objects for delete to authenticated using(bucket_id in ('documents','branding','exports','media') and public.has_role(((storage.foldername(name))[2])::uuid,array['owner','admin']));
