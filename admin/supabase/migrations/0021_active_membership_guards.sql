create or replace function public.has_role(org_id uuid,allowed text[])
returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.memberships m join public.profiles p on p.user_id=m.user_id where m.organization_id=org_id and m.user_id=auth.uid() and p.status='active' and m.role::text=any(allowed))
$$;

create or replace function public.update_proposal_version(
 p_id uuid,p_expected_version integer,p_title text default null,p_content jsonb default null,p_status public.proposal_status default null,p_change_note text default null
) returns public.proposals language plpgsql security definer set search_path='' as $$
declare current_row public.proposals; changed public.proposals;
begin
 select * into current_row from public.proposals where id=p_id and deleted_at is null for update;
 if not found or not public.has_role(current_row.organization_id,array['owner','admin','member']) then raise exception 'NOT_FOUND'; end if;
 if current_row.version<>p_expected_version then raise exception 'CONFLICT_VERSION'; end if;
 update public.proposals set title=coalesce(p_title,title),content=coalesce(p_content,content),status=coalesce(p_status,status),version=version+1,updated_at=now() where id=p_id returning * into changed;
 insert into public.proposal_versions(proposal_id,version,content,change_note,created_by) values(p_id,changed.version,changed.content,coalesce(p_change_note,'Perubahan proposal'),auth.uid());
 insert into public.audit_logs(organization_id,actor_id,action,entity_type,entity_id,meta) values(changed.organization_id,auth.uid(),'proposal.updated','proposal',p_id,jsonb_build_object('version',changed.version));
 return changed;
end $$;
revoke all on function public.update_proposal_version(uuid,integer,text,jsonb,public.proposal_status,text) from public;
grant execute on function public.update_proposal_version(uuid,integer,text,jsonb,public.proposal_status,text) to authenticated;

create or replace function public.move_pitch(p_pitch_id uuid,p_to_status public.pitch_status,p_to_order numeric,p_expected_version integer)
returns public.pitches language plpgsql security definer set search_path='' as $$
declare current_pitch public.pitches; changed public.pitches; action_name text;
begin
 select * into current_pitch from public.pitches where id=p_pitch_id and deleted_at is null for update;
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

create or replace function public.revoke_deal_room(p_id uuid)
returns uuid language plpgsql security definer set search_path='' as $$
declare changed uuid;
begin
 update public.deal_rooms set revoked_at=now() where id=p_id and revoked_at is null and public.is_member(organization_id) and public.has_role(organization_id,array['owner','admin','member']) returning id into changed;
 if changed is null then raise exception 'NOT_FOUND';end if;
 insert into public.audit_logs(organization_id,actor_id,action,entity_type,entity_id) select organization_id,auth.uid(),'dealroom.revoked','deal_room',id from public.deal_rooms where id=changed;
 return changed;
end $$;
revoke all on function public.revoke_deal_room(uuid) from public;
grant execute on function public.revoke_deal_room(uuid) to authenticated;
revoke all on function public.has_role(uuid,text[]) from public,anon;
grant execute on function public.has_role(uuid,text[]) to authenticated,service_role;
revoke all on function public.is_member(uuid) from public,anon;
grant execute on function public.is_member(uuid) to authenticated,service_role;
