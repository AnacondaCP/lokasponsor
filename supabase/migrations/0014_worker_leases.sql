create or replace function public.claim_webhook_deliveries(p_count integer,p_worker text)
returns setof public.webhook_deliveries language plpgsql security definer set search_path='' as $$
declare picked record;
begin
 update public.webhook_deliveries set status='queued',locked_at=null,locked_by=null where status='processing' and locked_at<now()-interval '5 minutes';
 return query with selected as(select id from public.webhook_deliveries where status='queued' and next_attempt_at<=now() order by next_attempt_at,created_at limit greatest(1,least(p_count,25)) for update skip locked)
 update public.webhook_deliveries d set status='processing',locked_at=now(),locked_by=p_worker from selected where d.id=selected.id returning d.*;
end $$;
revoke all on function public.claim_webhook_deliveries(integer,text) from public,anon,authenticated;
grant execute on function public.claim_webhook_deliveries(integer,text) to service_role;

create or replace function public.finish_job(p_id uuid,p_success boolean,p_error text default null,p_retry_at timestamptz default null)
returns public.jobs language plpgsql security definer set search_path='' as $$
declare current_job public.jobs;changed public.jobs;
begin
 select * into current_job from public.jobs where id=p_id for update;
 if not found then raise exception 'JOB_NOT_FOUND';end if;
 if current_job.status<>'running' then raise exception 'JOB_NOT_RUNNING';end if;
 if p_success then update public.jobs set status='succeeded',locked_at=null,locked_by=null,last_error=null where id=p_id returning * into changed;
 elsif current_job.attempts>=current_job.max_attempts then update public.jobs set status='dead',locked_at=null,locked_by=null,last_error=left(coalesce(p_error,'JOB_FAILED'),1000) where id=p_id returning * into changed;
 else update public.jobs set status='queued',run_at=coalesce(p_retry_at,now()+make_interval(secs=>least(900,power(2,current_job.attempts)::integer))),locked_at=null,locked_by=null,last_error=left(coalesce(p_error,'JOB_FAILED'),1000) where id=p_id returning * into changed;
 end if;
 return changed;
end $$;
revoke all on function public.finish_job(uuid,boolean,text,timestamptz) from public,anon,authenticated;
grant execute on function public.finish_job(uuid,boolean,text,timestamptz) to service_role;
create or replace function public.claim_jobs(p_queue text,p_count integer,p_worker text)
returns setof public.jobs language plpgsql security definer set search_path='' as $$
begin
 update public.jobs set status='queued',locked_at=null,locked_by=null where queue=p_queue and status='running' and locked_at<now()-interval '5 minutes';
 return query with picked as(select id from public.jobs where queue=p_queue and status='queued' and run_at<=now() order by run_at limit greatest(1,least(p_count,25)) for update skip locked)
 update public.jobs j set status='running',locked_at=now(),locked_by=p_worker,attempts=j.attempts+1 from picked where j.id=picked.id returning j.*;
end $$;
revoke all on function public.claim_jobs(text,integer,text) from public,anon,authenticated;
grant execute on function public.claim_jobs(text,integer,text) to service_role;
