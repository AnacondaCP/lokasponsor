# Assumptions and Decisions

1. No pre-existing source-code repository was supplied; only a product brief and a showcase video were supplied. The UI therefore uses the brief's fallback design system, not extracted legacy tokens.
2. The supplied video is a visual reference, not a source repository. The current UI follows a clean blue SaaS direction with a denser workspace and distinct Admin Console shell.
3. Supabase is the system of record. Email uses Resend as the selected provider. Scalev integration remains disabled until the official webhook signature/payload contract is captured in `docs/vendor/` and verified.
4. The first archive provides a runnable Next.js product foundation and selected working vertical slices. It does not represent full production completion of every acceptance criterion in the exceptionally broad specification. Unimplemented or externally unverifiable items are listed in `docs/TEST-REPORT.md`.
5. All sample people, brands, payments, and activity shown in static screens are fictitious and illustrative; they are not connected production data.
6. User-requested delivery is a ZIP archive, superseding the brief's original no-ZIP preference.

## Additional implementation decisions (7 December 2026)
- **Scalev signature:** raw request body is verified with HMAC-SHA256 using `SCALEV_WEBHOOK_SECRET`; header defaults to `x-scalev-signature` and can be overridden with `SCALEV_SIGNATURE_HEADER`. This is a configurable adapter assumption, not a claim about Scalev's actual contract. Confirm official docs/sandbox before production.
- **Scalev payload mapping:** the adapter currently accepts common aliases for event ID/type, order ID, organization ID, plan code, amount and payment status. Amount is interpreted as integer IDR. Update the adapter only after observing signed sandbox payloads.
- **Email:** Resend is selected. Worker sends plain-text transactional email jobs. Full React Email template library, delivery events and bounce workflows are not complete.
- **Outgoing webhook secret:** a 32-byte key in `OUTGOING_WEBHOOK_SIGNING_SECRET` encrypts endpoint secrets with AES-256-GCM. The same key must be available to the cron worker. Rotating it requires re-encrypting stored endpoint secrets or recreating endpoints.
- **Deal Room approval:** external approval records name, email, timestamp, salted IP hash and SHA-256 document hash. It is not a certified electronic signature and must not be represented as one.
- **Public Deal Room IP:** `x-real-ip` is used for the salted IP hash; confirm the reverse proxy overwrites this header in production.
- **Backup:** GitHub Actions stores encrypted database schema/data SQL artifacts for 30 days. Supabase Storage objects and offsite archive are not covered yet.
- **Admin four-eyes:** schema/state model is present, but permanent delete, owner transfer, bulk and billing override execution remains unavailable until the full approval path is implemented and tested.
- **Rate limiting:** Postgres/Redis foundations are documented, but comprehensive distributed rate limiting is not enabled on all endpoints. Treat production abuse protection as incomplete.
- **No AI in product:** proposal content is deterministic, based on structured input and local copy variants. No LLM/chatbot is included in the product.
