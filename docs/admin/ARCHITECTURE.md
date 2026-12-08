# LokaSponsor Admin Architecture

The admin console is a protected route inside the existing Next.js App Router application. It uses shared Supabase authentication, service-role server clients, the existing RBAC permissions table, and the existing audit log.

## Routes

- `/admin` executive overview
- `/admin/support` live support inbox
- `/admin/support/tickets` ticket management
- `/admin/users`, `/admin/organizations`, `/admin/subscriptions`, `/admin/payments`
- `/admin/announcements`, `/admin/flags`, `/admin/jobs`, `/admin/webhooks`
- `/admin/audit`, `/admin/admins`, `/admin/system`, `/admin/activity`, `/admin/alerts`

## Support integration

The support module adds `support_conversations`, `support_messages`, and `support_tickets` tables. User Dashboard uses `/api/support/*`; admins use `/api/admin/support/*`. Realtime subscriptions listen for support message inserts.
