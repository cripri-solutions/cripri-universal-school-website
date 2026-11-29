# School content management

The CRIPRI platform already has a shared school-content model. The administrator portal must use that model and its existing school membership checks; it must not create a parallel content registry.

## Existing production data model

- `public.schools`: canonical school identity and active/pending/suspended state.
- `public.school_memberships`: verified user-to-school membership and role (`school_admin`, `institution_admin`, or `content_editor`).
- `public.school_content_items`: canonical school-owned announcements, events, vacancies, gallery items, live updates and live streams.
- `public.school_content_item_audit`: recovery and permanent-deletion audit history.
- `public.manage_institution_content_item`: authenticated RPC for moving content to Recovery, restoring as draft, and permanently deleting after confirmation.

All four tables are already present in the CRIPRI Platform Supabase project, with RLS enabled. The live content table currently contains 10 records and the audit table contains 4 records. The administrator portal must preserve those records and use the canonical tables.

## Administrator access and security

The portal signs in through Supabase Auth and discovers the signed-in user's active school memberships. RLS on `school_memberships`, `schools`, and `school_content_items` limits the portal to the caller's authorized school(s). School admins and institution admins can manage their own institution's content; content-editor permissions remain limited by the existing policies. Public visitors can read only published/scheduled content for active schools, subject to publication time.

Ordinary create/edit/publish/archive operations use the existing RLS-protected `school_content_items` table. Recovery, restore, and permanent deletion use the existing `manage_institution_content_item` RPC, which independently verifies the caller's active school-admin membership and writes audit history. Never place a service-role or secret key in browser code.

## Content lifecycle

- Draft: private content being prepared.
- Published: public on the active school's website.
- Scheduled: visible only after its publication time.
- Archived: withdrawn from current public display.
- Recovery: retained and hidden; can be restored as draft.
- Permanent deletion: only from Recovery and only after explicit confirmation. The audit record retains the content title and media path.

## Media and learner-photo safety

The current portal accepts HTTPS media URLs. It does not provide a managed upload workflow or retain evidence of consent. Do not publish identifiable learner photographs until the school has verified the required permission and CRIPRI has an approved evidence-retention process. Storage upload, access restrictions, file validation and consent evidence are separate outstanding work.

## Deployment status and validation

The administrator page is being aligned with the existing database model on the PR branch. This does not deploy the page, change DNS, apply a database migration, or deploy an Edge Function. The parallel `school_site_content` / `cripri_content_schools` / `cripri_content_admins` schema and its Edge Function are not the canonical CRIPRI model and must not be deployed.

Before merging or production use, verify:
1. A school administrator can sign in and sees only assigned active school workspaces.
2. A content editor sees only the permissions granted by existing RLS policies.
3. School A cannot read or change School B content.
4. Draft, publish, archive and scheduled-publication behavior is correct.
5. Recovery and restore return content to the expected states.
6. Permanent deletion requires Recovery status and explicit confirmation; the audit record remains.
7. Anonymous visitors see only published content from active schools.
8. Existing content records remain unchanged.
