insert into public.profiles (user_id, full_name)
select
  u.id,
  btrim(coalesce(u.raw_user_meta_data ->> 'full_name', ''))
from auth.users u
on conflict (user_id) do nothing;

do $$
declare
  account auth.users%rowtype;
  v_organization_id uuid;
  v_organization_name text;
  v_organization_slug text;
begin
  for account in
    select u.*
    from auth.users u
    where not exists (
      select 1
      from public.memberships m
      where m.user_id = u.id
    )
  loop
    v_organization_id := null;
    if v_organization_id is null then
      select o.id into v_organization_id
      from public.organizations o
      where o.owner_id = account.id and o.deleted_at is null
      order by o.created_at
      limit 1;
    end if;

    if v_organization_id is null then
      v_organization_name := coalesce(
        nullif(btrim(account.raw_user_meta_data ->> 'organization_name'), ''),
        'Workspace ' || substr(account.id::text, 1, 8)
      );
      v_organization_slug :=
        trim(both '-' from regexp_replace(lower(v_organization_name), '[^a-z0-9]+', '-', 'g'))
        || '-' || replace(account.id::text, '-', '');

      insert into public.organizations (name, slug, owner_id)
      values (v_organization_name, v_organization_slug, account.id)
      on conflict (slug) do nothing
      returning id into v_organization_id;
    end if;

    if v_organization_id is null then
      raise exception 'Unable to create a workspace for an existing Auth user';
    end if;

    insert into public.memberships (organization_id, user_id, role)
    values (v_organization_id, account.id, 'owner')
    on conflict (organization_id, user_id) do nothing;

    insert into public.subscriptions (organization_id, plan_code, status)
    values (v_organization_id, 'free', 'active')
    on conflict (organization_id) do nothing;
  end loop;
end;
$$;

insert into public.consent_records (user_id, consent_type, policy_version)
select u.id, 'terms', '1.0'
from auth.users u
where u.raw_user_meta_data ->> 'terms_accepted' = 'true'
on conflict (user_id, consent_type) do nothing;

insert into public.consent_records (user_id, consent_type, policy_version)
select u.id, 'privacy', '1.0'
from auth.users u
where u.raw_user_meta_data ->> 'privacy_accepted' = 'true'
on conflict (user_id, consent_type) do nothing;
