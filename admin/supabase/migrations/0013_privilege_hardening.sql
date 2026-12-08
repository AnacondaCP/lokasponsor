-- Public reference data is readable; all writes are explicit and tenant-scoped.
alter table public.plans enable row level security;
create policy plans_public_read on public.plans for select to anon,authenticated using(is_active=true);
alter table public.templates enable row level security;
drop policy if exists templates_public_read on public.templates;
create policy templates_public_read on public.templates for select to anon,authenticated using(is_active=true);
update public.plans set limits=case code
 when 'free' then '{"proposals":3,"members":1,"exports":3,"mediaKits":1,"dealRooms":1,"storageMb":100}'::jsonb
 when 'pro' then '{"proposals":50,"members":5,"exports":100,"mediaKits":3,"dealRooms":10,"storageMb":2048}'::jsonb
 when 'business' then '{"proposals":null,"members":20,"exports":null,"mediaKits":10,"dealRooms":null,"storageMb":10240}'::jsonb end;

-- Profile and organization column-level grants prevent privilege escalation by mass assignment.
revoke update on public.profiles from authenticated;
grant update(full_name,avatar_url,phone,locale,timezone,onboarding_state,theme_preference) on public.profiles to authenticated;
revoke update on public.organizations from authenticated;
grant update(name,slug,logo_url,brand_color,website,industry,address,npwp) on public.organizations to authenticated;

-- Proposal and pitch writes are performed only by validated database functions.
drop policy if exists proposals_member_write on public.proposals;
drop policy if exists proposals_member_update on public.proposals;
revoke insert,update,delete on public.proposals from authenticated;
drop policy if exists proposal_versions_insert on public.proposal_versions;
revoke insert,update,delete on public.proposal_versions from authenticated;
drop policy if exists subjects_insert_member on public.subjects;
drop policy if exists subjects_update_member on public.subjects;
revoke insert,update,delete on public.subjects from authenticated;
drop policy if exists pitch_insert_member on public.pitches;
drop policy if exists pitch_update_member on public.pitches;
drop policy if exists pitch_delete_admin on public.pitches;
revoke insert,update,delete on public.pitches from authenticated;
drop policy if exists pitch_events_insert on public.pitch_events;
drop policy if exists pitch_event_insert_member on public.pitch_events;
revoke insert,update,delete on public.pitch_events from authenticated;

create or replace function public.create_proposal_record(
 p_org uuid,p_subject jsonb,p_title text,p_tone text,p_seed integer,p_content jsonb,p_template uuid default null
) returns table(id uuid,subject_id uuid,title text,version integer,content jsonb)
language plpgsql security definer set search_path='' as $$
declare v_subject uuid;v_proposal public.proposals;v_limit bigint;v_plan text;v_template_min text;
begin
 if auth.uid() is null or not public.has_role(p_org,array['owner','admin','member']) then raise exception 'FORBIDDEN'; end if;
 select s.plan_code into v_plan from public.subscriptions s where s.organization_id=p_org and s.status in ('active','trialing','past_due');
 select nullif(pl.limits->>'proposals','')::bigint into v_limit from public.plans pl where pl.code=coalesce(v_plan,'free');
 if p_template is not null then select min_plan into v_template_min from public.templates where id=p_template and is_active=true; if not found then raise exception 'TEMPLATE_NOT_FOUND';end if; if (case coalesce(v_plan,'free') when 'free' then 0 when 'pro' then 1 when 'business' then 2 else 0 end)<(case coalesce(v_template_min,'free') when 'free' then 0 when 'pro' then 1 when 'business' then 2 else 99 end) then raise exception 'TEMPLATE_PLAN_REQUIRED';end if;end if;
 perform public.increment_usage(p_org,'proposals',v_limit);
 insert into public.subjects(organization_id,type,name,description,audience_size,location,niche)
 values(p_org,p_subject->>'type',p_subject->>'name',p_subject->>'description',coalesce((p_subject->>'audience_size')::bigint,0),p_subject->>'location',array(select jsonb_array_elements_text(coalesce(p_subject->'niche','[]'::jsonb)))) returning subjects.id into v_subject;
 insert into public.proposals(organization_id,subject_id,template_id,title,status,tone,seed,content,created_by)
 values(p_org,v_subject,p_template,p_title,'draft',p_tone,p_seed,p_content,auth.uid()) returning * into v_proposal;
 insert into public.proposal_versions(proposal_id,version,content,change_note,created_by) values(v_proposal.id,1,p_content,'Versi awal hasil generator',auth.uid());
 insert into public.audit_logs(organization_id,actor_id,actor_type,action,entity_type,entity_id,meta)
 values(p_org,auth.uid(),'user','proposal.created','proposal',v_proposal.id,jsonb_build_object('subject_id',v_subject));
 return query select v_proposal.id,v_subject,v_proposal.title,v_proposal.version,v_proposal.content;
end $$;
revoke all on function public.create_proposal_record(uuid,jsonb,text,text,integer,jsonb,uuid) from public;
grant execute on function public.create_proposal_record(uuid,jsonb,text,text,integer,jsonb,uuid) to authenticated;

create or replace function public.update_proposal_version(
 p_id uuid,p_expected_version integer,p_title text default null,p_content jsonb default null,p_status public.proposal_status default null,p_change_note text default null
) returns public.proposals language plpgsql security definer set search_path='' as $$
declare current_row public.proposals; changed public.proposals;
begin
 select * into current_row from public.proposals where id=p_id for update;
 if not found or not public.has_role(current_row.organization_id,array['owner','admin','member']) then raise exception 'NOT_FOUND'; end if;
 if current_row.version<>p_expected_version then raise exception 'CONFLICT_VERSION'; end if;
 update public.proposals set title=coalesce(p_title,title),content=coalesce(p_content,content),status=coalesce(p_status,status),version=version+1,updated_at=now() where id=p_id returning * into changed;
 insert into public.proposal_versions(proposal_id,version,content,change_note,created_by) values(p_id,changed.version,changed.content,coalesce(p_change_note,'Perubahan proposal'),auth.uid());
 insert into public.audit_logs(organization_id,actor_id,action,entity_type,entity_id,meta) values(changed.organization_id,auth.uid(),'proposal.updated','proposal',p_id,jsonb_build_object('version',changed.version));
 return changed;
end $$;
revoke all on function public.update_proposal_version(uuid,integer,text,jsonb,public.proposal_status,text) from public;
grant execute on function public.update_proposal_version(uuid,integer,text,jsonb,public.proposal_status,text) to authenticated;

create or replace function public.trash_proposal(p_id uuid)
returns uuid language plpgsql security definer set search_path='' as $$
declare current_row public.proposals;trash_id uuid;
begin
 select * into current_row from public.proposals where id=p_id and deleted_at is null for update;
 if not found or not public.has_role(current_row.organization_id,array['owner','admin','member']) then raise exception 'NOT_FOUND'; end if;
 insert into public.trash_items(organization_id,entity_type,entity_id,deleted_by,payload,purge_at) values(current_row.organization_id,'proposal',p_id,auth.uid(),to_jsonb(current_row),now()+interval '30 days')
 on conflict(organization_id,entity_type,entity_id) do update set deleted_by=auth.uid(),payload=excluded.payload,purge_at=excluded.purge_at,restored_at=null returning id into trash_id;
 update public.proposals set deleted_at=now() where id=p_id;
 insert into public.audit_logs(organization_id,actor_id,action,entity_type,entity_id) values(current_row.organization_id,auth.uid(),'proposal.trashed','proposal',p_id);
 return trash_id;
end $$;
revoke all on function public.trash_proposal(uuid) from public;
grant execute on function public.trash_proposal(uuid) to authenticated;

create or replace function public.restore_proposal(p_trash_id uuid)
returns uuid language plpgsql security definer set search_path='' as $$
declare item public.trash_items;
begin
 select * into item from public.trash_items where id=p_trash_id and restored_at is null and purge_at>now() for update;
 if not found or not public.has_role(item.organization_id,array['owner','admin','member']) then raise exception 'NOT_FOUND'; end if;
 if item.entity_type<>'proposal' then raise exception 'RESTORE_UNSUPPORTED'; end if;
 update public.proposals set deleted_at=null where id=item.entity_id and organization_id=item.organization_id;
 if not found then raise exception 'ENTITY_NOT_FOUND'; end if;
 update public.trash_items set restored_at=now() where id=p_trash_id;
 insert into public.audit_logs(organization_id,actor_id,action,entity_type,entity_id) values(item.organization_id,auth.uid(),'trash.restored','proposal',item.entity_id);
 return item.entity_id;
end $$;
revoke all on function public.restore_proposal(uuid) from public;
grant execute on function public.restore_proposal(uuid) to authenticated;

create or replace function public.create_pitch_record(p_org uuid,p_proposal uuid,p_brand uuid,p_subject text,p_body text,p_value bigint,p_probability numeric)
returns public.pitches language plpgsql security definer set search_path='' as $$
declare created public.pitches;
begin
 if auth.uid() is null or not public.has_role(p_org,array['owner','admin','member']) then raise exception 'FORBIDDEN'; end if;
 if not exists(select 1 from public.proposals where id=p_proposal and organization_id=p_org and deleted_at is null) then raise exception 'PROPOSAL_NOT_FOUND'; end if;
 if p_brand is not null and not exists(select 1 from public.brands where id=p_brand and deleted_at is null and (organization_id=p_org or (organization_id is null and is_global))) then raise exception 'BRAND_NOT_FOUND'; end if;
 if p_value<0 or p_probability<0 or p_probability>1 then raise exception 'INPUT_INVALID'; end if;
 insert into public.pitches(organization_id,proposal_id,brand_id,subject,body,deal_value,probability,owner_id,status)
 values(p_org,p_proposal,p_brand,p_subject,p_body,p_value,p_probability,auth.uid(),'draft') returning * into created;
 insert into public.pitch_events(pitch_id,organization_id,type,meta) values(created.id,p_org,'pitch.created',jsonb_build_object('status','draft'));
 insert into public.audit_logs(organization_id,actor_id,action,entity_type,entity_id) values(p_org,auth.uid(),'pitch.created','pitch',created.id);
 return created;
end $$;
revoke all on function public.create_pitch_record(uuid,uuid,uuid,text,text,bigint,numeric) from public;
grant execute on function public.create_pitch_record(uuid,uuid,uuid,text,text,bigint,numeric) to authenticated;

create or replace function public.move_pitch(p_pitch_id uuid,p_to_status public.pitch_status,p_to_order numeric,p_expected_version integer)
returns public.pitches language plpgsql security definer set search_path='' as $$
declare current_pitch public.pitches; changed public.pitches; action_name text;
begin
 select * into current_pitch from public.pitches where id=p_pitch_id for update;
 if not found or not public.is_member(current_pitch.organization_id) then raise exception 'NOT_FOUND'; end if;
 if not public.has_role(current_pitch.organization_id,array['owner','admin']) and current_pitch.owner_id<>auth.uid() then raise exception 'FORBIDDEN'; end if;
 if current_pitch.version<>p_expected_version then raise exception 'CONFLICT_VERSION'; end if;
 if not ((current_pitch.status='draft' and p_to_status='sent') or (current_pitch.status='sent' and p_to_status in ('opened','negotiation','rejected')) or (current_pitch.status='opened' and p_to_status in ('negotiation','deal','rejected')) or (current_pitch.status='negotiation' and p_to_status in ('deal','rejected')) or (current_pitch.status='rejected' and p_to_status='negotiation') or current_pitch.status=p_to_status) then raise exception 'INVALID_TRANSITION'; end if;
 update public.pitches set status=p_to_status,stage_order=p_to_order,sent_at=case when p_to_status='sent' then coalesce(sent_at,now()) else sent_at end,first_opened_at=case when p_to_status='opened' then coalesce(first_opened_at,now()) else first_opened_at end,version=version+1,updated_at=now() where id=p_pitch_id returning * into changed;
 insert into public.pitch_events(pitch_id,organization_id,type,meta) values(p_pitch_id,changed.organization_id,'status_change',jsonb_build_object('from',current_pitch.status,'to',p_to_status,'version',changed.version));
 action_name:=case when p_to_status='deal' then 'deal.won' when p_to_status='rejected' then 'deal.lost' else 'pitch.status_changed' end;
 insert into public.audit_logs(organization_id,actor_id,actor_type,action,entity_type,entity_id,meta) values(changed.organization_id,auth.uid(),'user',action_name,'pitch',p_pitch_id,jsonb_build_object('from',current_pitch.status,'to',p_to_status,'version',changed.version));
 return changed;
end $$;
revoke all on function public.move_pitch(uuid,public.pitch_status,numeric,integer) from public;
grant execute on function public.move_pitch(uuid,public.pitch_status,numeric,integer) to authenticated;

-- Tenant write policies with minimal column access.
drop policy if exists audit_insert_member on public.audit_logs;
revoke insert,update,delete on public.audit_logs from authenticated;
drop policy if exists user_session_self_insert on public.user_sessions;
revoke insert,update,delete on public.user_sessions from authenticated;
drop policy if exists brand_shortlist_all on public.brand_shortlists;
drop policy if exists shortlist_all on public.brand_shortlists;
create policy shortlist_read on public.brand_shortlists for select to authenticated using(public.is_member(organization_id));
create policy shortlist_insert on public.brand_shortlists for insert to authenticated with check(public.has_role(organization_id,array['owner','admin','member']) and exists(select 1 from public.subjects s where s.id=subject_id and s.organization_id=brand_shortlists.organization_id) and exists(select 1 from public.brands b where b.id=brand_id and (b.organization_id=brand_shortlists.organization_id or (b.organization_id is null and b.is_global))));
revoke update,delete on public.brand_shortlists from authenticated;

-- Deal room tokens and approvals cannot be altered by a browser session.
drop policy if exists deal_rooms_write on public.deal_rooms;
create policy deal_rooms_insert on public.deal_rooms for insert to authenticated with check(public.has_role(organization_id,array['owner','admin','member']) and created_by=auth.uid() and exists(select 1 from public.proposals p where p.id=proposal_id and p.organization_id=deal_rooms.organization_id and p.deleted_at is null));
revoke update,delete on public.deal_rooms from authenticated;
create or replace function public.revoke_deal_room(p_id uuid)
returns uuid language plpgsql security definer set search_path='' as $$
declare changed uuid;
begin
 update public.deal_rooms set revoked_at=now() where id=p_id and revoked_at is null and public.has_role(organization_id,array['owner','admin','member']) returning id into changed;
 if changed is null then raise exception 'NOT_FOUND';end if;
 insert into public.audit_logs(organization_id,actor_id,action,entity_type,entity_id) select organization_id,auth.uid(),'dealroom.revoked','deal_room',id from public.deal_rooms where id=changed;
 return changed;
end $$;
revoke all on function public.revoke_deal_room(uuid) from public;
grant execute on function public.revoke_deal_room(uuid) to authenticated;

-- Admin-managed/API-managed tables: browser sessions may list/create but cannot rewrite secrets or tenant ownership.
drop policy if exists api_keys_admin on public.api_keys;
create policy api_keys_read_admin on public.api_keys for select to authenticated using(public.has_role(organization_id,array['owner','admin']));
create policy api_keys_insert_admin on public.api_keys for insert to authenticated with check(public.has_role(organization_id,array['owner','admin']) and created_by=auth.uid());
revoke update,delete on public.api_keys from authenticated;
drop policy if exists outgoing_webhooks_admin on public.outgoing_webhooks;
create policy outgoing_webhooks_read_admin on public.outgoing_webhooks for select to authenticated using(public.has_role(organization_id,array['owner','admin']));
create policy outgoing_webhooks_insert_admin on public.outgoing_webhooks for insert to authenticated with check(public.has_role(organization_id,array['owner','admin']) and created_by=auth.uid());
revoke update,delete on public.outgoing_webhooks from authenticated;

-- Soft-delete/restore uses controlled functions; direct mutation of the trash ledger is denied.
drop policy if exists trash_update on public.trash_items;
revoke update,delete on public.trash_items from authenticated;

drop policy if exists packages_write on public.sponsorship_packages;

-- Sponsorship package rows are tenant-owned and must reference a proposal in the same organization.
alter table public.sponsorship_packages enable row level security;alter table public.sponsorship_packages force row level security;
create policy sponsorship_packages_read on public.sponsorship_packages for select to authenticated using(public.is_member(organization_id));
create policy sponsorship_packages_write on public.sponsorship_packages for all to authenticated using(public.has_role(organization_id,array['owner','admin','member'])) with check(public.has_role(organization_id,array['owner','admin','member']) and exists(select 1 from public.proposals p where p.id=proposal_id and p.organization_id=sponsorship_packages.organization_id));

-- Notification recipients may only change their read marker.
revoke update on public.notifications from authenticated;
grant update(read_at) on public.notifications to authenticated;

-- Restrict brand writes to organization-owned rows and prevent global directory mutation.
drop policy if exists brands_write on public.brands;
drop policy if exists brands_insert_member on public.brands;
drop policy if exists brands_update_member on public.brands;
create policy brands_insert_member on public.brands for insert to authenticated with check(organization_id is not null and public.has_role(organization_id,array['owner','admin','member']) and is_global=false);
create policy brands_update_member on public.brands for update to authenticated using(organization_id is not null and public.has_role(organization_id,array['owner','admin','member']) and is_global=false) with check(organization_id is not null and public.has_role(organization_id,array['owner','admin','member']) and is_global=false);
revoke update on public.brands from authenticated;
grant update(name,niche,audience_tags,budget_min,budget_max,regions,website,notes) on public.brands to authenticated;

-- Tasks can be created by members but ownership and organization identity cannot be reassigned.
drop policy if exists tasks_write on public.tasks;
create policy tasks_insert on public.tasks for insert to authenticated with check(public.has_role(organization_id,array['owner','admin','member']) and created_by=auth.uid() and (assigned_to is null or exists(select 1 from public.memberships m where m.organization_id=tasks.organization_id and m.user_id=assigned_to)));
revoke update,delete on public.tasks from authenticated;
drop policy if exists media_kits_all on public.media_kits;
create policy media_kits_read on public.media_kits for select to authenticated using(public.is_member(organization_id));
create policy media_kits_insert on public.media_kits for insert to authenticated with check(public.has_role(organization_id,array['owner','admin','member']) and created_by=auth.uid());
revoke update,delete on public.media_kits from authenticated;
drop policy if exists trash_insert on public.trash_items;
revoke insert on public.trash_items from authenticated;
revoke update on public.comments from authenticated;
grant update(body,updated_at,deleted_at) on public.comments to authenticated;
