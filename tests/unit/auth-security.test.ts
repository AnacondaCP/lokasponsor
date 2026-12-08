import { describe, expect, it } from 'vitest';
import { getSafeRedirectPath } from '@/lib/auth/redirect';
import { getSupabaseKeyRole } from '@/lib/supabase/key-role';

describe('authentication configuration safety', () => {
  it('accepts only same-origin path redirects', () => {
    expect(getSafeRedirectPath('/dashboard?tab=overview')).toBe('/dashboard?tab=overview');
    expect(getSafeRedirectPath('//attacker.example')).toBe('/dashboard');
    expect(getSafeRedirectPath('/\\attacker.example')).toBe('/dashboard');
    expect(getSafeRedirectPath('https://attacker.example')).toBe('/dashboard');
  });

  it('distinguishes publishable and server-only Supabase keys', () => {
    const jwt = (role: 'anon' | 'service_role') =>
      `header.${Buffer.from(JSON.stringify({ role })).toString('base64url')}.signature`;

    expect(getSupabaseKeyRole('sb_publishable_test')).toBe('anon');
    expect(getSupabaseKeyRole('sb_secret_test')).toBe('service_role');
    expect(getSupabaseKeyRole(jwt('anon'))).toBe('anon');
    expect(getSupabaseKeyRole(jwt('service_role'))).toBe('service_role');
    expect(getSupabaseKeyRole('not-a-supabase-key')).toBeNull();
  });
});
