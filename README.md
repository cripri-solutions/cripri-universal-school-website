# CRIPRI Universal School Website

The public landing page for the CRIPRI Universal School Website platform, maintained by CRIPRI Technologies.

## Live preview

https://cripri-solutions.github.io/cripri-universal-school-website/

## What this repository currently contains

- `index.html` — CRIPRI platform landing page with a direct link to the live institution application form.
- `register-institution.html` — live multi-institution application form connected to the CRIPRI Platform Supabase project's `public.school_applications` table.
- `style.css` — responsive visual design shared by the public pages.
- `school-registration-preview.html` — demonstration of the proposed school application form; it is disabled and does not submit or store data.
- `portal-preview.html` — sample school administrator workspace; it has no login or database.
- `registration-review-preview.html` — fictional sample of CRIPRI's manual application review process; it is not a live staff console.
- `script.js` — reusable settings-driven school homepage script retained as a starter for future individual school sites.
- `firestore.rules` and `firebase.json` — an initial security-rules draft and Firebase configuration; not deployed.
- `docs/backend-security-plan.md` — proposed backend structure and security boundaries.

## Current hosting

The public static pages are hosted on GitHub Pages. Firebase is not currently connected. No existing CRIPRI Firebase project is used or modified.

## Important functionality boundary

This is currently a public website and set of interface previews. It does **not** yet:
- collect or transmit school applications;
- create school accounts or administrator logins automatically;
- approve or reject applications;
- generate school IDs;
- save or publish school content from a dashboard;
- publish school content from a dashboard;

Do not enter passwords, student information or confidential information into the application form. The registration form collects institution and authorised-contact details only. Review/dashboard pages may still contain illustrative preview content.

## Planned school onboarding

1. An institution submits an application through `register-institution.html`.
2. The application is stored as `PENDING_REVIEW`.
3. CRIPRI verifies the school and its authorised representative.
4. An authorised CRIPRI reviewer records approval or rejection.
5. Only after approval does a trusted process create the school identity and provision administrator access.

No school should be automatically activated simply because it submits an application.

## Hosting and cost approach

- Keep public static website hosting on GitHub Pages.
- The CRIPRI Platform Supabase project currently stores institution applications; retain the existing project and its row-level security policies.
- Do not enable billing, upgrade to Blaze, enable Cloud Build or deploy paid services without explicit approval.
- Secure role assignment and school activation must not be implemented in untrusted browser code. Any backend design must be tested before real applications are accepted.

## Individual school websites

The `script.js` and existing school-page styling provide a starting point for future individual school websites. Each school site should use its own approved public content and approved photographs. Do not publish identifiable learner photographs without the school's appropriate permissions and consent.

Built by CRIPRI Technologies.
