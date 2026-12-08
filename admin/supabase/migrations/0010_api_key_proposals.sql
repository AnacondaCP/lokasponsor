create or replace function public.create_proposal_api_key(
 p_org uuid,p_actor uuid,p_subject jsonb,p_title text,p_tone text,p_seed integer,p_content jsonb
) returns table(id uuid,title text,status public.proposal_status,version integer)
language plpgsql security definer set search_path='' as $$
declare v_subject uuid;v_proposal public.proposals;v_limit bigint;v_count bigint;v_period date:=date_trunc('month',now() at time zone 'Asia/Jakarta')::date;v_plan text;
begin
 if not exists(select 1 from public.memberships where organization_id=p_org and user_id=p_actor and role in ('owner','admin','member')) then raise exception 'FORBIDDEN'; end if;
 select plan_code into v_plan from public.subscriptions where organization_id=p_org and status in ('active','trialing');
 select nullif(limits->>'proposals','')::bigint into v_limit from public.plans where code=coalesce(v_plan,'free');
 insert into public.usage_counters(organization_id,metric,period,count) values(p_org,'proposals',v_period,1)
 on conflict(organization_id,metric,period) do update set count=public.usage_counters.count+1 returning count into v_count;
 if v_limit is not null and v_count>v_limit then update public.usage_counters set count=count-1 where organization_id=p_org and metric='proposals' and period=v_period;raise exception 'PLAN_LIMIT_REACHED';end if;
 insert into public.subjects(organization_id,type,name,description,audience_size,location,niche)
 values(p_org,p_subject->>'type',p_subject->>'name',p_subject->>'description',coalesce((p_subject->>'audience_size')::bigint,0),p_subject->>'location',array(select jsonb_array_elements_text(coalesce(p_subject->'niche','[]'::jsonb)))) returning subjects.id into v_subject;
 insert into public.proposals(organization_id,subject_id,title,status,tone,seed,content,created_by)
 values(p_org,v_subject,p_title,'draft',p_tone,p_seed,p_content,p_actor) returning * into v_proposal;
 insert into public.proposal_versions(proposal_id,version,content,change_note,created_by) values(v_proposal.id,1,p_content,'Versi awal melalui API publik',p_actor);
 insert into public.audit_logs(organization_id,actor_id,actor_type,action,entity_type,entity_id,meta) values(p_org,p_actor,'api_key','proposal.created','proposal',v_proposal.id,jsonb_build_object('source','api_v1'));
 return query select v_proposal.id,v_proposal.title,v_proposal.status,v_proposal.version;
end $$;
revoke all on function public.create_proposal_api_key(uuid,uuid,jsonb,text,text,integer,jsonb) from public,anon,authenticated;
grant execute on function public.create_proposal_api_key(uuid,uuid,jsonb,text,text,integer,jsonb) to service_role;
