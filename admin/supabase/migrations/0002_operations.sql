-- Atomic operations shared by worker and pipeline. Provider calls remain outside SQL.
alter table public.brands add column if not exists is_sample boolean not null default false;
create table public.usage_counters(organization_id uuid not null references public.organizations(id) on delete cascade,metric text not null,period date not null,count bigint not null default 0,primary key(organization_id,metric,period));
alter table public.usage_counters enable row level security;
create policy usage_read on public.usage_counters for select to authenticated using(public.is_member(organization_id));
create policy pitch_events_insert on public.pitch_events for insert to authenticated with check(public.has_role(organization_id,array['owner','admin','member']));
alter table public.admin_users force row level security;
alter table public.admin_action_requests force row level security;
alter table public.control_events force row level security;
alter table public.user_sessions force row level security;
alter table public.user_notes force row level security;
alter table public.user_tags force row level security;
alter table public.limit_overrides force row level security;
create or replace function public.move_pitch(p_pitch_id uuid,p_to_status public.pitch_status,p_to_order numeric,p_expected_version integer)
returns public.pitches language plpgsql security invoker set search_path='' as $$
declare current_pitch public.pitches; changed public.pitches;
begin
 select * into current_pitch from public.pitches where id=p_pitch_id for update;
 if not found or not public.is_member(current_pitch.organization_id) then raise exception 'NOT_FOUND'; end if;
 if current_pitch.version<>p_expected_version then raise exception 'CONFLICT_VERSION'; end if;
 if not (
   (current_pitch.status='draft' and p_to_status='sent') or
   (current_pitch.status='sent' and p_to_status in ('opened','negotiation','rejected')) or
   (current_pitch.status='opened' and p_to_status in ('negotiation','deal','rejected')) or
   (current_pitch.status='negotiation' and p_to_status in ('deal','rejected')) or
   (current_pitch.status='rejected' and p_to_status='negotiation') or current_pitch.status=p_to_status
 ) then raise exception 'INVALID_TRANSITION'; end if;
 update public.pitches set status=p_to_status,stage_order=p_to_order,version=version+1,updated_at=now() where id=p_pitch_id returning * into changed;
 insert into public.pitch_events(pitch_id,organization_id,type,meta) values(p_pitch_id,changed.organization_id,'status_change',jsonb_build_object('from',current_pitch.status,'to',p_to_status,'version',changed.version));
 return changed;
end $$;
revoke all on function public.move_pitch(uuid,public.pitch_status,numeric,integer) from public;
grant execute on function public.move_pitch(uuid,public.pitch_status,numeric,integer) to authenticated;
create or replace function public.claim_jobs(p_queue text,p_count integer,p_worker text)
returns setof public.jobs language sql security definer set search_path='' as $$
 with picked as (select id from public.jobs where queue=p_queue and status='queued' and run_at<=now() order by run_at limit greatest(1,least(p_count,25)) for update skip locked)
 update public.jobs j set status='running',locked_at=now(),locked_by=p_worker,attempts=j.attempts+1 from picked where j.id=picked.id returning j.*;
$$;
revoke all on function public.claim_jobs(text,integer,text) from public;
grant execute on function public.claim_jobs(text,integer,text) to service_role;
create or replace function public.increment_usage(p_org uuid,p_metric text,p_limit bigint)
returns bigint language plpgsql security definer set search_path='' as $$
declare current_period date:=date_trunc('month',now() at time zone 'Asia/Jakarta')::date; new_count bigint;
begin
 if auth.uid() is null or not public.is_member(p_org) then raise exception 'FORBIDDEN'; end if;
 insert into public.usage_counters(organization_id,metric,period,count) values(p_org,p_metric,current_period,1)
 on conflict(organization_id,metric,period) do update set count=public.usage_counters.count+1 returning count into new_count;
 if p_limit is not null and new_count>p_limit then
  update public.usage_counters set count=count-1 where organization_id=p_org and metric=p_metric and period=current_period;
  raise exception 'PLAN_LIMIT_REACHED';
 end if;
 return new_count;
end $$;
revoke all on function public.increment_usage(uuid,text,bigint) from public;
grant execute on function public.increment_usage(uuid,text,bigint) to authenticated;
