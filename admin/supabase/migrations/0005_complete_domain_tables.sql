-- Supporting domain tables required by billing, collaboration, public pages and integrations.
create table public.payments(
 id uuid primary key default gen_random_uuid(),organization_id uuid not null references public.organizations(id) on delete restrict,
 scalev_order_id text not null unique,scalev_event_id text unique,plan_code text not null references public.plans(code),
 amount bigint not null check(amount>=0),tax_amount bigint not null default 0 check(tax_amount>=0),currency text not null default 'IDR',
 status text not null check(status in ('pending','paid','failed','refunded','expired')),paid_at timestamptz,payer_email citext,
 raw_payload jsonb not null default '{}',created_at timestamptz not null default now(),updated_at timestamptz not null default now());
create table public.invoices(
 id uuid primary key default gen_random_uuid(),organization_id uuid not null references public.organizations(id) on delete restrict,
 payment_id uuid references public.payments(id),number text not null unique,subtotal bigint not null check(subtotal>=0),tax bigint not null default 0 check(tax>=0),
 total bigint not null check(total>=0),status text not null default 'issued' check(status in ('draft','issued','paid','void')),
 pdf_path text,issued_at timestamptz not null default now(),created_at timestamptz not null default now());
create table public.webhook_events(
 id uuid primary key default gen_random_uuid(),provider text not null,event_id text not null,event_type text not null,payload jsonb not null default '{}',
 status text not null default 'received' check(status in ('received','processing','processed','failed','ignored')),attempts integer not null default 0,
 error text,received_at timestamptz not null default now(),processed_at timestamptz,unique(provider,event_id));
create table public.brand_shortlists(
 id uuid primary key default gen_random_uuid(),organization_id uuid not null references public.organizations(id) on delete cascade,
 brand_id uuid not null references public.brands(id) on delete cascade,subject_id uuid references public.subjects(id) on delete set null,
 score numeric not null default 0 check(score between 0 and 100),note text,created_by uuid references auth.users(id),created_at timestamptz not null default now(),
 unique(organization_id,brand_id,subject_id));
create table public.media_kits(
 id uuid primary key default gen_random_uuid(),organization_id uuid not null references public.organizations(id) on delete cascade,
 slug citext not null unique,title text not null,visibility text not null default 'private' check(visibility in ('private','public','password')),
 password_hash text,content jsonb not null default '{}',theme_code text not null default 'minimalis',published_at timestamptz,deleted_at timestamptz,
 created_by uuid not null references auth.users(id),created_at timestamptz not null default now(),updated_at timestamptz not null default now());
create table public.deal_rooms(
 id uuid primary key default gen_random_uuid(),organization_id uuid not null references public.organizations(id) on delete cascade,
 pitch_id uuid references public.pitches(id) on delete set null,proposal_id uuid not null references public.proposals(id),token_hash text not null unique,
 expires_at timestamptz,revoked_at timestamptz,approved_at timestamptz,approved_by_name text,approved_by_email citext,approved_document_hash text,
 created_by uuid not null references auth.users(id),created_at timestamptz not null default now());
create table public.comments(
 id uuid primary key default gen_random_uuid(),organization_id uuid not null references public.organizations(id) on delete cascade,
 entity_type text not null check(entity_type in ('proposal','pitch','deal_room','task')),entity_id uuid not null,
 parent_id uuid references public.comments(id) on delete cascade,author_id uuid not null references auth.users(id),body text not null check(length(body) between 1 and 5000),
 mentions uuid[] not null default '{}',deleted_at timestamptz,created_at timestamptz not null default now(),updated_at timestamptz not null default now());
create table public.tasks(
 id uuid primary key default gen_random_uuid(),organization_id uuid not null references public.organizations(id) on delete cascade,
 title text not null check(length(title) between 2 and 180),description text,assigned_to uuid references auth.users(id),created_by uuid not null references auth.users(id),
 due_at timestamptz,priority text not null default 'normal' check(priority in ('low','normal','high','urgent')),
 status text not null default 'todo' check(status in ('todo','in_progress','done','canceled')),completed_at timestamptz,deleted_at timestamptz,
 created_at timestamptz not null default now(),updated_at timestamptz not null default now());
create table public.notifications(
 id uuid primary key default gen_random_uuid(),organization_id uuid references public.organizations(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,type text not null,title text not null,body text not null,
 href text,read_at timestamptz,created_at timestamptz not null default now());
create table public.api_keys(
 id uuid primary key default gen_random_uuid(),organization_id uuid not null references public.organizations(id) on delete cascade,
 name text not null,key_prefix text not null,secret_hash text not null,scopes text[] not null default '{}',last_used_at timestamptz,expires_at timestamptz,revoked_at timestamptz,
 created_by uuid not null references auth.users(id),created_at timestamptz not null default now());
create table public.outgoing_webhooks(
 id uuid primary key default gen_random_uuid(),organization_id uuid not null references public.organizations(id) on delete cascade,
 url text not null,secret_hash text not null,events text[] not null default '{}',is_active boolean not null default true,consecutive_failures integer not null default 0,
 created_by uuid not null references auth.users(id),created_at timestamptz not null default now());
create table public.webhook_deliveries(
 id uuid primary key default gen_random_uuid(),webhook_id uuid not null references public.outgoing_webhooks(id) on delete cascade,
 event_type text not null,payload jsonb not null,status text not null default 'queued' check(status in ('queued','delivered','failed','dead')),
 attempts integer not null default 0,next_attempt_at timestamptz not null default now(),last_status_code integer,last_error text,delivered_at timestamptz,created_at timestamptz not null default now());
create table public.referrals(
 id uuid primary key default gen_random_uuid(),referrer_organization_id uuid not null references public.organizations(id) on delete cascade,
 referred_organization_id uuid unique references public.organizations(id) on delete cascade,code text not null unique,
 status text not null default 'pending' check(status in ('pending','qualified','rewarded','rejected')),reward_days integer not null default 30,
 rewarded_at timestamptz,created_at timestamptz not null default now());
create table public.trash_items(
 id uuid primary key default gen_random_uuid(),organization_id uuid not null references public.organizations(id) on delete cascade,
 entity_type text not null,entity_id uuid not null,deleted_by uuid not null references auth.users(id),payload jsonb not null default '{}',
 purge_at timestamptz not null default now()+interval '30 days',restored_at timestamptz,created_at timestamptz not null default now(),unique(organization_id,entity_type,entity_id));
create table public.saved_views(
 id uuid primary key default gen_random_uuid(),organization_id uuid not null references public.organizations(id) on delete cascade,
 user_id uuid references auth.users(id) on delete cascade,name text not null,resource text not null,filters jsonb not null default '{}',is_shared boolean not null default false,created_at timestamptz not null default now());
create table public.announcement_reads(announcement_id uuid not null references public.announcements(id) on delete cascade,user_id uuid not null references auth.users(id) on delete cascade,read_at timestamptz not null default now(),dismissed_at timestamptz,primary key(announcement_id,user_id));
create table public.maintenance_windows(
 id uuid primary key default gen_random_uuid(),starts_at timestamptz not null,ends_at timestamptz,mode text not null check(mode in ('banner','read_only','full')),
 message text not null,created_by uuid references public.admin_users(id),status text not null default 'scheduled',created_at timestamptz not null default now());
create table public.admin_sessions(
 id uuid primary key default gen_random_uuid(),admin_id uuid not null references public.admin_users(id) on delete cascade,session_id text not null,
 ip_hash text,user_agent text,started_at timestamptz not null default now(),last_seen_at timestamptz not null default now(),revoked_at timestamptz);
create table public.alert_rules(
 id uuid primary key default gen_random_uuid(),key text not null unique,metric text not null,condition jsonb not null,severity text not null default 'warning',channel text not null default 'in_app',is_active boolean not null default true,created_at timestamptz not null default now());

-- Enable and force RLS on every tenant-scoped domain table.
do $$ declare t text; begin foreach t in array array['payments','invoices','brand_shortlists','media_kits','deal_rooms','comments','tasks','notifications','api_keys','outgoing_webhooks','webhook_deliveries','referrals','trash_items','saved_views','announcement_reads'] loop execute format('alter table public.%I enable row level security',t); execute format('alter table public.%I force row level security',t); end loop; end $$;
-- Provider events and admin operational tables are server-only.
alter table public.webhook_events enable row level security; alter table public.webhook_events force row level security;
alter table public.maintenance_windows enable row level security; alter table public.maintenance_windows force row level security;
alter table public.admin_sessions enable row level security; alter table public.admin_sessions force row level security;
alter table public.alert_rules enable row level security; alter table public.alert_rules force row level security;
alter table public.webhook_deliveries enable row level security;

create policy payments_read on public.payments for select to authenticated using(public.has_role(organization_id,array['owner','admin']));
create policy invoices_read on public.invoices for select to authenticated using(public.is_member(organization_id));
create policy shortlist_all on public.brand_shortlists for all to authenticated using(public.is_member(organization_id)) with check(public.has_role(organization_id,array['owner','admin','member']));
create policy media_kits_all on public.media_kits for all to authenticated using(public.is_member(organization_id)) with check(public.has_role(organization_id,array['owner','admin','member']));
create policy deal_rooms_read on public.deal_rooms for select to authenticated using(public.is_member(organization_id));
create policy deal_rooms_write on public.deal_rooms for all to authenticated using(public.has_role(organization_id,array['owner','admin','member'])) with check(public.has_role(organization_id,array['owner','admin','member']));
create policy comments_read on public.comments for select to authenticated using(public.is_member(organization_id) and deleted_at is null);
create policy comments_write on public.comments for insert to authenticated with check(public.has_role(organization_id,array['owner','admin','member','viewer']) and author_id=auth.uid());
create policy comments_update_author on public.comments for update to authenticated using(author_id=auth.uid() and public.is_member(organization_id)) with check(author_id=auth.uid() and public.is_member(organization_id));
create policy tasks_read on public.tasks for select to authenticated using(public.is_member(organization_id) and deleted_at is null);
create policy tasks_write on public.tasks for all to authenticated using(public.has_role(organization_id,array['owner','admin','member'])) with check(public.has_role(organization_id,array['owner','admin','member']));
create policy notifications_self on public.notifications for select to authenticated using(user_id=auth.uid());
create policy notifications_update_self on public.notifications for update to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());
create policy api_keys_admin on public.api_keys for all to authenticated using(public.has_role(organization_id,array['owner','admin'])) with check(public.has_role(organization_id,array['owner','admin']));
create policy outgoing_webhooks_admin on public.outgoing_webhooks for all to authenticated using(public.has_role(organization_id,array['owner','admin'])) with check(public.has_role(organization_id,array['owner','admin']));
create policy referrals_read on public.referrals for select to authenticated using(public.is_member(referrer_organization_id));
create policy trash_read on public.trash_items for select to authenticated using(public.is_member(organization_id));
create policy trash_insert on public.trash_items for insert to authenticated with check(public.has_role(organization_id,array['owner','admin','member']) and deleted_by=auth.uid());
create policy trash_update on public.trash_items for update to authenticated using(public.has_role(organization_id,array['owner','admin','member'])) with check(public.has_role(organization_id,array['owner','admin','member']));
create policy saved_views_read on public.saved_views for select to authenticated using(public.is_member(organization_id) and (user_id=auth.uid() or is_shared));
create policy saved_views_write on public.saved_views for all to authenticated using(public.is_member(organization_id) and user_id=auth.uid()) with check(public.has_role(organization_id,array['owner','admin','member']) and user_id=auth.uid());
create policy announcement_reads_self on public.announcement_reads for all to authenticated using(user_id=auth.uid()) with check(user_id=auth.uid());

-- Server-only access policies. service_role bypasses RLS, but explicit grants document intent.
revoke all on public.webhook_events,public.maintenance_windows,public.admin_sessions,public.alert_rules from anon,authenticated;
revoke all on public.payments,public.invoices,public.api_keys,public.outgoing_webhooks,public.webhook_deliveries from anon;

create index payments_org_created on public.payments(organization_id,created_at desc);
create index invoices_org_created on public.invoices(organization_id,issued_at desc);
create index comments_entity on public.comments(organization_id,entity_type,entity_id,created_at);
create index tasks_due on public.tasks(organization_id,due_at) where status<>'done' and deleted_at is null;
create index notifications_user_unread on public.notifications(user_id,created_at desc) where read_at is null;
create index webhook_deliveries_retry on public.webhook_deliveries(status,next_attempt_at);
