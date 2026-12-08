# Deployment — LokaSponsor

## Runtime
- Node.js 22.
- Next.js App Router on Vercel (Node runtime for PDF, cron, webhook and service-role routes).
- Supabase Postgres/Auth/Storage/Realtime.
- `vercel.json` schedules `/api/cron/worker` every minute. Vercel sends `Authorization: Bearer <CRON_SECRET>`.

## Setup
1. Create a Supabase project and configure Auth email confirmation, redirect URLs, MFA/TOTP, database and storage.
2. Copy `.env.example` to `.env.local`. Fill all required values; never commit the file.
3. Run `npm install`.
4. Run `npx supabase link --project-ref <project-ref>` and `npx supabase db push` to apply migrations in order.
5. Review storage policies and verify the private buckets `documents`, `branding`, `exports`, and `media` created by migration 0003 and their organization-path policies before allowing uploads.
6. Create and verify the first user, then run `npm run create-admin` with `INITIAL_ADMIN_EMAIL` set. The first platform admin must enroll TOTP before `/admin` is accessible.
7. Deploy to Vercel, configure the same environment variables, set the production domain, and verify cron execution.
8. Configure Scalev signature header/secret after validating the actual provider contract. Configure Resend sender and DNS (SPF, DKIM, DMARC).

## Required production variables
`NEXT_PUBLIC_APP_URL`, `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, `CRON_SECRET` (at least 32 characters), `OUTGOING_WEBHOOK_SIGNING_SECRET` (32-byte hex), `BACKUP_ENCRYPTION_KEY` (32-byte hex), and `IP_HASH_SALT`.

## Provider variables
- Scalev: `SCALEV_WEBHOOK_SECRET`, optional `SCALEV_SIGNATURE_HEADER` (defaults to `x-scalev-signature`), API key and checkout URLs.
- Email: `RESEND_API_KEY`, `EMAIL_FROM` using a verified sender.
- Redis: `UPSTASH_REDIS_REST_URL`, `UPSTASH_REDIS_REST_TOKEN`; database fallback is not a replacement for a distributed rate limiter.
- Optional: `SENTRY_DSN`, `NEXT_PUBLIC_ANALYTICS_ID`.

`npm run check:env:production` validates required values and key formats. It does not prove that credentials are valid or that a provider accepts requests.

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
- TOTP enrollment for every platform admin.
- Storage bucket policies and upload size/type restrictions.
- Scalev signature, event names, payload mapping, retries, refunds and duplicate delivery against provider sandbox.
- Resend domain authentication and bounce handling.
- Cron worker, outgoing webhook DNS pinning, backup decrypt/restore and Vercel security headers.
- Lighthouse, production load, realtime latency and provider outage drills.
