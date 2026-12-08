# API Reference

All authenticated workspace routes use the current Supabase user, active organization membership and RLS. Admin routes use `/api/admin/*`, `getAdminContext(permission)` and the platform-admin permission map. Public v1 uses bearer API keys and scopes.

## Workspace API
| Method | Route | Purpose |
|---|---|---|
| GET/POST | `/api/proposals` | List proposals / create deterministic proposal and first version atomically |
| GET/PATCH/DELETE | `/api/proposals/[id]` | Read, optimistic version update, move to trash |
| GET | `/api/proposals/[id]/export` | DOCX export |
| GET | `/api/proposals/[id]/pdf` | PDF export |
| GET/POST | `/api/brands` | List and create organization brands |
| POST | `/api/brands/import` | Import up to 100 validated CSV rows |
| POST | `/api/brands/shortlist` | Save a brand/subject match |
| GET/POST | `/api/pitches` | List and create pitch |
| PATCH | `/api/pitches/[id]/status` | Move pitch through allowed status transitions with optimistic version |
| POST | `/api/pitches/[id]/send` | Send a pitch email through Resend and mark it sent after provider acceptance |
| GET/POST | `/api/tasks` | List and create tasks |
| GET | `/api/search?q=` | Tenant-scoped proposal/brand/pitch search |
| GET/PATCH | `/api/notifications` | List notifications / mark selected IDs read |
| GET/POST | `/api/media-kits` | List and create Media Kits |
| GET | `/api/public/media-kits/[slug]` | Public Media Kit JSON |
| GET/POST | `/api/deal-rooms` | List/create private Deal Rooms |
| POST | `/api/deal-rooms/[id]/revoke` | Revoke a private room link |
| GET | `/api/public/rooms/[token]` | Read a valid public Deal Room |
| POST | `/api/public/rooms/[token]/comments` | Add an external review comment |
| POST | `/api/public/rooms/[token]/approve` | Record one-time approval and document hash |
| GET | `/api/public/rooms/[token]/certificate` | Download approval certificate PDF |
| GET | `/api/trash` | List unexpired trash items |
| POST | `/api/trash/restore` | Restore a supported proposal item |
| GET | `/api/billing` | Current plan, usage and configured limits |
| GET/PATCH | `/api/organization` | Read/update organization profile |
| PATCH | `/api/account/profile` | Update allowed profile fields |
| GET/POST/DELETE | `/api/org/api-keys` and `/api/org/api-keys/[id]` | Manage scoped API keys |
| GET/POST/DELETE | `/api/org/webhooks` and `/api/org/webhooks/[id]` | Manage outgoing webhook endpoints |
| GET | `/api/referrals` | Retrieve/create an organization referral code |
| GET/POST | `/api/invitations` | List/create organization member invitations |
| DELETE | `/api/invitations/[id]` | Revoke a pending invitation |
| POST | `/api/invitations/accept` | Accept an email-matched invitation while authenticated |
| GET | `/api/features` | Return effective feature flags for the current workspace/user |
| GET | `/api/announcements` | List active announcements targeted to the current user |
| POST | `/api/announcements/[id]/dismiss` | Dismiss a dismissible announcement |

## Public API v1
Send `Authorization: Bearer ls_live_...`.
- `GET /api/v1/me` — requires `proposals:read`.
- `GET /api/v1/proposals` — requires `proposals:read`.
- `POST /api/v1/proposals` — requires `proposals:write`; body `{ "input": { ...proposal fields... } }`.
- `GET /api/v1/brands` — requires `brands:read`.
- `GET /api/v1/pitches` — requires `pitches:read`.

Keys are available to Business workspaces. Raw secrets are shown once; the database stores SHA-256 hashes. Rate limiting for public API keys is not yet fully implemented.

## Admin API
Admin namespace includes `/api/admin/flags`, `/api/admin/announcements`, `/api/admin/users`, user actions (`suspend`, `reactivate`, `force-logout`, `resend-verification`), stats, orgs, subscriptions, payments, webhooks, jobs, announcements, maintenance, flags, alerts, audit, admins and action requests. Each handler must require a permission and validate inputs server-side. Not every endpoint listed in the initial product brief has a complete mutation workflow yet; see `docs/admin/README.md` and `docs/TEST-REPORT.md`.

## Webhooks and worker
- `POST /api/webhooks/scalev` accepts raw JSON, verifies HMAC-SHA256 using `SCALEV_WEBHOOK_SECRET`, stores provider event IDs idempotently and queues `scalev.process_event`.
- `GET/POST /api/cron/worker` requires the Vercel cron bearer token or `x-cron-secret`. It processes outgoing webhook deliveries and supported background jobs.
- Scalev header and payload field mapping are configurable assumptions until verified against the official provider contract.

## Response envelope
Successful routes generally return `{ "data": ..., "error": null }`. Errors return `{ "error": { "code": "...", "message": "..." } }` with a relevant HTTP status. Validation errors may include Zod details.
