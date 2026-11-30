-- Keep the currently deployed legacy public school page working until its
-- frontend switches to public_institution_profiles. Grant only the columns
-- that page renders; internal profile fields remain unavailable to anon.
GRANT SELECT (
  id, name, slug, status, motto, description, welcome_message,
  physical_address, county, country, contact_phone, contact_email,
  logo_path, banner_path
) ON TABLE public.schools TO anon;
