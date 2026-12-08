# Database Design

## Principles
- Supabase Postgres is the source of truth.
- All schema changes are numbered migrations; no manual production schema edits.
- Tenant-owned rows carry `organization_id` and a supporting index.
- RLS is enabled on every application table and forced on sensitive tables.
- Money uses integer rupiah (`bigint`); timestamps use `timestamptz`.
- Tables use UUID primary keys, explicit foreign keys and deliberate delete behavior.
- Soft-deleted workspace data is retained in Trash for 30 days before permanent purge.
- Database types are generated from the migrated schema and checked in CI.

## Domain map

| Domain | Main tables | Purpose |
|---|---|---|
| Identity | `profiles`, `organizations`, `memberships`, `invitations`, `consent_records` | User profile, tenant, roles, invitation lifecycle, and versioned signup consent |
| Billing | `plans`, `subscriptions`, `payments`, `invoices`, `webhook_events`, `usage_counters` | Entitlements, payment lifecycle and invoices |
| Sponsorship | `brands`, `brand_shortlists`, `subjects`, `templates`, `proposals`, `proposal_versions`, `sponsorship_packages`, `pitches`, `pitch_events` | Proposal and pitch lifecycle |
| Sharing/documents | `media_kits`, `media_kit_views`, `deal_rooms`, `deal_room_comments`, `deal_room_approvals`, `documents` | Public/private sharing and generated documents |
| Collaboration | `comments`, `tasks`, `activity_feed`, `notifications`, `notification_preferences`, `saved_views` | Team workflow and personalization |
| Platform | `api_keys`, `outgoing_webhooks`, `outgoing_webhook_deliveries`, `referrals`, `changelog_entries`, `user_changelog_reads`, `jobs`, `audit_logs`, `rate_limits`, `feature_flags`, `data_export_requests`, `consents`, `mfa_recovery_codes`, `account_deletion_requests` | Platform operations and compliance workflows |
| Admin control | `admin_users`, admin sessions/action requests, `control_events`, alert/announcement/maintenance records | Isolated admin operations and durable user-control events; exact schema to be finalized in numbered migrations |

The supplied product brief is the detailed column-level source of truth for the first domain tables. Each migration must include indexes, constraints, RLS policies and rollback notes. The Admin Console addendum extends the schema; its exact entity list must be reconciled before its migration phase.

## Tenant authorization
- `is_member(org)` checks active profile and membership for `auth.uid()`.
- `has_role(org, roles)` checks membership role.
- `is_platform_admin()` is separate from tenant membership.
- SELECT is tenant-scoped and normally excludes soft-deleted rows.
- INSERT/UPDATE policies enforce allowed roles and immutable `organization_id`.
- DELETE is restricted to owner/admin or owner-scoped rules as specified by the RBAC matrix.
- Admin tables are closed to normal user roles; admin APIs use server-side authorization.
- Public media-kit/deal-room/tracking access is mediated by server endpoints; underlying tables are not opened to `anon`.

## Atomic database operations
The following must be SQL RPC/transactional operations, not multiple independent client writes:
- `apply_payment`
- `move_pitch`
- `accept_invitation`
- `increment_usage`
- `next_invoice_number`
- `claim_jobs`
- Admin action + audit + durable control-event/outbox writes

SECURITY DEFINER functions must set an empty `search_path`, schema-qualify every object, revoke default public access and grant only required roles.

## Required integrity controls
- Unique membership `(organization_id, user_id)` and exactly one owner per organization.
- Pending invitation uniqueness per organization/email.
- Unique provider/event ID for webhook idempotency.
- Unique invoice number and usage counter `(organization_id, metric, period)`.
- Unique proposal version and deal-room approval per room.
- Unique job dedupe key where provided.
- Audit logs reject UPDATE and DELETE.
- Prevent organization ownership/tenant reassignment through ordinary updates.

## Indexing and query safety
Use explicit selected columns; avoid `select *` in hot paths. Index common tenant filters and sort keys such as `(organization_id, status, updated_at desc)`, pitch pipeline ordering and follow-up due dates. Add GIN indexes for tag/niche arrays and full-text search. Paginate all lists with cursor pagination and a maximum page size of 100. Record `EXPLAIN` evidence for expensive queries.

## Seed data
Only fictitious records labeled `[SAMPLE]` are permitted. No real brand contact, email, phone or personal data may appear in seeds. Admin identity is provisioned by a controlled environment-backed script, never by seed SQL.

## Verification
- Migration from empty database and idempotent migration checks.
- RLS matrix tests for every role and table.
- Cross-tenant SELECT/INSERT/UPDATE/DELETE tests.
- Storage path and MIME/size policy tests.
- Realtime authorization tests.
- Generated TypeScript DB types checked against migrations.

## Migration inventory
- `0001_core_schema.sql`: core auth/profile/org/plan/subscription/brand/proposal/pitch/admin tables and baseline RLS.
- `0002_operations.sql`: operational RPCs, job claims, usage counters and pitch status movement.
- `0003_tenant_policies_storage.sql`: tenant policies and private storage policies.
- `0004_security_and_feature_policies.sql`: tighter write policies and admin/session foundations.
- `0005_complete_domain_tables.sql`: payments, invoices, webhooks, media kits, deal rooms, API keys, outgoing webhooks, trash, notifications, referrals and control tables.
- `0006_atomic_proposal_and_schema.sql`: schema completion and atomic proposal creation/versioning.
- `0007_session_control.sql`: stable Supabase session identity tracking and server-side revocation checks.
- `0008_trash_transactions.sql`: atomic soft-delete and restore functions.
- `0009_referral_policy.sql`: one pending referral code per organization.
- `0010_api_key_proposals.sql`: atomic proposal creation through scoped public API keys.
- `0011_outgoing_webhook_delivery.sql`: audit-to-webhook outbox, delivery leases and status event mapping.
- `0012_deal_room_collaboration.sql`: external room comments/access logs and one-time approval record.
- `0013_privilege_hardening.sql`: column grants, controlled write functions and browser privilege reductions.
- `0014_worker_leases.sql`: stale job/webhook lease recovery and job completion function.
- `0015_scalev_reconciliation.sql`: subscription link to the last payment for refund reconciliation.

Migrations have not been executed in this environment. Run `npx supabase db reset` locally and verify every policy/function against at least two organizations and multiple role types before deployment.

- `0016_rate_limiting.sql`: fixed-window Postgres fallback and restricted consume RPC for API/admin/public rate limits.
- `0017_invitation_acceptance.sql`: one-time email-matched invitation acceptance RPC.

- `0019_uniqueness_guards.sql`: partial unique indexes for global/org flags, pending invitations and active privacy requests, plus announcement time-window constraints.

- `0020_control_realtime_rls.sql`: user/org/global RLS read policy for control events and Supabase Realtime publication registration.

- `0021_active_membership_guards.sql`: ensure all role checks require active profiles and harden proposal/pitch/deal-room RPCs against suspended or soft-deleted records.
- `0022_signup_consents.sql`: validate required signup metadata and atomically create profile, organization, owner membership, Free subscription, and Terms/Privacy consent records; consent reads are limited to the owning user.
- `0023_backfill_existing_auth_users.sql`: repair missing profile/workspace/Free subscription rows for Auth users created before migrations were applied; backfill only consent flags already explicitly present in user metadata.
