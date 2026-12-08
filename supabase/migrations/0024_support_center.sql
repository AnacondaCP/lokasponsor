create table public.support_conversations(
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references auth.users(id) on delete cascade,
  assigned_admin_id uuid references public.admin_users(id),
  subject text not null default 'Dukungan LokaSponsor',
  status text not null default 'open' check(status in ('open','pending','resolved','archived','snoozed','escalated')),
  priority text not null default 'normal' check(priority in ('low','normal','high','urgent')),
  channel text not null default 'chat',
  last_message_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.support_messages(
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.support_conversations(id) on delete cascade,
  sender_id uuid not null references auth.users(id) on delete cascade,
  sender_type text not null check(sender_type in ('customer','admin','system')),
  body text not null check(length(body) between 1 and 10000),
  attachment_url text,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create table public.support_tickets(
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid references public.support_conversations(id) on delete set null,
  customer_id uuid not null references auth.users(id) on delete cascade,
  assigned_admin_id uuid references public.admin_users(id),
  title text not null,
  description text not null,
  status text not null default 'open' check(status in ('open','pending','waiting_customer','resolved','closed')),
  priority text not null default 'normal' check(priority in ('low','normal','high','urgent')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index support_conversations_customer on public.support_conversations(customer_id,last_message_at desc);
create index support_messages_conversation on public.support_messages(conversation_id,created_at);
create index support_tickets_status on public.support_tickets(status,updated_at desc);

alter table public.support_conversations enable row level security;
alter table public.support_messages enable row level security;
alter table public.support_tickets enable row level security;

create policy support_conversations_owner on public.support_conversations
  for all to authenticated
  using(customer_id=auth.uid())
  with check(customer_id=auth.uid());

create policy support_messages_owner on public.support_messages
  for all to authenticated
  using(exists(select 1 from public.support_conversations c where c.id=conversation_id and c.customer_id=auth.uid()))
  with check(exists(select 1 from public.support_conversations c where c.id=conversation_id and c.customer_id=auth.uid()) and sender_id=auth.uid());

create policy support_tickets_owner on public.support_tickets
  for all to authenticated
  using(customer_id=auth.uid())
  with check(customer_id=auth.uid());

grant all on public.support_conversations to service_role;
grant all on public.support_messages to service_role;
grant all on public.support_tickets to service_role;

do $$ begin
  if not exists(select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='support_conversations') then
    alter publication supabase_realtime add table public.support_conversations;
  end if;
  if not exists(select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='support_messages') then
    alter publication supabase_realtime add table public.support_messages;
  end if;
end $$;
