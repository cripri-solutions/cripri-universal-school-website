# CRIPRI Universal Institution Platform — 30 November 2026 reconciliation

**Supabase project:** CRIPRI Platform (`dudrolmymjwphwivrlko`)
**Repository branch:** `feature/universal-institution-manager`
**Production migration history:** 27 recorded migrations after this rollout
**Release state:** Database reconciliation applied; universal frontend PR remains unmerged

## Live migrations applied on 30 November

| Version | Migration | Result |
| --- | --- | --- |
| 20261130085659 | `reconcile_universal_institution_schema` | Applied |
| 20261130085832 | `secure_public_institution_profile_access` | Applied |
| 20261130090046 | `restore_legacy_public_school_profile_column_access` | Applied |
| 20261130090131 | `use_invoker_rls_for_public_institution_profiles` | Applied |

These migrations were applied to the existing CRIPRI Platform database. They did not create a new project, rewrite the earlier migration ledger, delete existing application or institution rows, or change subscription/payment records.

## Schema and workflow changes

- Added `other_institution_type` to applications and the five institution profile fields `school_category`, `other_institution_type`, `region`, `contact_person` and `contact_role` to the institution/school profile.
- Aligned application, institution and notification type constraints with the universal registration form, including `medical_facility`.
- Preserved applicant contact and location details when the application is approved.
- Changed approval ordering so the exact application-to-institution audit association is written before the status update fires the notification trigger.
- Added the notification send-claim timestamp and `sending` state.
- Enabled `facility_service` in the institution content type allowlist.

## Public profile and row-level security

The public page profile is served through `public.public_institution_profiles`, configured with `security_barrier=true` and `security_invoker=true`. It is filtered to active institutions and uses the caller's RLS permissions.

Anonymous users do not have table-wide SELECT access to `public.schools` or the internal `public.institutions` view. Column-level grants preserve the existing live school page and public content policies. The public institution view additionally receives the public-facing institution type, category, Other label and region fields. `contact_person` and `contact_role` remain unavailable to anonymous users.

The compatibility grants are deliberate: the currently deployed legacy school page still reads its existing public fields from `schools`. The feature branch's universal `school.html` has been updated to read from `public_institution_profiles`. The narrower legacy grants can be removed after the universal frontend is deployed and verified.

## Rollback-only verification

The following checks were performed without retaining test data:

1. As the `anon` role, the public profile view returned four active profiles.
2. As the `anon` role, the published institution content query returned ten visible records under its RLS policy.
3. A transaction-scoped registration test accepted both `medical_facility` and `other` with its required description; the transaction was rolled back.
4. A transaction-scoped approval test simulated an active platform reviewer, approved a test Medical Facility application, verified exact audit-to-institution association, checked that submitted profile fields were copied, and checked the generated approval notification. The transaction was rolled back.
5. No test application, institution, audit, notification or email was retained or sent.

## Notification function

The Supabase Edge Function `send-school-notification` was deployed as version 8. It now uses a deterministic Resend idempotency key, an atomic claim, stale-claim recovery and claim-owner finalization. JWT verification remains enabled. No test email was sent.

The Supabase Edge Function `school-admin-management` was deployed as version 6. It now accepts `institution_admin` alongside the legacy `school_admin` and `content_editor` roles, and sends invitations to the canonical `/school-website-manager.html` route. JWT verification remains enabled. The exact canonical redirect URL still needs confirmation in Supabase Auth's allowed redirect URL list before a real invitation is issued.

## Security advisor review

The Supabase security advisor no longer reports the `security_definer_view` error for `public_institution_profiles`.

Remaining findings include:
- Two legacy tables (`cripri_content_admins` and `cripri_content_schools`) have RLS enabled without direct policies. They have no direct `anon` or `authenticated` table grants; existing legacy functions access them through guarded security-definer paths.
- Two public security-definer helpers return boolean status only: `is_active_cripri_school` and `is_school_website_subscription_valid`. The latter is used by public website subscription gating.
- Authenticated security-definer functions remain advisor warnings. The relevant activation, membership, content-management, subscription and application-review functions were inspected: privileged mutations check the authenticated user, an active platform reviewer, or the user's matching institution membership as appropriate.
- Supabase Auth leaked-password protection is disabled. This is a remaining Auth configuration task; it was not changed by SQL.
- The health advisor returned no findings. Performance advisories remain for unindexed foreign keys, unused indexes and multiple permissive policies; they are separate optimization work.

The advisor warnings were not blindly cleared by revoking function execution because several are intentional parts of the authenticated workflow.

## GitHub validation and deployment boundary

GitHub Actions passed the Cloudflare Worker syntax/routing tests, notification idempotency tests, registration/database contract tests and inline JavaScript checks for the feature branch.

The universal frontend changes remain in Pull Request #5 and have not been merged into `main`. The current public school page remains compatible with the limited public-column grants. No Cloudflare Worker, DNS, custom domain, or Pages production route was changed.

No independent Supabase database backup/export or database restore test was performed as part of this reconciliation. The separate laptop backup workflow remains separate.
