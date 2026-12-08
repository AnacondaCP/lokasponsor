create table public.admin_email_challenges(
  id uuid primary key default gen_random_uuid(),
  admin_id uuid not null references public.admin_users(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  session_id_hash text not null,
  code_hash text,
  sent_at timestamptz not null default now(),
  expires_at timestamptz not null,
  attempts integer not null default 0 check(attempts between 0 and 5),
  verified_at timestamptz,
  created_at timestamptz not null default now(),
  unique(admin_id,session_id_hash)
);

alter table public.admin_email_challenges enable row level security;
alter table public.admin_email_challenges force row level security;
revoke all on public.admin_email_challenges from anon,authenticated;
grant all on public.admin_email_challenges to service_role;
