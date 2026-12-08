alter table public.profiles add column if not exists theme_preference text not null default 'system' check(theme_preference in ('light','dark','system'));
alter table public.profiles add column if not exists onboarding_state jsonb not null default '{"completed":false,"steps":[]}'::jsonb;
alter table public.organizations add column if not exists npwp text;
alter table public.organizations add column if not exists address text;
alter table public.brands add column if not exists slug citext;
alter table public.brands add column if not exists contact_name text;
alter table public.brands add column if not exists contact_email citext;
alter table public.brands add column if not exists opted_out_at timestamptz;
alter table public.brands add column if not exists bounce_count integer not null default 0;
alter table public.subjects add column if not exists demographics jsonb not null default '{}';
alter table public.subjects add column if not exists social_stats jsonb not null default '{}';
alter table public.proposals add column if not exists locked_by uuid references auth.users(id);
alter table public.proposals add column if not exists locked_at timestamptz;
alter table public.pitches add column if not exists schedule_at timestamptz;
alter table public.pitches add column if not exists idempotency_key text;
create unique index if not exists pitches_idempotency_key on public.pitches(organization_id,idempotency_key) where idempotency_key is not null;
create index if not exists brands_niche_gin on public.brands using gin(niche);
create index if not exists brands_audience_gin on public.brands using gin(audience_tags);
create index if not exists subjects_niche_gin on public.subjects using gin(niche);

create or replace function public.create_proposal_record(
 p_org uuid,p_subject jsonb,p_title text,p_tone text,p_seed integer,p_content jsonb,p_template uuid default null
) returns table(id uuid,subject_id uuid,title text,version integer,content jsonb)
language plpgsql security invoker set search_path='' as $$
declare v_subject uuid;v_proposal public.proposals;v_limit bigint;v_plan text;
begin
 if auth.uid() is null or not public.has_role(p_org,array['owner','admin','member']) then raise exception 'FORBIDDEN'; end if;
 select s.plan_code into v_plan from public.subscriptions s where s.organization_id=p_org and s.status in ('active','trialing','past_due');
 select nullif(pl.limits->>'proposals','')::bigint into v_limit from public.plans pl where pl.code=coalesce(v_plan,'free');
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
) returns public.proposals language plpgsql security invoker set search_path='' as $$
declare current_row public.proposals; changed public.proposals;
begin
 select * into current_row from public.proposals where id=p_id for update;
 if not found or not public.is_member(current_row.organization_id) then raise exception 'NOT_FOUND'; end if;
 if not public.has_role(current_row.organization_id,array['owner','admin','member']) then raise exception 'FORBIDDEN'; end if;
 if current_row.version<>p_expected_version then raise exception 'CONFLICT_VERSION'; end if;
 update public.proposals set title=coalesce(p_title,title),content=coalesce(p_content,content),status=coalesce(p_status,status),version=version+1,updated_at=now()
 where id=p_id returning * into changed;
 insert into public.proposal_versions(proposal_id,version,content,change_note,created_by) values(p_id,changed.version,changed.content,coalesce(p_change_note,'Perubahan proposal'),auth.uid());
 insert into public.audit_logs(organization_id,actor_id,action,entity_type,entity_id,meta) values(changed.organization_id,auth.uid(),'proposal.updated','proposal',p_id,jsonb_build_object('version',changed.version));
 return changed;
end $$;
revoke all on function public.update_proposal_version(uuid,integer,text,jsonb,public.proposal_status,text) from public;
grant execute on function public.update_proposal_version(uuid,integer,text,jsonb,public.proposal_status,text) to authenticated;
