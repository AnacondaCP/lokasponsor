# Support Database

Apply `supabase/migrations/0024_support_center.sql` before enabling support in production.
`0025_admin_email_verification.sql` was applied during an earlier email-MFA attempt; the current admin MFA flow uses Supabase Auth TOTP and does not read that table.

The migration creates support conversations, messages, tickets, indexes, RLS policies, service-role grants, and Realtime publication entries. Customer policies restrict rows to the authenticated owner. Administrative operations use server routes with the service-role client and explicit admin permission checks.
