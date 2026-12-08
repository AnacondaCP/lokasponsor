import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { createClient, type SupabaseClient } from '@supabase/supabase-js';
import { getSupabaseKeyRole } from '@/lib/supabase/key-role';

const url = process.env.SUPABASE_TEST_URL;
const publishableKey = process.env.SUPABASE_TEST_PUBLISHABLE_KEY;
const secretKey = process.env.SUPABASE_TEST_SECRET_KEY;
const enabled =
  process.env.RUN_SUPABASE_INTEGRATION_TESTS === '1' &&
  Boolean(url && publishableKey && secretKey) &&
  getSupabaseKeyRole(publishableKey ?? '') === 'anon' &&
  getSupabaseKeyRole(secretKey ?? '') === 'service_role';

const supabaseTests = enabled ? describe : describe.skip;
const createdUserIds: string[] = [];
const runId = `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
const password = `Test-${runId}-Password9`;
let admin: SupabaseClient;
let firstAccount: { email: string; userId: string; organizationId: string };
let secondAccount: { email: string; userId: string; organizationId: string };

function createPublicClient() {
  if (!url || !publishableKey) throw new Error('Supabase integration test public configuration is missing.');
  return createClient(url, publishableKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
}

async function registerAccount(label: string) {
  const email = `lokasponsor-${label}-${runId}@example.com`;
  const response = await createPublicClient().auth.signUp({
    email,
    password,
    options: {
      data: {
        full_name: `Integration ${label}`,
        organization_name: `Integration ${label} ${runId}`,
        terms_accepted: true,
        privacy_accepted: true,
      },
    },
  });
  if (response.error || !response.data.user) {
    throw new Error('Supabase integration test account signup failed.');
  }
  const userId = response.data.user.id;
  createdUserIds.push(userId);

  const confirmation = await admin.auth.admin.updateUserById(userId, { email_confirm: true });
  if (confirmation.error) throw new Error('Supabase integration test account confirmation failed.');

  const { data: organization, error } = await admin
    .from('memberships')
    .select('organization_id')
    .eq('user_id', userId)
    .eq('role', 'owner')
    .single();
  if (error || !organization) {
    throw new Error('Signup trigger did not create an owner workspace.');
  }

  return { email, userId, organizationId: organization.organization_id };
}

supabaseTests('Supabase Auth and tenant integration', () => {
  beforeAll(async () => {
    if (!url || !secretKey) throw new Error('Supabase integration test admin configuration is missing.');
    admin = createClient(url, secretKey, {
      auth: { autoRefreshToken: false, persistSession: false },
    });
    firstAccount = await registerAccount('first');
    secondAccount = await registerAccount('second');
  }, 30_000);

  afterAll(async () => {
    for (const userId of createdUserIds) {
      const { error } = await admin.auth.admin.deleteUser(userId);
      if (error) throw new Error('Failed to clean up a Supabase integration test account.');
    }
  }, 30_000);

  it('creates profile, organization, owner membership, Free subscription, and consent atomically', async () => {
    const [profile, membership, subscription, consents] = await Promise.all([
      admin.from('profiles').select('full_name').eq('user_id', firstAccount.userId).single(),
      admin.from('memberships').select('role').eq('user_id', firstAccount.userId).single(),
      admin.from('subscriptions').select('plan_code,status').eq('organization_id', firstAccount.organizationId).single(),
      admin.from('consent_records').select('consent_type,policy_version').eq('user_id', firstAccount.userId),
    ]);

    expect(profile.data?.full_name).toBe('Integration first');
    expect(membership.data?.role).toBe('owner');
    expect(subscription.data).toMatchObject({ plan_code: 'free', status: 'active' });
    expect(consents.data?.map((row) => row.consent_type).sort()).toEqual(['privacy', 'terms']);
    expect(consents.data?.every((row) => row.policy_version === '1.0')).toBe(true);
  });

  it('rejects invalid passwords and does not create a second account for a duplicate email', async () => {
    const invalid = await createPublicClient().auth.signUp({
      email: `lokasponsor-invalid-${runId}@example.com`,
      password: 'short',
    });
    expect(invalid.error).not.toBeNull();

    const duplicate = await createPublicClient().auth.signUp({
      email: firstAccount.email,
      password,
      options: { data: { full_name: 'Duplicate User', organization_name: 'Duplicate Org', terms_accepted: true, privacy_accepted: true } },
    });
    expect(duplicate.error === null || duplicate.error.code === 'user_already_exists').toBe(true);
    const { data } = await admin.auth.admin.getUserById(firstAccount.userId);
    expect(data.user?.email).toBe(firstAccount.email);
  });

  it('accepts valid login and rejects incorrect credentials', async () => {
    const client = createPublicClient();
    const valid = await client.auth.signInWithPassword({ email: firstAccount.email, password });
    expect(valid.error).toBeNull();
    expect(valid.data.session).not.toBeNull();

    const invalid = await createPublicClient().auth.signInWithPassword({
      email: firstAccount.email,
      password: 'Not-the-password-123',
    });
    expect(invalid.error).not.toBeNull();
  });

  it('issues a recovery token and permits a password update', async () => {
    const { data, error } = await admin.auth.admin.generateLink({
      type: 'recovery',
      email: firstAccount.email,
    });
    expect(error).toBeNull();
    const tokenHash = data.properties?.hashed_token;
    expect(tokenHash).toBeTruthy();
    if (!tokenHash) throw new Error('Supabase did not return a recovery token hash.');

    const recoveryClient = createPublicClient();
    const verified = await recoveryClient.auth.verifyOtp({
      type: 'recovery',
      token_hash: tokenHash,
    });
    expect(verified.error).toBeNull();

    const updated = await recoveryClient.auth.updateUser({ password: `Changed-${runId}-Password8` });
    expect(updated.error).toBeNull();
  });

  it('rejects a revoked session and keeps unauthenticated and cross-tenant reads isolated', async () => {
    const { data, error } = await createPublicClient().auth.signInWithPassword({
      email: secondAccount.email,
      password,
    });
    expect(error).toBeNull();
    const accessToken = data.session?.access_token;
    expect(accessToken).toBeTruthy();

    const revoked = await admin.auth.admin.signOut(accessToken ?? '', 'global');
    expect(revoked.error).toBeNull();
    const revokedSession = await createPublicClient().auth.getUser(accessToken);
    expect(revokedSession.error).not.toBeNull();

    const anonRead = await createPublicClient()
      .from('profiles')
      .select('user_id')
      .eq('user_id', firstAccount.userId);
    expect(anonRead.error !== null || anonRead.data?.length === 0).toBe(true);

    const secondUser = await createPublicClient().auth.signInWithPassword({
      email: secondAccount.email,
      password,
    });
    const tenantClient = createClient(url ?? '', publishableKey ?? '', {
      global: { headers: { Authorization: `Bearer ${secondUser.data.session?.access_token ?? ''}` } },
      auth: { autoRefreshToken: false, persistSession: false },
    });
    const crossTenantRead = await tenantClient
      .from('organizations')
      .select('id')
      .eq('id', firstAccount.organizationId);
    expect(crossTenantRead.error).toBeNull();
    expect(crossTenantRead.data).toEqual([]);
  });
});
