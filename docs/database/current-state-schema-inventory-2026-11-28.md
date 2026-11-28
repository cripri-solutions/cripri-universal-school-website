# CRIPRI Platform — Current-state schema inventory

**Captured:** 2026-11-28  
**Supabase project:** `CRIPRI Platform` (`dudrolmymjwphwivrlko`)  
**Database:** PostgreSQL 17.11.0.011  
**Project status at capture:** ACTIVE_HEALTHY  
**Capture method:** Read-only catalog queries and Supabase advisors.

> This is a current-state metadata inventory, not an executable schema dump, not a data backup, and not a reconstruction of historical migration SQL. It contains no row-level business data or secrets. Do not replay it as a migration.

## 1. Object counts

| Object | Count |
|---|---:|
| Public relations | 24 |
| Base tables | 20 |
| Views | 4 |
| Columns across relations/views | 283 |
| Public functions | 25 |
| RLS policies | 42 |
| Non-internal triggers | 7 |
| Constraints | 128 |
| Indexes | 43 |

## 2. Public relations and RLS

All 20 base tables below have RLS enabled. RLS is not applicable to the views.

| Relation | Type | RLS |
|---|---|---|
| application_review_audit | table | enabled |
| cripri_content_admins | table | enabled |
| cripri_content_schools | table | enabled |
| institution_content_items | view | — |
| institution_memberships | view | — |
| institutions | view | — |
| platform_notifications | table | enabled |
| platform_payments | table | enabled |
| platform_reviewers | table | enabled |
| platform_settings | table | enabled |
| public_institution_profiles | view | — |
| school_admin_audit | table | enabled |
| school_applications | table | enabled |
| school_content | table | enabled |
| school_content_audit | table | enabled |
| school_content_item_audit | table | enabled |
| school_content_items | table | enabled |
| school_domain_onboarding | table | enabled |
| school_domain_onboarding_audit | table | enabled |
| school_memberships | table | enabled |
| school_site_content | table | enabled |
| school_subscriptions | table | enabled |
| schools | table | enabled |
| website_subscription_plans | table | enabled |

## 3. Important table columns

The following is a selected key-table inventory. The complete 283-column catalog was queried at capture time; this document deliberately records the most relevant release and recovery tables rather than pretending to be a byte-for-byte schema export.

### school_applications
`id uuid NOT NULL`, `school_name text NOT NULL`, `contact_person text NOT NULL`, `contact_email text NOT NULL`, `contact_phone text`, `requested_slug text NOT NULL`, `message text`, `status text NOT NULL`, `reviewed_at timestamptz`, `created_at timestamptz NOT NULL`, `school_category text`, `country text`, `region text`, `physical_address text`, `contact_role text`, `reviewed_by uuid`, `review_reason text`, `institution_type text NOT NULL`.

**Absent at capture:** `other_institution_type`.

### schools
`id uuid NOT NULL`, `name text NOT NULL`, `slug text NOT NULL`, `motto text`, `status text NOT NULL`, `created_at timestamptz NOT NULL`, `updated_at timestamptz NOT NULL`, `description text`, `welcome_message text`, `physical_address text`, `county text`, `country text NOT NULL`, `contact_phone text`, `contact_email text`, `logo_path text`, `banner_path text`, `institution_type text NOT NULL`.

**Absent at capture:** `school_category`, `other_institution_type`, `region`, `contact_person`, `contact_role`.

### application_review_audit
`id uuid NOT NULL`, `application_id uuid NOT NULL`, `school_id uuid`, `reviewer_id uuid NOT NULL`, `decision text NOT NULL`, `reason text`, `created_at timestamptz NOT NULL`.

### platform_notifications
`id uuid NOT NULL`, `application_id uuid`, `school_id uuid`, `event_type text NOT NULL`, `title text NOT NULL`, `message text NOT NULL`, `recipient_email text`, `email_status text NOT NULL`, `resend_message_id text`, `email_error text`, `created_at timestamptz NOT NULL`, `sent_at timestamptz`, `read_at timestamptz`, `institution_type text NOT NULL`.

### school_memberships
`id uuid NOT NULL`, `school_id uuid NOT NULL`, `user_id uuid NOT NULL`, `role text NOT NULL`, `created_at timestamptz NOT NULL`.

### school_content_items
`id uuid NOT NULL`, `school_id uuid NOT NULL`, `content_type text NOT NULL`, `title text NOT NULL`, `summary text`, `body text`, `venue text`, `event_start_at timestamptz`, `event_end_at timestamptz`, `application_deadline date`, `application_email text`, `application_url text`, `media_path text`, `video_url text`, `status text NOT NULL`, `publish_at timestamptz`, `metadata jsonb NOT NULL`, `created_by uuid`, `updated_by uuid`, `created_at timestamptz NOT NULL`, `updated_at timestamptz NOT NULL`.

### school_subscriptions
`id uuid NOT NULL`, `school_id uuid NOT NULL`, `plan_id uuid`, `status text NOT NULL`, `starts_at timestamptz`, `ends_at timestamptz`, `next_renewal_at timestamptz`, `includes_cripri_subdomain boolean NOT NULL`, `custom_domain text`, `custom_domain_addon boolean NOT NULL`, `additional_hosting_addon boolean NOT NULL`, `admin_notes text`, `created_by uuid`, `updated_by uuid`, `created_at timestamptz NOT NULL`, `updated_at timestamptz NOT NULL`.

### school_domain_onboarding
Contains institution/domain association, registrar and preferred-domain details, quotation and cost fields, purchase authorisation/consent, registration and expiry dates, DNS/website status, onboarding stage, administrative notes, actor IDs and timestamps. Full field list is available in the live `information_schema.columns` catalog at the capture timestamp.

## 4. View definitions and security modes

| View | Source / projection | View options |
|---|---|---|
| institution_content_items | `school_content_items`, renames `id` to `content_id` and `school_id` to `institution_id`; exposes content, scheduling, media, metadata and audit actor/timestamp columns | `security_invoker=true` |
| institution_memberships | `school_memberships`, renames `id` to `membership_id` and `school_id` to `institution_id` | `security_invoker=true` |
| institutions | `schools`, renames `id` to `institution_id`; exposes name, slug, type, status, motto, description, welcome message, address, county/country, contact phone/email, logo/banner and timestamps | `security_invoker=true` |
| public_institution_profiles | active rows from `schools`; exposes id, name, slug, type, status, motto, description, welcome message, county/country and logo/banner | `security_barrier=true`; no `security_invoker=true` |

**Security finding:** Supabase Security Advisor flags `public.public_institution_profiles` as a SECURITY DEFINER view. This must be reviewed carefully against the public-site contract and base-table RLS before changing it. No view was modified.

## 5. RLS policy distribution

| Table | Policies |
|---|---:|
| application_review_audit | 2 |
| platform_notifications | 2 |
| platform_payments | 1 |
| platform_reviewers | 1 |
| platform_settings | 3 |
| school_admin_audit | 1 |
| school_applications | 3 |
| school_content | 7 |
| school_content_audit | 1 |
| school_content_item_audit | 1 |
| school_content_items | 6 |
| school_domain_onboarding | 3 |
| school_domain_onboarding_audit | 1 |
| school_memberships | 2 |
| school_site_content | 2 |
| school_subscriptions | 1 |
| schools | 4 |
| website_subscription_plans | 1 |

Supabase Security Advisor reports two RLS-enabled tables with no policies: `cripri_content_admins` and `cripri_content_schools`. This is an INFO finding; access behaviour should be reviewed before adding policies. Do not infer that a table is exploitable solely from this lint.

## 6. Non-internal triggers

| Table | Trigger | Timing / event | Function |
|---|---|---|---|
| school_applications | trg_school_review_notification | AFTER UPDATE OF status | create_school_review_notification() |
| school_content | school_content_set_updated_at | BEFORE UPDATE | set_updated_at() |
| school_content_items | school_content_items_set_audit | BEFORE INSERT OR UPDATE | set_school_content_item_audit() |
| school_domain_onboarding | trg_school_domain_onboarding_audit | AFTER INSERT OR UPDATE | audit_school_domain_onboarding_change() |
| school_domain_onboarding | trg_school_domain_onboarding_updated_at | BEFORE UPDATE | set_school_domain_onboarding_updated_at() |
| school_subscriptions | trg_enforce_school_subscription_payment | BEFORE INSERT OR UPDATE | enforce_school_subscription_payment() |
| schools | schools_set_updated_at | BEFORE UPDATE | set_updated_at() |

## 7. Public function inventory and SECURITY DEFINER review

The live catalog contains 25 public functions. 21 are marked SECURITY DEFINER; 4 are not. Function signatures and security metadata were inspected. Full function bodies should be captured separately if an executable, restorable DDL package is ever prepared.

Security-sensitive functions include:
- `review_school_application(uuid,text,text)`
- `create_school_review_notification()`
- `enforce_school_subscription_payment()`
- `activate_school_subscription(uuid,uuid)`
- `renew_school_subscription(uuid,uuid)`
- `activate_school_demo_trial(uuid,integer)`
- `manage_institution_content_item(uuid,text,boolean)`
- `manage_school_content_item(uuid,text,boolean)`
- `manage_school_site_content(uuid,text,jsonb)`
- `is_school_website_subscription_valid(uuid)`
- `is_active_cripri_school(uuid)`

Supabase Security Advisor observed:
- 2 SECURITY DEFINER functions executable by `anon`: `is_active_cripri_school(uuid)` and `is_school_website_subscription_valid(uuid)`.
- 19 SECURITY DEFINER functions executable by `authenticated`.
- Leaked-password protection is disabled.

These are review findings, not blanket instructions to revoke execution. In particular, the public website currently calls `is_school_website_subscription_valid(uuid)`; preserve that behaviour unless a tested replacement is implemented. Review each function's caller inventory, authorization checks, and exact grants before any change.

## 8. Performance advisor observations

- 22 unindexed foreign keys (INFO).
- 7 indexes currently reported unused (INFO).
- 9 cases of multiple permissive RLS policies (WARN).

These are performance/maintainability observations. Do not drop indexes based only on current usage counters or combine policies without regression testing.

## 9. Recovery and release limitations

This inventory does not contain:
- Table row data, Auth users, identities or provider settings.
- Storage object bytes.
- Edge Function deployment bundles, environment secrets or runtime settings.
- Cloudflare Worker configuration, DNS records, certificates or secrets.
- Full grants/ACLs, sequence state, extension configuration, publication membership or all dependency metadata.
- A tested restore result.

It is therefore **not a backup** and cannot restore the project. It is a structured catalog observation that helps plan a future proper logical export and compare the live database against source-controlled migration files.

## 10. Explicit non-actions

All queries were read-only catalog inspection and Supabase advisor calls. No DDL, DML, grants, policy changes, function changes, migration application, migration-ledger edit, branch creation, project upgrade, backup export or deployment was performed.
