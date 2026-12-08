create table public.rate_limit_windows(key_hash text not null,window_start timestamptz not null,request_count integer not null default 0,updated_at timestamptz not null default now(),primary key(key_hash,window_start));
alter table public.rate_limit_windows enable row level security;alter table public.rate_limit_windows force row level security;
revoke all on public.rate_limit_windows from anon,authenticated;
create or replace function public.consume_rate_limit(p_key_hash text,p_limit integer,p_window_seconds integer)
returns table(allowed boolean,request_count integer,reset_at timestamptz)
language plpgsql security definer set search_path='' as $$
declare bucket timestamptz;count_now integer;
begin
 if p_limit<1 or p_window_seconds<1 or p_window_seconds>86400 then raise exception 'RATE_LIMIT_CONFIG_INVALID';end if;
 bucket:=to_timestamp(floor(extract(epoch from now())/p_window_seconds)*p_window_seconds);
 insert into public.rate_limit_windows(key_hash,window_start,request_count) values(p_key_hash,bucket,1)
 on conflict(key_hash,window_start) do update set request_count=public.rate_limit_windows.request_count+1,updated_at=now() returning public.rate_limit_windows.request_count into count_now;
 return query select count_now<=p_limit,count_now,bucket+make_interval(secs=>p_window_seconds);
end $$;
revoke all on function public.consume_rate_limit(text,integer,integer) from public,anon,authenticated;
grant execute on function public.consume_rate_limit(text,integer,integer) to service_role;
revoke all on public.rate_limit_windows from public,anon,authenticated;
grant all on public.rate_limit_windows to service_role;
