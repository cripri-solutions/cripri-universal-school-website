# CRIPRI Universal Institution Website

The public entry point for the CRIPRI Universal Institution Website platform, maintained by CRIPRI Technologies.

## Public website

- Live landing page: https://cripri-solutions.github.io/cripri-universal-school-website/
- Institution application: https://cripri-solutions.github.io/cripri-universal-school-website/school-registration.html
- Source repository: https://github.com/cripri-solutions/cripri-universal-school-website

## Current implementation status

This repository contains a public static website, a Supabase-connected institution application form, and several interface previews. These parts have different levels of functionality and must not be presented as one fully completed production platform.

| Area | Current status |
|---|---|
| Public landing page | Published on GitHub Pages |
| Institution application form | Front-end form configured to insert institution applications into the CRIPRI Platform Supabase project's `public.school_applications` table |
| Application review / approval | Not confirmed as a live, secured workflow |
| Super Admin console | Preview/interface files exist; production workflow is not certified |
| Administrator invitation and account provisioning | Canonical-domain redirect deployed in Supabase Edge Function v18; end-to-end invitation, password setup and dashboard access still require live verification |
| School website content management | Preview/interface files exist; production workflow is not certified |
| School-by-school data isolation | Supabase policies are present in the baseline migration; production policy coverage and cross-school isolation still require tests |
| Subscription and payment processing | Not certified for production |

A successful GitHub Pages deployment confirms that the static site was published. It does not prove that Supabase submissions, approvals, invitations, permissions, billing or institution content management work correctly.

## Repository contents

- `index.html` — public platform landing page.
- `school-registration.html` — canonical institution application form; `register-institution.html` forwards here using the Supabase JavaScript client and the project's publishable key.
- `style.css` — shared responsive styles.
- `supabase/migrations/` — versioned baseline database schema and row-level security policies.
- `super-admin-dashboard.html` — canonical Super Admin workspace; `super-admin-preview.html` forwards to it. Retired preview routes forward to the relevant current page.
- `school-website-manager.html` and its token-preserving compatibility route `school-website.manager.html` — institution website/interface implementation files requiring end-to-end verification before production use.
- `docs/backend-security-plan.md` — current backend security boundaries and outstanding verification work.
- `firestore.rules` and `firebase.json` — legacy Firebase draft/configuration files; Supabase is the selected backend for this platform. Do not deploy these Firebase files as part of this release without a separate approved decision.

## Hosting and architecture

- Public static pages are hosted on GitHub Pages.
- Supabase is the selected shared backend for the CRIPRI platform.
- Cloudflare may be used for domain and school-site routing as the approved architecture is implemented and tested.
- Keep the existing CRIPRI Platform Supabase project. Do not create a replacement project or change unrelated CRIPRI applications.
- Do not enable paid infrastructure, upgrade billing plans, or introduce paid services without explicit approval.

## Permanent institution administrator onboarding rule

Every approved institution administrator invitation must use the canonical account-setup route on the CRIPRI domain: `https://criprisolutions.co.ke/admin-account-setup.html`. Do not generate new invitation or recovery links to the retired GitHub Pages setup route. The active `school-admin-management` Supabase Edge Function was updated to version 18 so both first-time invite links and recovery links use the canonical setup URL.

The required user journey is: approved active school → server-created invitation and institution membership → recipient verifies the invitation and creates a password → setup page forwards to the canonical school manager → manager verifies the signed-in user's institution membership and role → user edits only that institution's permitted content. Existing Auth users must retain their existing identity and password; when setup is still pending, send a secure recovery/setup link rather than creating a duplicate account.

The setup page and manager must preserve the invitation session, must never fall back to the public homepage after a valid invite, and must fail closed if the invitation, institution membership, school status or role cannot be verified. Do not claim this workflow is production-certified until a real test invitation is completed from email click through password creation, dashboard loading, content save/publish, sign-out and subsequent sign-in. Also verify the canonical URL is allowlisted in Supabase Auth URL configuration.

## Institution application data

The registration page currently attempts to insert institution and authorised-contact details into `public.school_applications` using the Supabase browser client. The publishable key is intended for browser use; database security must be enforced by row-level security.

Before treating application intake as production-ready, verify that the live table contains every field submitted by the form and that its RLS policy:
- permits only the intended pending application insert;
- prevents anonymous visitors from reading, changing, approving or deleting applications;
- rejects forged status/reviewer fields and invalid values;
- is protected against spam and automated abuse.

The checked-in initial migration is a baseline, not proof of the current live Supabase schema. In particular, compare the form payload with the deployed table columns before further live submissions. Never place a Supabase service-role key in browser code or this repository.

Do not submit passwords, student records, learner photographs, health information or other sensitive personal information through the public application form.

## Required production workflow

1. An institution submits an application.
2. The application is stored with a pending status and is visible only to authorised CRIPRI reviewers.
3. An authorised reviewer verifies the institution and records an approval or rejection through a trusted, audited process.
4. Only after approval does trusted server-side logic create or activate the school record.
5. A verified institution administrator is invited and assigned the correct institution membership and role.
6. The administrator can manage only that school's permitted public website content.
7. Subscription state and payment records are reconciled through a separately verified payment workflow.

Never allow a browser client to approve applications, create privileged memberships, assign roles, or activate schools by writing directly to protected tables.

## Release discipline

- Preserve the approved v1.0 architecture and existing project data.
- Make small, reviewable changes and test each workflow.
- Keep preview pages clearly labelled as previews.
- Verify database policies and cross-school isolation before onboarding real institutions.
- Do not claim production readiness until the complete registration-to-administrator workflow and security tests pass.

Built by CRIPRI Technologies.
