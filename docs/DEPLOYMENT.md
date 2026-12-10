# Deployment — LokaSponsor

## Runtime
- Node.js 22.
- Next.js App Router on Vercel (Node runtime for PDF, cron, webhook and service-role routes).
- Supabase Postgres/Auth/Storage/Realtime.
- `vercel.json` schedules `/api/cron/worker` daily at 17:00 UTC (around midnight WIB). Vercel Hobby cron timing can vary by up to 59 minutes. Vercel sends `Authorization: Bearer <CRON_SECRET>`. Because this worker also processes queued jobs and webhook retries, Hobby's daily schedule can delay them by nearly a day; use a plan supporting per-minute cron for timely processing.

## Setup
1. Create/select the Supabase project. In **Project Settings → API Keys**, copy the Project URL, publishable key, and server-only secret key.
2. In **Authentication → URL Configuration**, set the local Site URL to `http://localhost:3000` and add `http://localhost:3000/auth/callback` to Redirect URLs. Add the production origin and `https://<production-host>/auth/callback` before deploying. Keep the Site URL set to the production origin in the production project.
3. In **Authentication → Providers → Email**, enable sign-ups and email confirmation. Verify the confirmation and password-reset templates lead to the callback URL. Configure custom SMTP under the project's Auth email settings before relying on delivery outside provider limits; use a verified sender and SPF/DKIM.
   Set the Auth password minimum to at least 10 characters and require letters and numbers, matching the registration and reset forms. Review the provider-side signup/email/token rate limits in the Auth dashboard.
4. Copy `.env.example` to `.env.local`. Set `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY`, and `NEXT_PUBLIC_APP_URL`. Put the `sb_secret_...` key in `SUPABASE_SECRET_KEY` only; do not prefix it with `NEXT_PUBLIC_`, commit it, or send it to the browser. `.env.local` is gitignored.
5. Run `npm install`, `npm run check:env`, then `npm run dev`. The environment check validates key roles and does not print their values.
6. Link the CLI to the intended project and apply the root application's migrations in order: `npx supabase link --project-ref <project-ref>` then `npx supabase db push`. The root migration history includes development/security logs and login telemetry in `0027`; migrations `0022` and `0023` handle signup consent and existing Auth-user backfill. Migration `0023` does not fabricate consent. The `admin` directory has a separate migration history; do not apply both histories to the same database without reviewing their order and contents.
7. Verify RLS with two separate test users before using real tenant data. Review storage policies and verify private buckets `documents`, `branding`, `exports`, and `media` before enabling uploads.
8. For opt-in integration tests, use a **disposable Supabase test project**, set `RUN_SUPABASE_INTEGRATION_TESTS=1`, `SUPABASE_TEST_URL`, `SUPABASE_TEST_PUBLISHABLE_KEY`, and `SUPABASE_TEST_SECRET_KEY` in the test shell, then run `npm run test:integration`. The suite creates and deletes only its uniquely named test accounts; it requires migration 0022 and service-role access. Never point it at production.
9. Register and verify the first user, then set `INITIAL_ADMIN_EMAIL` in `.env.local` and run `npm run create-admin`. The bootstrap script loads `.env.local`, requires a verified Auth email, and refuses to replace an existing `super_admin`. The first platform admin must enroll TOTP before `/admin` is accessible.
10. For the Admin Console development log, add GitHub repository Actions secrets named `SUPABASE_URL` and `SUPABASE_SECRET_KEY`; use the project URL and server-only Supabase secret key. The `development-log.yml` workflow runs on pushes to `main`, backfills reachable Git history idempotently, and records future commits and changed file paths. Without these secrets, sync is skipped with a workflow warning. Use commit prefixes `feat:`, `fix:`, `security:`, `remove:`, or `error:` to classify entries; other commits are recorded as Dev update.
11. Configure the Vercel production project as described below, set the production URL/redirects, and verify cron execution. Keep Scalev and Resend disabled until their provider contracts, credentials, sender, and DNS have been verified.

## Required production variables
`NEXT_PUBLIC_APP_URL`, `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY`, `SUPABASE_SECRET_KEY`, `CRON_SECRET` (at least 32 characters), `OUTGOING_WEBHOOK_SIGNING_SECRET` (32-byte hex), `BACKUP_ENCRYPTION_KEY` (32-byte hex), and `IP_HASH_SALT`.

## Provider variables
- Scalev: `SCALEV_WEBHOOK_SECRET`, optional `SCALEV_SIGNATURE_HEADER` (defaults to `x-scalev-signature`), API key and checkout URLs.
- Email: `RESEND_API_KEY`, `EMAIL_FROM` using a verified sender.
- Redis: `UPSTASH_REDIS_REST_URL`, `UPSTASH_REDIS_REST_TOKEN`; database fallback is not a replacement for a distributed rate limiter.
- Optional: `SENTRY_DSN`, `NEXT_PUBLIC_ANALYTICS_ID`.

`npm run check:env:production` validates required values and key formats. It does not prove that credentials are valid or that a provider accepts requests.

## Development and security logs
The `/admin/dev-logs` page is restricted to platform admins; only `super_admin` can add entries or create the next `v0.x` release. The v0.1/v0.2 entries are explicitly marked as reconstructed because the repository has no release tags and older release chronology cannot be verified.

Password login goes through the server route so failed attempts and successful sessions can be recorded. Repeated failures (five or more in ten minutes for a matching IP or account fingerprint) create a high-severity event; a successful login from a new IP/device fingerprint creates a review event. IP, device, and account fingerprints are HMAC-hashed with `IP_HASH_SALT`; raw passwords, email addresses, IPs, and user-agent strings are not stored in these events. This is audit telemetry, not a substitute for Supabase Auth rate limits or MFA. Development and security logs are append-only and are not automatically purged; set a retention policy before using them for long-term production monitoring.

## Vercel setup
1. Import `AnacondaCP/lokasponsor` from GitHub and set **Root Directory** to `.` (the repository root, not `admin`). Use Node.js 22, `npm ci` for installation, and `npm run build` for the build command.
2. In **Project → Settings → Environment Variables**, add the required production variables listed above and select **Production**. Do not paste secret values into chat, source files, or Git. Generate distinct random values locally for `CRON_SECRET`, `OUTGOING_WEBHOOK_SIGNING_SECRET`, `BACKUP_ENCRYPTION_KEY`, and `IP_HASH_SALT`; the two hex keys must each be exactly 64 hexadecimal characters.
3. Set `NEXT_PUBLIC_APP_URL` to the project's HTTPS `*.vercel.app` domain (or your verified custom domain). Use the same origin for Supabase Auth **Site URL**, and add `https://<domain>/auth/callback` to the allowed redirect URLs.
4. Do not configure Scalev or Resend for the initial deployment. Leave their optional credentials unset; the production check warns that these integrations must remain disabled.
5. Keep Preview deployments disabled until a separate non-production Supabase project and its Preview-only environment variables are configured. Never expose production database credentials to untrusted preview branches. Do not put `SUPABASE_DB_URL` in Vercel; it is for the separate backup/migration workflow when explicitly needed.
6. After saving variables, deploy and confirm the build succeeds, the login/register pages load, and the scheduled `/api/cron/worker` invocation is authorized. On Hobby, verify the daily cron schedule and expect queued work/retries to wait until its next run. Changes to environment variables require a new deployment.

Supabase Auth has provider-side signup, email-send, and token-verification rate limits; review **Authentication → Rate Limits** and configure them for your expected traffic. Auth CAPTCHA is not wired into the current forms, so do not enable mandatory CAPTCHA until a compatible challenge token is integrated. Rate limiting for Auth is currently delegated to Supabase, not an application IP limiter. Project Dashboard URL, email, password, SMTP, and rate-limit settings are not changed by running the SQL migrations.

## Release gates
Run `npm run lint`, `npm run lint:design`, `npm run typecheck`, `npm test`, `npm run test:integration`, `npm run test:security`, `npm run test:tenant`, `npm run test:e2e`, `npm run test:a11y`, `npm run test:visual`, and `npm run build`. Run `npx supabase db reset` against a disposable local instance before production migration.

## Backup and restore
GitHub Actions creates encrypted schema/data SQL artifacts daily when `SUPABASE_DB_URL` and `BACKUP_ENCRYPTION_KEY` secrets are configured. Artifacts are retained for 30 days. This workflow does not back up Storage objects or provide offsite retention. Download the encrypted artifact, decrypt with the same key, inspect SQL, restore into a separate Supabase project first, validate row counts and RLS, then switch traffic only after manual approval. Never test restore against production.

## Rollback
1. Roll back the Vercel deployment to the previous immutable build.
2. Do not automatically reverse destructive database migrations. Apply a forward-fix migration unless a reviewed restore plan is approved.
3. Disable the affected integration through a feature flag or provider credential rotation.
4. Reconcile payments/webhook deliveries and verify user sessions and control events after recovery.

## Manual go-live checks
- Supabase email templates and redirect URLs.
- Authentication email confirmation, provider-side rate limits, and SMTP delivery to a controlled test inbox.
- Registration with distinct test accounts; confirm the profile, organization, owner membership, Free subscription, and two consent records appear only after migration 0022 is applied.
- TOTP enrollment for every platform admin.
- Storage bucket policies and upload size/type restrictions.
- Scalev signature, event names, payload mapping, retries, refunds and duplicate delivery against provider sandbox.
- Resend domain authentication and bounce handling.
- Cron worker, outgoing webhook DNS pinning, backup decrypt/restore and Vercel security headers.
- Lighthouse, production load, realtime latency and provider outage drills.
