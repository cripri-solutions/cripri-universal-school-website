# CRIPRI Universal School Website

The public landing page for the CRIPRI Universal School Website platform, maintained by CRIPRI Technologies.

## Live preview

https://cripri-solutions.github.io/cripri-universal-school-website/

## What this repository currently contains

- `index.html` — CRIPRI platform landing page and school onboarding overview.
- `style.css` — responsive visual design shared by public pages.
- `school-registration-preview.html` — demonstration of the proposed school application form.
- `portal-preview.html` — sample school administrator workspace.
- `admin-content.html` — Supabase Auth-connected school content administration portal, aligned with the existing CRIPRI school-content schema.
- `registration-review-preview.html` — illustrative manual application review interface, not a live staff console.
- `script.js` — reusable settings-driven school homepage starter.
- `docs/content-management-backend.md` — canonical content schema, roles, security boundaries and validation requirements.

## Hosting and backend

Public static pages are hosted on GitHub Pages. The administrator portal connects to the existing CRIPRI Platform Supabase project using its public publishable key. It relies on existing `schools`, `school_memberships`, `school_content_items`, and `school_content_item_audit` tables and their RLS policies.

Do not deploy the abandoned parallel `school_site_content` schema or `manage-site-content` Edge Function. Do not expose a Supabase service-role or secret key in browser code.

## Important functionality boundary

The preview registration and portal pages are not a substitute for the live CRIPRI platform. Do not enter real student information or confidential information into preview-only forms. The content portal must be deployed and tested before being used for production administration.

## School onboarding

1. A school submits an application through the approved secure form.
2. CRIPRI verifies the institution and authorised representative.
3. An authorised CRIPRI reviewer records approval or rejection.
4. A trusted process activates the school and provisions administrator membership.
5. School administrators manage only their own institution's public content.

A school must never be activated solely because it submits an application.

## Cost and security

- Keep public static hosting on GitHub Pages unless an approved architecture change is made.
- Use the existing Supabase project and review plan limits before deploying additional services.
- Do not upgrade plans, enable paid services, apply schema changes or deploy production changes without explicit approval.
- Keep all service-role and secret keys out of browser code and GitHub.

Built by CRIPRI Technologies.
