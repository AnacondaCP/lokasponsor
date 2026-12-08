# LokaSponsor

**Sponsor lokal, deal nyata.** LokaSponsor is an Indonesian-language sponsorship workspace for generating deterministic proposals, discovering relevant brands, managing pitches, tracking deals, sharing media kits and collecting proposal feedback.

## Implemented product slices
- Next.js App Router, React 19, TypeScript strict, Tailwind and responsive user/Admin shells.
- Supabase Auth context, organization membership, tenant RLS migrations, session revocation checks and TOTP gate for platform admins.
- Deterministic proposal generator, atomic proposal creation/version updates, DOCX/PDF export and soft-delete/restore.
- Brand directory, CSV import, match scoring, shortlist, pitch creation, pipeline status machine and package calculator.
- Media Kit creation/public pages, private Deal Rooms, external comments, one-time approval record, document hash and verification certificate.
- Billing/usage views, Scalev raw-body HMAC adapter, idempotent event storage, payment/subscription reconciliation and invoice creation (provider mapping assumptions documented).
- Scoped API keys, public API v1, encrypted outgoing webhook secrets, HMAC delivery worker and cron job processing.
- Admin operational pages, feature-flag and announcement publishing, role/permission checks, user suspend/reactivate/force logout, audit trail and control-event polling fallback.
- CSV formula protection, Indonesian formatting, security headers, environment validation, CI workflows and runbooks.

## Local setup
1. Install Node.js 22 and npm.
2. Copy `.env.example` to `.env.local` and fill Supabase settings.
3. `npm install`
4. `npx supabase start`
5. `npx supabase db reset`
6. `npm run dev`

For first platform admin: create and verify a user, set `INITIAL_ADMIN_EMAIL`, then run `npm run create-admin`. Enroll TOTP before accessing `/admin`.

## Commands
- `npm run lint`
- `npm run lint:design`
- `npm run typecheck`
- `npm test`
- `npm run test:integration`
- `npm run test:security`
- `npm run test:tenant`
- `npm run test:e2e`
- `npm run test:a11y`
- `npm run test:visual`
- `npm run build` (production environment validation runs before build)
- `npm run storybook`

## Important release status
This archive has materially more than a starter UI, but it is **not certified production-ready**. Dependencies could not be installed in the current build environment, so semantic typecheck, lint, Vitest, Playwright, Next build and Supabase migration/RLS execution have not been verified. Scalev payload/signature mapping must be checked against official documentation and sandbox. Full admin four-eyes workflows, presence, complete team invitation, distributed rate limiting, data export/deletion, all document template QA and production provider drills remain incomplete.

Read `docs/TEST-REPORT.md`, `docs/ASSUMPTIONS.md`, `docs/DEPLOYMENT.md` and `PROGRESS.md` before deploying.
