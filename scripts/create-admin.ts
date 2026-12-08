import { loadEnvConfig } from '@next/env';
import { createClient } from '@supabase/supabase-js';
import { getSupabaseKeyRole } from '../src/lib/supabase/key-role';

async function main(): Promise<void> {
  loadEnvConfig(process.cwd());

  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const serviceKey = process.env.SUPABASE_SECRET_KEY;
  const email = process.env.INITIAL_ADMIN_EMAIL?.trim().toLowerCase();

  if (!url || !serviceKey || !email) {
    process.stderr.write('NEXT_PUBLIC_SUPABASE_URL, SUPABASE_SECRET_KEY, and INITIAL_ADMIN_EMAIL are required.\n');
    process.exitCode = 1;
    return;
  }

  if (getSupabaseKeyRole(serviceKey) !== 'service_role') {
    process.stderr.write('SUPABASE_SECRET_KEY must be a server-only Supabase secret/service-role key.\n');
    process.exitCode = 1;
    return;
  }

  const supabase = createClient(url, serviceKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
  const { data, error } = await supabase.auth.admin.listUsers({ page: 1, perPage: 1000 });

  if (error) {
    process.stderr.write(`Unable to list users: ${error.message}\n`);
    process.exitCode = 1;
    return;
  }

  const user = data.users.find((candidate) => candidate.email?.toLowerCase() === email);
  if (!user) {
    process.stderr.write(`No Supabase Auth user found for ${email}. Create and verify the account first.\n`);
    process.exitCode = 1;
    return;
  }

  if (!user.email_confirmed_at) {
    process.stderr.write('The Supabase Auth account email must be verified before admin access can be granted.\n');
    process.exitCode = 1;
    return;
  }

  const { data: superAdmins, error: superAdminsError } = await supabase
    .from('admin_users')
    .select('user_id')
    .eq('admin_role', 'super_admin')
    .limit(1);

  if (superAdminsError) {
    process.stderr.write(`Unable to check existing super admins: ${superAdminsError.message}\n`);
    process.exitCode = 1;
    return;
  }

  if (superAdmins[0] && superAdmins[0].user_id !== user.id) {
    process.stderr.write('An initial super_admin already exists. Use the audited admin invitation workflow instead.\n');
    process.exitCode = 1;
    return;
  }

  const { data: existing, error: existingError } = await supabase
    .from('admin_users')
    .select('id,is_active')
    .eq('user_id', user.id)
    .maybeSingle();

  if (existingError) {
    process.stderr.write(`Unable to check the existing admin record: ${existingError.message}\n`);
    process.exitCode = 1;
    return;
  }

  if (existing) {
    process.stdout.write(`Admin record already exists for ${email} (active: ${existing.is_active}). No changes made.\n`);
    return;
  }

  const { error: profileError } = await supabase
    .from('profiles')
    .update({ platform_role: 'platform_admin' })
    .eq('user_id', user.id);

  if (profileError) {
    process.stderr.write(`Unable to update profile role: ${profileError.message}\n`);
    process.exitCode = 1;
    return;
  }

  const { error: insertError } = await supabase.from('admin_users').insert({
    user_id: user.id,
    admin_role: 'super_admin',
    is_active: true,
    require_2fa: true,
  });

  if (insertError) {
    process.stderr.write(`Unable to create admin record: ${insertError.message}\n`);
    process.exitCode = 1;
    return;
  }

  process.stdout.write(`Created initial super_admin for ${email}. TOTP enrollment is required before Admin Console access.\n`);
}

void main();
