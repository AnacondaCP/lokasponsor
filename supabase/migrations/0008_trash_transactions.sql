create or replace function public.trash_proposal(p_id uuid)
returns uuid language plpgsql security invoker set search_path='' as $$
declare current_row public.proposals;trash_id uuid;
begin
 select * into current_row from public.proposals where id=p_id and deleted_at is null for update;
 if not found or not public.has_role(current_row.organization_id,array['owner','admin','member']) then raise exception 'NOT_FOUND'; end if;
 insert into public.trash_items(organization_id,entity_type,entity_id,deleted_by,payload,purge_at)
 values(current_row.organization_id,'proposal',p_id,auth.uid(),to_jsonb(current_row),now()+interval '30 days')
 on conflict(organization_id,entity_type,entity_id) do update set deleted_by=auth.uid(),payload=excluded.payload,purge_at=excluded.purge_at,restored_at=null returning id into trash_id;
 update public.proposals set deleted_at=now() where id=p_id;
 insert into public.audit_logs(organization_id,actor_id,action,entity_type,entity_id) values(current_row.organization_id,auth.uid(),'proposal.trashed','proposal',p_id);
 return trash_id;
end $$;
revoke all on function public.trash_proposal(uuid) from public;
grant execute on function public.trash_proposal(uuid) to authenticated;
create or replace function public.restore_proposal(p_trash_id uuid)
returns uuid language plpgsql security invoker set search_path='' as $$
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
