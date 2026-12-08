alter table public.deal_rooms add column if not exists approved_ip_hash text;
create table public.deal_room_comments(
 id uuid primary key default gen_random_uuid(),deal_room_id uuid not null references public.deal_rooms(id) on delete cascade,
 author_name text not null check(length(author_name) between 2 and 100),author_email citext not null,body text not null check(length(body) between 1 and 4000),created_at timestamptz not null default now());
create table public.deal_room_access_logs(
 id uuid primary key default gen_random_uuid(),deal_room_id uuid not null references public.deal_rooms(id) on delete cascade,
 event_type text not null,ip_hash text,user_agent text,created_at timestamptz not null default now());
alter table public.deal_room_comments enable row level security;alter table public.deal_room_comments force row level security;
alter table public.deal_room_access_logs enable row level security;alter table public.deal_room_access_logs force row level security;
revoke all on public.deal_room_comments,public.deal_room_access_logs from anon,authenticated;
create or replace function public.approve_deal_room(p_room_id uuid,p_name text,p_email citext,p_document_hash text,p_ip_hash text)
returns public.deal_rooms language plpgsql security definer set search_path='' as $$
declare changed public.deal_rooms;
begin
 update public.deal_rooms set approved_at=now(),approved_by_name=p_name,approved_by_email=p_email,approved_document_hash=p_document_hash,approved_ip_hash=p_ip_hash
 where id=p_room_id and revoked_at is null and approved_at is null and (expires_at is null or expires_at>now()) returning * into changed;
 if not found then raise exception 'ROOM_NOT_APPROVABLE';end if;
 insert into public.deal_room_access_logs(deal_room_id,event_type,ip_hash) values(p_room_id,'approved',p_ip_hash);
 return changed;
end $$;
revoke all on function public.approve_deal_room(uuid,text,citext,text,text) from public,anon,authenticated;
grant execute on function public.approve_deal_room(uuid,text,citext,text,text) to service_role;
