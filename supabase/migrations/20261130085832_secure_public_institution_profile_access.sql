-- Expose only explicitly public institution profile fields to anonymous visitors.
-- Keep internal school records and manager profile fields behind authenticated RLS.

BEGIN;

CREATE OR REPLACE VIEW public.public_institution_profiles
WITH (security_barrier = true, security_invoker = false)
AS
SELECT
  s.id,
  s.name,
  s.slug,
  s.institution_type,
  s.status,
  s.motto,
  s.description,
  s.welcome_message,
  s.county,
  s.country,
  s.logo_path,
  s.banner_path,
  s.physical_address,
  s.contact_phone,
  s.contact_email,
  s.school_category,
  s.other_institution_type,
  s.region,
  s.id AS institution_id
FROM public.schools s
WHERE s.status = 'active';

-- Anonymous clients may use the filtered public profile view and published
-- content policies, but cannot read every column in the schools base table.
REVOKE ALL ON TABLE public.schools FROM anon, PUBLIC;
GRANT SELECT (id, status) ON TABLE public.schools TO anon;

-- The universal manager and Super Admin remain authenticated consumers of
-- the institutions compatibility view.
REVOKE ALL ON TABLE public.institutions FROM anon, PUBLIC;

GRANT SELECT ON TABLE public.public_institution_profiles TO anon, authenticated;

COMMIT;
