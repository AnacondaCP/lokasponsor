import { expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

it('removes direct membership writes while preserving authenticated reads', () => {
  const migration = readFileSync(
    resolve(process.cwd(), 'supabase/migrations/0026_membership_write_hardening.sql'),
    'utf8',
  );

  expect(migration).toMatch(
    /drop policy if exists memberships_admin_manage on public\.memberships/i,
  );
  expect(migration).toMatch(
    /revoke all privileges on table public\.memberships from anon, authenticated/i,
  );
  expect(migration).toMatch(/grant select on table public\.memberships to authenticated/i);
});

it('keeps invitation acceptance as a trusted membership-creation path', () => {
  const migration = readFileSync(
    resolve(process.cwd(), 'supabase/migrations/0017_invitation_acceptance.sql'),
    'utf8',
  );

  expect(migration).toMatch(/security definer set search_path=''/i);
  expect(migration).toMatch(
    /grant execute on function public\.accept_invitation\(text\) to authenticated/i,
  );
});
