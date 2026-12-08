-- Membership changes are handled by trusted signup and invitation functions.
drop policy if exists memberships_admin_manage on public.memberships;
revoke all privileges on table public.memberships from anon, authenticated;
grant select on table public.memberships to authenticated;
