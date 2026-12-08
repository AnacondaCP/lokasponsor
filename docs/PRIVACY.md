# Privacy and Data Handling

- Tenant data is isolated by organization membership and RLS.
- Registration stores the Terms of Service and Privacy Policy version accepted by the user, with a database timestamp; users can read only their own consent records.
- Admin user email is masked by default in list views; raw PII access requires a server-side permission path.
- User sessions store a SHA-256 hash of the Supabase session ID, timestamps and limited device metadata; raw access tokens are never stored.
- Deal Room approval stores approver name/email, timestamp, SHA-256 document hash and salted IP hash. This is a simple electronic approval record, not a certified electronic signature.
- Deal Room comments are retained with the room until its retention/deletion policy is applied.
- Trash retention defaults to 30 days; the worker purges expired proposal records.
- Control event outbox retention is intended to be seven days; automated purge still needs verification.
- User presence should remain transient and aggregated. Full presence tracking is not enabled.
- Account JSON export is available for profile, memberships, sessions, notifications, privacy requests and recent activity. Deletion requests are recorded for review with a 30-day scheduled date; automatic deletion, data minimization across all dependent records and admin review workflow are not yet complete. Organization owners must transfer ownership or close active organizations before requesting deletion.
