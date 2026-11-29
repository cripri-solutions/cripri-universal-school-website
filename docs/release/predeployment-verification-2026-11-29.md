# CRIPRI Universal Institution Website — Pre-deployment verification

**Reviewed:** 29 November 2026  
**Branch:** `modern-platform-cleanup-2026-11-28`  
**Status:** Source validation passed; production release remains gated.

## Completed in this branch

- Replaced the legacy institution host router with the hardened implementation from the validated platform branch.
- Added routing/security tests for institution roots, static assets, reserved hosts, unsupported methods, upstream failures, and encoded path traversal.
- Added a GitHub Actions workflow to validate Worker syntax, Worker routing/security tests, and the universal registration form contract.
- Updated the canonical registration form to support school, college, university, TVET, training centre, hospital/health facility, faith organisations, NGOs, companies, associations, cooperatives, government, unions, and Other institutions.
- Added the conditional Other institution description field and client-side length validation.
- Kept the homepage's canonical registration and manager links.

## Verification

The latest GitHub Actions run completed successfully:

- Run: https://github.com/cripri-solutions/cripri-universal-school-website/actions/runs/46288268018
- Worker syntax validation: passed.
- Worker routing/security tests: passed.
- Universal institution registration contract: passed.

The successful Cloudflare Pages branch preview recorded in the PR discussion is:
https://modern-platform-cleanup-2026.cripri-universal-school-website.pages.dev/

This preview result does not certify the production domain, Worker route, DNS, or the production Pages origin.

## Live database compatibility gate

Read-only inspection of the live Supabase project on 29 November 2026 found:

- `school_applications.institution_type` currently excludes `hospital`.
- `schools.institution_type` currently excludes `hospital`.
- `platform_notifications.institution_type` currently excludes `hospital`.
- `school_applications.other_institution_type` is not yet present.
- The current live schema therefore does not yet support every option exposed by the universal registration form.

**Do not publish the new registration form to production or accept hospital/Other applications until the matching reviewed schema migrations have been applied and verified.** Those migrations remain blocked by the separately approved manual backup and restore gate.

No production SQL, records, Edge Functions, Cloudflare Worker, DNS, or Pages deployment was changed by this work.

## Remaining release gates

1. Complete the manual database backup and test restore.
2. Apply the reviewed universal-institution schema and approval/notification migrations in a controlled release.
3. Verify Supabase Auth allowed redirect URLs for the canonical manager URL.
4. Verify the production Cloudflare Pages origin, Worker deployment, wildcard route, DNS, and SSL.
5. Test registration, approval, invitation, profile updates, content publishing, media handling, and isolation between at least two institutions.
6. Reconcile the open pull requests against the latest `main` commits before merge.
