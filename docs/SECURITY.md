# Security Model

- Supabase Auth identifies users; `memberships` and RLS enforce tenant access.
- Platform admin roles are stored separately in `admin_users`; every Admin Console request checks active admin status, TOTP assurance level AAL2, session age/idle timeout and a granular permission.
- Admin session records are separate from user session records and enforce 30-minute idle timeout/eight-hour absolute lifetime. They currently share the Supabase Auth cookie; the dedicated `__Host-` admin cookie/host isolation from the full brief is not implemented.
- `SUPABASE_SECRET_KEY` is server-only. Service-role access is confined to server modules and admin/API-key/cron services.
- Browser and SSR clients validate that their key is publishable/anon; server admin clients validate the separate service-role key. Auth redirects are restricted to same-origin paths, and auth cookies use `SameSite=Lax` plus `Secure` in production.
- Signup metadata is validated again by the database trigger. It atomically creates the profile, organization, owner membership, Free subscription, and Terms/Privacy consent records; authenticated users can read only their own consent rows and cannot insert or alter them.
- User-facing writes use validated server routes and security-definer functions with explicit membership/role checks. Direct browser writes to proposal/pitch/version/audit/session ledgers are revoked.
- Profile and organization updates use column-level grants to prevent mass assignment of platform role, account status, owner and plan cache.
- Admin actions are audited. Sensitive high-risk operations still require completion of the approval workflow before being exposed; the current UI intentionally does not expose permanent delete, owner transfer, bulk actions or manual billing override.
- API keys are generated once, stored as SHA-256 hashes, scoped, revocable and restricted to Business. Public API v1 currently exposes `/me`, proposals and read-only brand/pitch endpoints plus proposal creation when `proposals:write` is present.
- Outgoing webhook secrets are encrypted with AES-256-GCM at rest. Delivery uses HMAC-SHA256 and a DNS-resolved public IP pinned to the TLS request; redirects and private IP destinations are rejected.
- Scalev incoming webhook uses raw-body HMAC verification and provider event ID deduplication. The signature header and payload mapping are assumptions until checked against official Scalev documentation/sandbox.
- User-controlled text is rendered as text, not HTML. CSV exports must prefix formula-leading values.
- Security headers are applied in middleware. Admin responses use `Cache-Control: no-store` and frame restrictions.

## Remaining security verification
- Rate limiting is active for Admin Console (300/min, write actions 60/min), public API keys (60/min), public Deal Room comments/approval and Scalev ingress. Upstash REST is used when configured with a Postgres fixed-window fallback. Auth endpoints and all workspace APIs still need comprehensive endpoint-specific limits and abuse testing.
- Supabase integration tests are opt-in and require a disposable project plus explicit `SUPABASE_TEST_*` credentials. They exercise signup and related records, duplicate/invalid signup, login, reset token, session revocation, unauthenticated access, and cross-tenant RLS. They do not prove actual email delivery or a naturally expired access-token lifetime.
- Supabase Auth provider-side rate limits must be set in the Dashboard. Application-level rate limiting for Auth endpoints and mandatory CAPTCHA are not currently implemented.
- Upload malware/polyglot scanning, full CSRF/SSRF fuzzing, key rotation drills and all admin four-eyes flows require additional integration/security test runs.
- RLS migrations have not been executed against a live/local Supabase instance in this environment. Do not treat static policy review as proof of tenant isolation.
