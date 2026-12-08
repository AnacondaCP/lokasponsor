create unique index if not exists referrals_one_pending_code_per_org on public.referrals(referrer_organization_id) where referred_organization_id is null;
create policy referrals_create_owner on public.referrals for insert to authenticated with check(public.has_role(referrer_organization_id,array['owner','admin']));
