# CRIPRI Platform — Live migration ledger snapshot

**Captured:** 2026-11-28  
**Supabase project:** `CRIPRI Platform` (`dudrolmymjwphwivrlko`)  
**Database:** PostgreSQL 17.11.0.011  
**Status:** Read-only metadata snapshot; not a migration backup or schema dump.

This file records the exact 22 migration version/name pairs returned by the live Supabase migration-list operation on 28 November 2026. It is intentionally separate from executable SQL migration files.

| # | Version | Live migration name |
|---:|---|---|
| 1 | 20261118092908 | allow_active_platform_reviewers_to_view_all_schools |
| 2 | 20261118150208 | add_domain_quotation_tracking |
| 3 | 20261119065553 | school_website_content_and_media |
| 4 | 20261119065603 | school_website_manager_access_grants |
| 5 | 20261119123610 | add_school_public_profile_fields |
| 6 | 20261122063221 | create_super_admin_payment_register |
| 7 | 20261122081508 | grant_platform_payment_register_access |
| 8 | 20261122112030 | enforce_confirmed_subscription_payment_before_activation |
| 9 | 20261122112330 | require_full_plan_amount_for_selected_activation_payment |
| 10 | 20261122113531 | add_authorized_30_day_demo_trial_activation |
| 11 | 20261122114504 | add_verified_subscription_renewal |
| 12 | 20261122114519 | prevent_demo_trial_from_being_renewed_as_paid_subscription |
| 13 | 20261122115015 | restrict_free_demo_trial_to_telwa_girls |
| 14 | 20261123051503 | enforce_public_school_website_subscription_access |
| 15 | 20261123080237 | school_approval_notifications |
| 16 | 20261123090236 | school_admin_management_audit |
| 17 | 20261123134619 | grant_school_profile_column_updates |
| 18 | 20261125145704 | extend_institution_types_for_universal_registration |
| 19 | 20261126081455 | align_institution_notifications_and_secure_subscription_rpc |
| 20 | 20261126081643 | revoke_direct_execution_of_subscription_trigger_functions |
| 21 | 20261126081812 | add_public_institution_profile_view |
| 22 | 20261126204617 | grant_public_union_application_submission |

## Source comparison result

The repository was checked across all 10 active branches. The `supabase/migrations/` directories contained:
- `main`: 1 SQL file.
- `feature/universal-institution-manager`: 10 SQL files.
- Other inspected branches: between 1 and 4 SQL files each.

No exact version/name migration filename corresponding to these 22 live records was found in any inspected branch migration directory. Exact expected-path GitHub commit-history checks also returned zero commits for all 22 filenames.

This is a source-recovery finding, not evidence of live database corruption. GitHub history search cannot rule out external archives, old local workstations, deleted inaccessible refs, or Supabase deployment artifacts.

## Required handling

- Treat the table above as a frozen metadata observation.
- Do not turn this list into executable migration SQL.
- Do not insert, delete, rename, fake, or rewrite live migration ledger rows.
- Do not replay these migrations against the existing production database.
- Recover original SQL only from a trusted source and verify its provenance.
- If original SQL cannot be recovered, create a separately labelled current-state schema snapshot; never represent that snapshot as historical migration source.

## Explicit non-actions

No schema or data was changed. No migration was applied. No backup was exported. No project was branched, restored, upgraded, or deployed.


## Read-only recheck — 30 November 2026

A fresh read-only query of the live Supabase migration ledger returned **23 applied records**. The additional row since the 28 November snapshot is:

| 23 | 20261129052032 | secure_public_institution_profiles_view_with_invoker_rls |

The feature branch's tracked migration directory still does not contain a source file with this live version/name. This addendum records the observed ledger metadata only; it does not reconstruct or fabricate the missing SQL.

The 30 November source-file review also confirmed that the live `school_applications` table has the existing `institution_type`, `school_category`, `region`, `contact_person` and `contact_role` fields, but not `other_institution_type`; the live `schools` table has `institution_type`, but does not yet have the additional institution profile fields defined in the feature migrations. These are release dependencies for the universal registration and approval workflow.

Local source archives were created on 30 November for the Android Studio projects and Universal School Website, but they are temporary copies on the same Windows SSD. They are **not** an independent Supabase database export or a tested database restore.

No live SQL, schema, data, Auth configuration, Edge Function, DNS, Worker route or production deployment was changed during this recheck.


## 30 November 2026 — production reconciliation and compatibility rollout

Following the read-only review, the following additive migrations were applied to the existing CRIPRI Platform Supabase project:

| Version | Migration | Purpose |
| --- | --- | --- |
| 20261130085659 | reconcile_universal_institution_schema | Add missing institution profile fields, align institution-type constraints, preserve application details during approval, write the review audit association before the status-triggered notification, add notification send-claim state, and enable facility/service content type |
| 20261130085832 | secure_public_institution_profile_access | Add a filtered security-barrier public institution profile view and remove anonymous table-wide access to the schools and institutions relations |
| 20261130090046 | restore_legacy_public_school_profile_column_access | Preserve compatibility with the currently deployed legacy public school page by granting anonymous access only to the public columns that page renders; internal registration fields remain ungranted |\n| 20261130090131 | use_invoker_rls_for_public_institution_profiles | Switch the filtered public profile view back to caller permissions and RLS, granting only the extra public display columns required by the universal page |

The public profile view now returns four active institution profiles to the anonymous role. Anonymous access to the schools base table is not table-wide: the role can read only the columns required by the currently deployed legacy school page and the `id`/`status` columns needed by published-content row policies. It cannot read `contact_person` or `contact_role` directly from the schools relation. `other_institution_type` is intentionally public because the institution website displays that public-facing label for institutions registered as Other.

A transaction-scoped anonymous registration smoke test accepted both `medical_facility` and `other` with its required description, then rolled back. No test application rows were retained.

The `send-school-notification` Edge Function was deployed as version 8 with deterministic Resend idempotency keys, atomic notification claiming, stale-claim recovery and claim-owner finalization. JWT verification remains enabled. No test email was sent.

The feature branch public website page now reads from `public_institution_profiles`; the legacy public school page continues to work with the restricted column grants above until the universal frontend release is deployed. The broader feature pull request remains unmerged. No Cloudflare Worker, DNS, custom domain, or Pages production route was changed.

The earlier 28 November non-action statements describe that earlier review and remain historical; the three migrations and Edge Function deployment above are the subsequent 30 November actions.


The Supabase security advisor was re-run after migration 20261130090131. The `security_definer_view` error for `public_institution_profiles` is cleared. The view now has both `security_barrier=true` and `security_invoker=true`, and anonymous access to it was smoke-tested under the `anon` role. Remaining advisor findings are existing warnings/information items for privileged functions, legacy RLS tables without policies, and Auth leaked-password protection; these require separate function-by-function and Auth configuration review.
