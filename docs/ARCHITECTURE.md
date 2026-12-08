# Architecture

## Product boundaries
LokaSponsor is a multi-tenant SaaS for event organizers, creators and communities to prepare sponsorship proposals, identify relevant brands, send and track pitches, manage a sales pipeline, collaborate, and close deals. The Admin Console is a separate privileged control plane.

## Technology decisions
- Next.js App Router with React Server Components by default.
- TypeScript strict mode with `noUncheckedIndexedAccess`, `noImplicitOverride` and `exactOptionalPropertyTypes`.
- Tailwind CSS, shadcn/ui, lucide-react, cmdk and Storybook.
- TanStack Query for server-state caching; Zustand only for local UI state.
- React Hook Form + Zod for forms and shared validation.
- Supabase Postgres, Auth, RLS, Realtime and Storage.
- Scalev billing adapter; Resend + React Email for transactional email.
- PostgreSQL-backed jobs using `FOR UPDATE SKIP LOCKED`.
- Vitest, Playwright, axe-core, MSW and CI quality gates.

## Dependency direction
`UI → API route/server action → feature service → feature repository → Supabase`

- UI never issues privileged database queries.
- Route handlers parse/validate requests, apply shared auth/authorization/rate-limit/error handling, invoke one service, and format the response.
- Services contain business rules and do not depend on HTTP.
- Repositories are the only feature-level database query boundary.
- Feature internals are imported only through that feature's public `index.ts`.
- Shared libraries must not import feature modules.

## Runtime surfaces
1. **Marketing:** public, cacheable pages, SEO metadata and template previews.
2. **Authentication:** session lifecycle, MFA, consent and organization bootstrap.
3. **Workspace:** tenant-scoped user experience; all reads/writes authorized by both application policy and RLS.
4. **Public share surfaces:** media kits, tracking endpoints and deal rooms. Public tokens are high entropy, hashed at rest, expiring/revocable, rate-limited and never grant direct table access.
5. **Admin control plane:** separate layout, guard, API wrapper, session policy, permissions, audit and private realtime channel namespace. Impersonation is server-enforced read-only.
6. **Workers:** claim bounded jobs atomically, execute idempotent handlers, retry with bounded exponential backoff and dead-letter exhausted jobs.

## Request lifecycle
`request → request ID → origin/CSRF checks → session/API-key/public-token auth → org/admin context → authorization → rate limit → Zod validation → service → repository/RPC → audit/outbox → response`

Public endpoints use an explicit public-token policy and never infer authorization from an untrusted organization ID. Admin requests use `withAdminApi()` and require active admin identity, MFA and step-up where applicable.

## Data and concurrency
- PostgreSQL is authoritative; money is integer IDR and timestamps are UTC.
- Cross-table critical mutations use SQL RPC/transaction boundaries.
- Proposal/pitch edits use optimistic versions; stale writes return a conflict.
- Mutations with duplicate side effects use idempotency keys or unique natural keys.
- Realtime updates TanStack Query caches; it is not a second source of truth.
- Reconnect triggers resynchronization; control events use durable outbox plus authorized polling fallback.

## External integrations
- Scalev: isolated adapter, raw-body signature verification only after official contract is documented, event dedupe, replay protection and atomic payment application.
- Resend: queued transactional email with provider timeout, bounded retries and delivery status tracking.
- Upstash Redis: rate-limit/cache acceleration with PostgreSQL fallback where safe.
- External logos/URLs: SSRF protections, timeouts, redirect limits and response-size limits.

## Reliability and security
- Tenant tables have RLS enabled and forced where sensitive; tenant isolation tests enumerate schema tables.
- Service-role credentials are server-only and never shipped to browser bundles.
- Audit log is append-only; sensitive actions emit audit and durable control/activity events.
- Jobs, webhooks and document exports are idempotent.
- Logs are structured and redact credentials and PII.
- Backups are encrypted, checksummed and restore-tested; untested backup claims are prohibited.

## Deployment topology
Target: Vercel application + Supabase project, optional Upstash Redis, Resend and Scalev. Cron triggers the worker endpoint with a secret. Deployment is not considered complete until environment validation, migration, storage policies, webhook registration, DNS/email authentication, cron and health checks pass.
