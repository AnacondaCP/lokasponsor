# Test Report

Updated: 8 December 2026 (Asia/Jakarta)

## Local verification

| Check | Result | Details |
|---|---|---|
| Dependency audit | PASS | `npm audit` reported 0 known vulnerabilities in the root and `admin` projects. This is not a full security assessment. |
| Lint | PASS | Root and `admin` completed with 0 errors; each reports 8 existing navigation warnings. |
| Typecheck | PASS | Strict TypeScript checks passed in both projects. |
| Unit tests | PASS | Root: 28 passed, 5 skipped. `admin`: 24 passed. |
| End-to-end tests | PASS | Root: 11/11. `admin`: 5/5, including 404 and accessibility checks. |
| Next.js build | PASS | `npx next build` completed for root and `admin`. |
| Storybook build | PASS | `npx storybook build` completed for root and `admin`. |
| Production build script | BLOCKED pending environment | `npm run build` runs the production environment precheck, which requires production-only variables. No placeholder secrets were used. |

## Not verified for production

- Live signup/login, email delivery, authenticated RLS behavior, and tenant isolation with disposable accounts.
- Vercel deployment, production domain redirects, cron execution, backup/restore, and provider workflows.
- Scalev and Resend remain disabled until their credentials and external integrations are configured.
- The project owner reported that the root Supabase migration history through `0026` is applied and verified in production; this local release preparation did not independently query that database. The `admin` migration history is separate and must not be mixed into the same database without review.

Passing dependency audits and automated tests do not certify the complete application as production-secure. Complete the deployment checks in [`DEPLOYMENT.md`](./DEPLOYMENT.md) before enabling production traffic or external integrations.
