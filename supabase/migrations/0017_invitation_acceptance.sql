create or replace function public.accept_invitation(p_token_hash text)
returns uuid language plpgsql security definer set search_path='' as $$
declare invitation public.invitations;current_email public.citext;result_org uuid;plan_code text;member_limit integer;member_count integer;
begin
 if auth.uid() is null then raise exception 'UNAUTHENTICATED';end if;
 if not exists(select 1 from public.profiles p where p.user_id=auth.uid() and p.status='active') then raise exception 'ACCOUNT_INACTIVE';end if;
 current_email:=lower(coalesce(auth.jwt()->>'email',''))::public.citext;
 select * into invitation from public.invitations where token_hash=p_token_hash and accepted_at is null and revoked_at is null and expires_at>now() for update;
 if not found or invitation.email<>current_email then raise exception 'INVITATION_INVALID';end if;
 select coalesce(s.plan_code,'free') into plan_code from public.subscriptions s where s.organization_id=invitation.organization_id;
 select nullif(p.limits->>'members','')::integer into member_limit from public.plans p where p.code=coalesce(plan_code,'free');
 select count(*)::integer into member_count from public.memberships m where m.organization_id=invitation.organization_id;
 if member_limit is not null and member_count>=member_limit then raise exception 'MEMBER_LIMIT_REACHED';end if;
 insert into public.memberships(organization_id,user_id,role) values(invitation.organization_id,auth.uid(),invitation.role) on conflict(organization_id,user_id) do nothing;
 update public.invitations set accepted_at=now() where id=invitation.id;
 insert into public.audit_logs(organization_id,actor_id,action,entity_type,entity_id,meta) values(invitation.organization_id,auth.uid(),'team.invitation_accepted','invitation',invitation.id,jsonb_build_object('role',invitation.role));
 result_org:=invitation.organization_id;return result_org;
end $$;
revoke all on function public.accept_invitation(text) from public,anon;
grant execute on function public.accept_invitation(text) to authenticated;
