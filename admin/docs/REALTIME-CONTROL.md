# Realtime Control

## Authority and delivery
- Database account/session status is authoritative.
- `control_events` is the durable outbox; admin writes update the target record and emit an event.
- User client listener consumes authorized events and falls back to polling every 30 seconds, tab focus and reconnect.
- Event handling must be idempotent by event ID. Realtime is a notification channel only.

## Current event handlers
- `user.suspended` / `session.revoked` / `user.force_logout`: server workspace context denies access; client returns to login.
- `user.reactivated`: requires a fresh login if old sessions were revoked.
- `subscription.changed`: client refetches billing/entitlement data.
- `flags.changed`: API enforcement is immediate on subsequent requests; the user client refreshes server data.
- `announcement.published` / `announcement.revoked`: dashboard banner refreshes from the targeted announcement API.
- `limits.changed`, `maintenance.*`, `force.refresh`: event names are reserved; full client-side effects and two-browser acceptance tests remain incomplete.

## Admin channel
The user control listener subscribes to `control_events` Postgres changes under RLS and polls every 30 seconds as fallback. Admin presence/activity stream, private admin channels, 2,000-user load test and p95 latency proof have not been completed. Admin operational pages currently query the database on page load.

## Recovery
On reconnect, poll using the last event ID. If an event is missed, server-side status checks still deny suspended or revoked sessions. Never trust client-supplied target IDs or event payloads as authorization.
