create unique index if not exists user_sessions_identity on public.user_sessions(user_id,session_id);
drop policy if exists user_session_self_update on public.user_sessions;
create policy user_session_self_insert on public.user_sessions for insert to authenticated with check(user_id=auth.uid());
create or replace function public.touch_user_session(p_session_id text)
returns void language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null or length(p_session_id)<32 then raise exception 'FORBIDDEN'; end if;
 insert into public.user_sessions(user_id,session_id,last_seen_at) values(auth.uid(),p_session_id,now())
 on conflict(user_id,session_id) do update set last_seen_at=now();
end $$;
revoke all on function public.touch_user_session(text) from public;
grant execute on function public.touch_user_session(text) to authenticated;
