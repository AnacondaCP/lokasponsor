create table public.data_requests(id uuid primary key default gen_random_uuid(),user_id uuid not null references auth.users(id) on delete cascade,request_type text not null check(request_type in ('export','deletion')),status text not null default 'pending' check(status in ('pending','processing','completed','rejected')),reason text,requested_at timestamptz not null default now(),scheduled_at timestamptz,completed_at timestamptz,admin_note text);
alter table public.data_requests enable row level security;alter table public.data_requests force row level security;
create policy data_requests_self_read on public.data_requests for select to authenticated using(user_id=auth.uid());
revoke insert,update,delete on public.data_requests from anon,authenticated;
