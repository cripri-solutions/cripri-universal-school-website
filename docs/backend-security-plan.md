# CRIPRI Universal School Website — backend security and release plan

## Architecture decision

The approved platform architecture uses one central CRIPRI platform with a shared Supabase backend, strict per-school data isolation, independently managed school websites, GitHub as the source repository, and Cloudflare for domain and routing services where configured.

Preserve this architecture. Do not introduce a replacement Firebase backend or change unrelated CRIPRI applications. The repository's `firestore.rules` and `firebase.json` files are legacy draft material and are not the selected production backend for this platform.

## Current implementation boundary

- Public static pages are hosted on GitHub Pages.
- `register-institution.html` uses the Supabase browser client and a publishable key to submit to `public.school_applications`.
- The checked-in SQL migration is a baseline schema. It does not prove that the live Supabase project has the same columns or policies.
- Super Admin, review, invitation, school content management, routing and payment workflows must each be verified against the live backend before being called production-ready.
- A successful static-site deployment is not evidence that backend workflows or security controls pass.

## Data and access boundaries

### Institution applications

The public form may submit institution and authorised-contact information. Anonymous users must not be able to read, list, update, approve or delete application records. A public insert policy must constrain inserted rows to the pending state and prevent clients from supplying reviewer metadata or privileged fields.

The deployed `school_applications` table must be reconciled with the exact payload in `register-institution.html`. The form currently sends institution type, other institution type, school category, contact role, country, region, physical address, requested slug, message and pending status in addition to the core institution/contact fields. The baseline migration in this repository does not define every one of those columns. Confirm the live schema and apply a reviewed migration if necessary; do not assume a browser submission is valid merely because the form code exists.

### Schools

Only trusted CRIPRI server-side operations may create, activate, suspend or change school identity records. School IDs and slugs must be unique and immutable after assignment unless an authorised audited process explicitly permits a change.

Public visitors may read only approved public information for active schools. Private configuration and operational records must not be exposed through public queries.

### Memberships and roles

School membership and role assignment must be controlled by trusted server-side logic. Users must not be able to add themselves to a school, change their school ID, promote their role, or access another school's membership records.

Platform-level reviewer privileges must be separate from school administrator privileges. Invitation acceptance must verify the intended recipient and bind the resulting account to the correct school and role.

### School content

A signed-in school administrator or content editor may manage only the content belonging to their own active school, and only within the permissions assigned to that role. Public reads must expose only content explicitly marked as published for an active school.

### Sensitive information

This platform is for public institutional website content. Do not place student records, staff records, attendance, biometrics, health information, passwords or other sensitive records in public website tables or storage buckets. Any future handling of such data requires a separate approved design and security review.

## Required Supabase controls

1. Enable row-level security on every table exposed through the Data API.
2. Revoke broad default grants and grant only the minimum required operations.
3. Keep the service-role key exclusively in trusted server-side secrets. Never place it in HTML, JavaScript, GitHub, or a public build.
4. Restrict application inserts to the intended pending state; deny public reads and updates.
5. Protect school creation, application decisions, membership provisioning, role changes and suspension behind trusted server-side functions.
6. Add audit records for reviewer decisions, invitations, membership changes and school status changes.
7. Validate and rate-limit public submissions; add duplicate handling and abuse protection.
8. Apply storage policies so each school can manage only its own approved assets.
9. Test cross-school access attempts for both reads and writes.

## Production verification checklist

- [ ] Compare every registration form payload field with the live `school_applications` schema.
- [ ] Confirm anonymous submission works only for valid pending applications.
- [ ] Confirm anonymous users cannot read or alter applications.
- [ ] Confirm only authorised Super Admins can review and decide applications.
- [ ] Confirm approval creates/activates the correct school exactly once.
- [ ] Confirm invitation delivery, acceptance, password setup and login end to end.
- [ ] Confirm membership and role assignment cannot be forged by a browser client.
- [ ] Confirm School A cannot read or modify School B's content, membership or private records.
- [ ] Confirm unpublished content is not publicly visible.
- [ ] Confirm suspended schools and revoked users lose access.
- [ ] Confirm payment status cannot be self-declared by a school administrator.
- [ ] Confirm public pages and all redirects work on mobile devices.

## Cost and change control

Retain the existing Supabase project and current approved hosting approach. Do not enable paid infrastructure, upgrade billing, or add paid services without explicit approval. Do not run destructive schema changes or delete legacy files during cleanup without confirming their references and deployment impact.

## Release rule

The platform is not production-certified until the complete institution-application → Super Admin review → school activation → administrator invitation → school login → isolated content-management flow passes on the live environment, with security tests and audit evidence. Until then, label incomplete interfaces as previews and describe the application form accurately as connected but subject to live schema/RLS verification.
