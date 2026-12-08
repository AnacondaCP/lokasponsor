# Operations Runbook

## Webhook backlog
1. Inspect Admin Console → Webhooks and Jobs.
2. Check `webhook_events.error`, `webhook_deliveries.last_error`, and cron execution.
3. Confirm `CRON_SECRET`, Scalev secret, outbound DNS and provider status.
4. Reprocess only after verifying idempotency by provider event ID and order ID.
5. Do not mark an event processed manually without reconciling the payment and subscription rows.

## Outgoing webhook failures
1. Check endpoint status, DNS resolution, TLS certificate and response code.
2. The worker rejects non-public IP addresses, does not follow redirects, signs `timestamp.body` with HMAC-SHA256, retries with exponential backoff, and disables an endpoint after repeated failures.
3. Rotate the endpoint secret if compromised. Create a new endpoint secret; the raw secret is only shown once.
4. Confirm receiver validates `X-LokaSponsor-Signature` and `X-LokaSponsor-Timestamp` and deduplicates event IDs.

## Job queue stalled
1. Inspect queued/running/dead jobs and `locked_at`.
2. Worker leases older than five minutes are made available again.
3. Check `CRON_SECRET` and Vercel Cron history.
4. Retry only idempotent job types. Dead-letter items require manual review.

## Incorrect user suspension / mass action
1. Stop further admin actions and preserve audit log IDs.
2. A super admin reviews target scope, reason, and control events.
3. Reactivate the user if appropriate; revoked sessions remain revoked and the user must log in again.
4. For bulk actions, verify each target and its partial result. No automatic undo is claimed.

## Admin account compromised
1. Disable the affected row in `admin_users` using a reviewed service-role operation.
2. Revoke its `admin_sessions` and Supabase Auth sessions.
3. Rotate credentials, inspect audit logs, and review any pending four-eyes requests.
4. Restore access only after TOTP is re-enrolled and the incident is documented.

## Realtime unavailable
- The user control listener polls `/api/control/events` every 30 seconds and resynchronizes on focus/reconnect.
- The database/profile status remains authoritative. Realtime notifications are not authorization.
- Verify `control_events` outbox and Supabase Realtime authorization before restarting subscriptions.

## Database/storage incident
1. Stop deployments and write-heavy maintenance.
2. Check Supabase health, connection saturation, storage quota and migration state.
3. Restore only into a separate project first. Verify row counts, RLS and object storage separately.
4. Follow the approved data-loss window and rollback plan.

## Email failures
- Check Resend API key, verified sender, SPF/DKIM/DMARC and provider status.
- `email.send` jobs retry; do not resend a batch manually until dedupe keys and delivery records are checked.

## Payment mismatch / orphan payment
- Compare Scalev event ID, order ID, amount (integer IDR), organization and plan metadata.
- The Scalev adapter currently uses a configurable mapping assumption. If provider payload differs, stop processing and update the adapter only after validating official documentation/sandbox payloads.
- Refund events must not downgrade a subscription if the refunded payment is not its `last_payment_id`.
