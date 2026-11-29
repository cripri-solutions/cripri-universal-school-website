# Live Supabase operational and permission recheck

**Date:** 29 November 2026  
**Scope:** Read-only checks against the live CRIPRI Platform project.  
**No production changes:** No SQL, grants, policies, triggers, Edge Functions, or records were changed.

## Project health and recent logs

- Supabase project status: `ACTIVE_HEALTHY`.
- PostgreSQL version: 17.11.
- Unified logs showed 121 pgbouncer, 49 edge, 21 postgres, 14 realtime, 14 storage, 7 PostgREST, and 6 Supavisor entries in the inspected 24-hour window.
- A filtered query for HTTP 400/500 responses in edge, PostgREST, Postgres, and function-edge log sources returned no rows.
- This is a point-in-time operational check, not a guarantee that every application path is healthy; the current public registration and manager flows still require browser end-to-end testing.

## RLS tables with no policies — privilege context

The only public base tables found with RLS enabled and zero policies remain:

- `public.cripri_content_admins`
- `public.cripri_content_schools`

Their live table ACLs contain privileges only for `postgres` and `service_role`; neither `anon` nor `authenticated` has direct table privileges. The missing policies therefore do not expose those tables to ordinary browser roles. Do not add client policies just to clear the advisor finding. The legacy SECURITY DEFINER functions are the controlled access path and must be reviewed before any change.

## SECURITY DEFINER execution grants

The current public-schema catalog check identified two SECURITY DEFINER functions executable by `anon`:

- `public.is_active_cripri_school(uuid)`
- `public.is_school_website_subscription_valid(uuid)`

Both are stable, read-only boolean checks. The first returns whether a supplied legacy CRIPRI school ID is active and is used by the public-content access path. The second checks whether a school's latest subscription is active/trial and unexpired; the public `school.html` path calls it. Preserve anonymous execution unless the public site is deliberately redesigned and tested.

The other application SECURITY DEFINER functions inspected are executable by `authenticated` (and the owner), not `anon`. Their authorization checks and RLS dependencies must be preserved. The advisor warning is a prompt for review, not a reason to revoke all EXECUTE privileges.

## Approval/notification trigger dependency — release-critical

The live table `public.school_applications` has an AFTER UPDATE OF status trigger:

`trg_school_review_notification → public.create_school_review_notification()`

The deployed review function currently updates application status before inserting its review-audit association. The existing trigger therefore fires before the exact application-to-institution audit association is written. Its current implementation searches for a school by matching institution name/type and selecting the latest creation time, which is ambiguous when duplicate names exist.

The proposed migration `20261126130000_exact_review_notification_institution.sql` changes the notification trigger to require the exact `application_review_audit` association. It must be deployed in the same controlled release as the replacement `review_school_application` function, which inserts the audit association before updating status. Applying only one side can break approvals or mis-associate notifications.

This is a release gate and should be tested transactionally in an isolated database with:
1. Two institutions having the same name and type.
2. Approval of each application.
3. Rejection of an application.
4. Confirmation that each notification carries the exact application ID and institution ID.
5. A forced trigger failure to confirm the approval/audit operation rolls back atomically.

## Registration ACL

Live table ACL for `public.school_applications` currently gives:
- `anon`: INSERT only.
- `authenticated`: SELECT and INSERT.
- `service_role` and owner: elevated operational privileges.

This is consistent with the intended public application submission pattern at the table-privilege level; row policies and column grants still govern the effective behavior. Do not broaden anonymous SELECT or UPDATE.

## Disposition

- No live permission changes are recommended solely to clear the two no-policy advisor findings.
- Preserve the two anonymous read/check functions.
- Treat the approval function + notification trigger migration pair as one atomic release.
- Keep universal institution schema changes blocked until the restorable backup requirement is met.
- Keep production registration, Worker, Edge Function and website deployments unchanged until end-to-end release gates pass.
