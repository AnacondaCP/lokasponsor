create table public.consent_records (
  user_id uuid not null references auth.users(id) on delete cascade,
  consent_type text not null check (consent_type in ('terms', 'privacy')),
  policy_version text not null,
  granted_at timestamptz not null default now(),
  primary key (user_id, consent_type)
);

alter table public.consent_records enable row level security;
revoke all on public.consent_records from public, anon, authenticated;
grant select on public.consent_records to authenticated;

create policy consent_records_select_own
  on public.consent_records
  for select
  to authenticated
  using (user_id = auth.uid());

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  organization_id uuid;
  full_name text;
  organization_name text;
begin
  full_name := btrim(coalesce(new.raw_user_meta_data ->> 'full_name', ''));
  organization_name := btrim(coalesce(new.raw_user_meta_data ->> 'organization_name', ''));

  if length(full_name) < 2 or length(full_name) > 120 then
    raise exception 'INVALID_SIGNUP_FULL_NAME';
  end if;
  if length(organization_name) < 2 or length(organization_name) > 120 then
    raise exception 'INVALID_SIGNUP_ORGANIZATION';
  end if;
  if new.raw_user_meta_data ->> 'terms_accepted' is distinct from 'true'
    or new.raw_user_meta_data ->> 'privacy_accepted' is distinct from 'true' then
    raise exception 'SIGNUP_CONSENT_REQUIRED';
  end if;

  insert into public.profiles (user_id, full_name)
  values (new.id, full_name);

  insert into public.organizations (name, slug, owner_id)
  values (
    organization_name,
    trim(both '-' from regexp_replace(lower(organization_name), '[^a-z0-9]+', '-', 'g'))
      || '-' || substr(new.id::text, 1, 8),
    new.id
  )
  returning id into organization_id;

  insert into public.memberships (organization_id, user_id, role)
  values (organization_id, new.id, 'owner');

  insert into public.subscriptions (organization_id, plan_code, status)
  values (organization_id, 'free', 'active');

  insert into public.consent_records (user_id, consent_type, policy_version)
  values
    (new.id, 'terms', '1.0'),
    (new.id, 'privacy', '1.0');

  return new;
end;
$$;

revoke all on function public.handle_new_user() from public, anon, authenticated;
