alter table public.outgoing_webhooks add column if not exists secret_ciphertext text;
alter table public.webhook_deliveries drop constraint if exists webhook_deliveries_status_check;
alter table public.webhook_deliveries add constraint webhook_deliveries_status_check check(status in ('queued','processing','delivered','failed','dead'));
alter table public.webhook_deliveries add column if not exists locked_at timestamptz;
alter table public.webhook_deliveries add column if not exists locked_by text;
create index if not exists webhook_delivery_claim on public.webhook_deliveries(status,next_attempt_at,created_at);
create or replace function public.enqueue_outgoing_webhooks()
returns trigger language plpgsql security definer set search_path='' as $$
declare event_name text;hook record;payload jsonb;
begin
 if new.organization_id is null then return new; end if;
 event_name:=case new.action
  when 'proposal.created' then 'proposal.created'
  when 'proposal.updated' then 'proposal.updated'
  when 'proposal.exported' then 'proposal.exported'
  when 'pitch.created' then 'pitch.created'
  when 'pitch.sent' then 'pitch.sent'
  when 'pitch.status_changed' then 'pitch.status_changed'
  when 'deal.won' then 'deal.won'
  when 'deal.lost' then 'deal.lost'
  else null end;
 if event_name is null then return new; end if;
 payload:=jsonb_build_object('id',new.id,'type',event_name,'created_at',new.created_at,'entity_type',new.entity_type,'entity_id',new.entity_id,'metadata',new.meta);
 for hook in select id from public.outgoing_webhooks where organization_id=new.organization_id and is_active=true and event_name=any(events) loop
  insert into public.webhook_deliveries(webhook_id,event_type,payload) values(hook.id,event_name,payload);
 end loop;
 return new;
end $$;
drop trigger if exists audit_enqueue_outgoing_webhooks on public.audit_logs;
create trigger audit_enqueue_outgoing_webhooks after insert on public.audit_logs for each row execute procedure public.enqueue_outgoing_webhooks();

create or replace function public.claim_webhook_deliveries(p_count integer,p_worker text)
returns setof public.webhook_deliveries language sql security definer set search_path='' as $$
 with picked as(select id from public.webhook_deliveries where status='queued' and next_attempt_at<=now() order by next_attempt_at,created_at limit greatest(1,least(p_count,25)) for update skip locked)
 update public.webhook_deliveries d set status='processing',locked_at=now(),locked_by=p_worker from picked where d.id=picked.id returning d.*;
$$;
revoke all on function public.claim_webhook_deliveries(integer,text) from public,anon,authenticated;
grant execute on function public.claim_webhook_deliveries(integer,text) to service_role;

create or replace function public.move_pitch(p_pitch_id uuid,p_to_status public.pitch_status,p_to_order numeric,p_expected_version integer)
returns public.pitches language plpgsql security invoker set search_path='' as $$
declare current_pitch public.pitches; changed public.pitches; action_name text;
begin
 select * into current_pitch from public.pitches where id=p_pitch_id for update;
 if not found or not public.is_member(current_pitch.organization_id) then raise exception 'NOT_FOUND'; end if;
 if current_pitch.version<>p_expected_version then raise exception 'CONFLICT_VERSION'; end if;
 if not ((current_pitch.status='draft' and p_to_status='sent') or (current_pitch.status='sent' and p_to_status in ('opened','negotiation','rejected')) or (current_pitch.status='opened' and p_to_status in ('negotiation','deal','rejected')) or (current_pitch.status='negotiation' and p_to_status in ('deal','rejected')) or (current_pitch.status='rejected' and p_to_status='negotiation') or current_pitch.status=p_to_status) then raise exception 'INVALID_TRANSITION'; end if;
 update public.pitches set status=p_to_status,stage_order=p_to_order,version=version+1,updated_at=now() where id=p_pitch_id returning * into changed;
 insert into public.pitch_events(pitch_id,organization_id,type,meta) values(p_pitch_id,changed.organization_id,'status_change',jsonb_build_object('from',current_pitch.status,'to',p_to_status,'version',changed.version));
 action_name:=case when p_to_status='deal' then 'deal.won' when p_to_status='rejected' then 'deal.lost' else 'pitch.status_changed' end;
 insert into public.audit_logs(organization_id,actor_id,actor_type,action,entity_type,entity_id,meta) values(changed.organization_id,auth.uid(),'user',action_name,'pitch',p_pitch_id,jsonb_build_object('from',current_pitch.status,'to',p_to_status,'version',changed.version));
 return changed;
end $$;
