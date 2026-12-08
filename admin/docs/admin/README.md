# Admin Console

The Admin Console is a separate route group at `/admin` with its own shell, permission checks, API namespace and service-role repository layer. It is not an extension of the organization dashboard.

## Roles
| Role | Access summary |
|---|---|
| `super_admin` | Full platform access, admin management and system controls |
| `admin` | Users, organizations, subscriptions, payments, webhooks, jobs, announcements, flags, alerts and audit read |
| `support` | Read users/orgs, force logout, resend verification, read-only impersonation capability, internal notes |
| `finance` | Payments, orphan claims, subscriptions and audit read |
| `analyst` | Read-only users/orgs/subscriptions/payments and audit export |

The canonical permission map is `src/config/admin-permissions.ts`. APIs call `getAdminContext(permission)` and must not rely on the UI for authorization.

## Session and approval controls
- AAL2/TOTP is mandatory when `admin_users.require_2fa` is true.
- Admin idle timeout is 30 minutes; absolute lifetime is eight hours.
- Admin sessions are tracked in `admin_sessions` and can be revoked independently.
- High-risk four-eyes approval is modeled in `admin_action_requests`, but permanent delete, owner transfer, bulk actions and high-value billing overrides are not exposed until the approval execution path and tests are complete.

## Available operational screens
Overview, users, organizations, subscriptions, payments, inbound webhooks, jobs, activity, alerts, announcements, feature flags, audit logs, admins and system checks. Read pages query current database rows; metrics that are not instrumented are explicitly omitted.

## User control
Admin suspend/reactivate/force logout requires an internal reason, writes an audit record, updates server-side status/session records and emits `control_events`. The user app checks account/session status on every server workspace context. The listener polls as a fallback; it does not grant authorization.

## Not yet complete
Admin detail drawer tabs, bulk actions, four-eyes execution UI, step-up for each risky mutation, read-only impersonation UI, announcements editor/target preview, feature-flag mutation UI, full live presence and alert rule editor. The corresponding data model and parts of the service layer exist, but these features are not marked complete.
