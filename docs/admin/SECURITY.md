# Admin Security

- Admin routes require an active `admin_users` record.
- Admins with `require_2fa` must verify a TOTP factor (AAL2) before entering the console.
- Users enroll TOTP from Dashboard → Settings → Security by scanning the QR code in an authenticator app.
- Admin sessions retain the existing revocation, inactivity, and eight-hour maximum lifetime checks.
- Admin API operations run permission checks through `getAdminContext`.
- Admin mutations require an active server-side session and are rate-limited.
- `IP_HASH_SALT` must be configured as a private, stable random value for rate-limit key hashing.
- Support message sends write an audit event.
- Customer support APIs verify ownership against `auth.uid()`.

Before production, apply the support migration and test RLS with authenticated customer and admin sessions.
