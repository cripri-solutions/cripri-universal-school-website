-- Use caller permissions and row-level security for public institution profiles.
-- Grant only the additional public display columns required by school.html.
BEGIN;
CREATE OR REPLACE VIEW public.public_institution_profiles
WITH (security_barrier = true, security_invoker = true)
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

GRANT SELECT (
  institution_type, school_category, other_institution_type, region
) ON TABLE public.schools TO anon;
COMMIT;
