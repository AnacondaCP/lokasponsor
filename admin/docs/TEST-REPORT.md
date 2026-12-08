# Test Report

## Current environment
- Dependencies could not be installed: `npm install --no-audit --no-fund` timed out repeatedly and `node_modules`/`package-lock.json` are absent.
- Supabase CLI, PostgreSQL client and Docker are unavailable in this execution environment.
- No real Supabase, Scalev, Resend, Upstash, Vercel or production credentials were supplied.

## Checks actually run
| Check | Result | Evidence |
|---|---|---|
| TypeScript/TSX syntax transpilation | PASS | Global TypeScript parser checked 202 `.ts`/`.tsx` files across source, tests, scripts and Storybook; 0 syntax diagnostics |
| `npm run lint:design` | PASS | Script completed with exit code 0 |
| ESLint | NOT RUN | Requires installed dependencies |
| TypeScript semantic typecheck | NOT RUN | Requires project dependencies/types |
| Vitest unit/integration/security/tenant | NOT RUN | Requires installed dependencies |
| Playwright E2E/visual/a11y | NOT RUN | Requires installed dependencies and browser binaries |
| Next production build | NOT RUN | Requires installed dependencies and production environment values |
| Supabase migrations/RLS | NOT RUN | No local Supabase CLI/Postgres/Docker available |
| Scalev webhook sandbox | NOT VERIFIED | No provider contract or credentials |
| Resend delivery | NOT VERIFIED | No API key or verified sender |
| Outgoing webhook delivery | NOT VERIFIED | Worker implemented; DNS, TLS and receiver interoperability not exercised |
| Backup/restore | NOT VERIFIED | Workflow authored; no database secret or restore environment |
| Lighthouse/load/p95 realtime | NOT RUN | No running deployment or browser test environment |

## Known limitations / manual verification
- Scalev signature header and event payload mapping are assumptions. Confirm exact official signature algorithm, event names, amount units and metadata fields in sandbox before enabling production billing.
- Rate limiting is implemented for Admin Console, public API keys, public Deal Room comments/approval, Scalev ingress, team invitations and account exports; auth and all workspace endpoints are not yet covered.
- Full four-eyes execution, impersonation read-only UI, announcement org/user targeting, maintenance-mode enforcement, feature-flag UI hiding, presence and all admin actions are incomplete. Server-side feature flags currently gate API keys, outgoing webhooks, Media Kits and Deal Rooms; announcement targeting currently supports all users or a plan.
- Account export and deletion-request capture exist; automatic deletion and admin review are incomplete. Full team role-change/removal, full document template visual QA, email template library and automated certificate legal review remain incomplete.
- Outgoing webhook retry and private-IP checks need integration tests; job lease recovery and cron schedule need live verification. Realtime control uses a Postgres Changes subscription plus 30-second polling fallback, but p95 latency has not been measured.
- The backup workflow stores encrypted GitHub artifacts for 30 days; it does not include Supabase Storage objects or offsite archival.

No claim of production readiness is made until all gates are run against real dependencies and external services.
