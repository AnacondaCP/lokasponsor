# Coding Standards

## TypeScript
Enable `strict`, `noUncheckedIndexedAccess`, `noImplicitOverride` and `exactOptionalPropertyTypes`. Avoid `any`; if unavoidable, isolate it with an explanation. No unexplained `@ts-ignore` or `@ts-expect-error`.

## File and symbol naming
- Folders/files: kebab-case.
- React components: PascalCase.
- Hooks: `useXxx`.
- Services: `xxx.service.ts`.
- Repositories: `xxx.repository.ts`.
- Schemas: `xxx.schema.ts`.
- Tests: `xxx.test.ts`.
- DB tables/columns: plural snake_case tables and snake_case columns.
- Constants: UPPER_SNAKE_CASE.
- Domain events: `domain.action`.
- Migrations: `NNNN_topic.sql`.
- Commits: Conventional Commits, e.g. `feat(pitching): send pitch`.

## Architecture boundaries
- UI → API/server action → service → repository → Supabase.
- Route handlers parse and validate, call the shared API wrapper, invoke one service and return the standard response.
- Services own business rules and remain HTTP-independent.
- Repositories are the only feature-level database access layer.
- Zod schemas are the source of truth for runtime validation and inferred types.
- Cross-feature imports use only the public `features/<name>/index.ts` entry point.

## Error handling
Use `AppError` with code, HTTP status, user-message key, details and cause. Only the API wrapper maps service errors to HTTP responses. Never swallow exceptions. Log structured safe context or rethrow with cause. Production responses do not expose stack traces or internal details.

## Transactions and idempotency
Use atomic SQL RPC/transactions for critical multi-table mutations. Apply optimistic concurrency to proposals and pitches. Mutations with duplicate side effects require an idempotency key or unique natural key. Do not await sequentially in loops when set-based or bounded parallel work is possible. External calls have explicit timeouts and bounded retries with backoff/jitter.

## Frontend
- Server Components by default; client components only for interaction.
- Do not fetch data in `useEffect` when server rendering or TanStack Query is appropriate.
- Centralize query keys and invalidate narrowly.
- Use RHF + Zod; inline validation, pending/disabled submit, double-submit prevention and safe autosave.
- Avoid duplicated derived state and prop drilling beyond two levels.
- Lazy-load heavy charts, editors and document engines.
- Sanitize untrusted rich content; no unsanitized `dangerouslySetInnerHTML`.

## SQL and Supabase
- Explicit select columns and cursor pagination.
- Index common WHERE/ORDER BY patterns.
- `SECURITY DEFINER` functions use empty search path and qualified names; revoke public grants and grant narrowly.
- Service-role client is server-only and imported only from its designated module.
- RLS is mandatory on every app table.

## Logging and secrets
Use structured Pino logs with request ID and relevant non-sensitive context. Redact password, token, authorization, email, secret and other PII. Secrets are environment-only; never put them in source, logs, browser bundles or test fixtures.

## File size guidance
Aim for components around 250 lines, services around 300 lines and route handlers around 80 lines. Split files by responsibility when they grow beyond these limits.

## Prohibited leftovers
No TODO/FIXME/placeholder stubs, empty implementations, misleading mocks, leftover `console.log`, Lorem ipsum, fake provider success or fabricated test results. Sample data belongs in explicitly labeled seed fixtures only.

## Self-review checklist
- [ ] RLS and authorization policy exist.
- [ ] Zod validation exists for every external input.
- [ ] Audit exists for sensitive actions.
- [ ] Entitlement/plan limit is enforced server-side.
- [ ] Loading, empty, error, access and limit states exist.
- [ ] Accessibility and responsive behavior checked.
- [ ] Unit/security tests added.
- [ ] API and product docs updated.
- [ ] UI strings use localization keys.
- [ ] Visual values use design tokens.
