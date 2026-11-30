-- Prevent application data from exceeding the destination institution profile
-- constraints. This keeps a valid public application approvable without a
-- later INSERT failure in public.schools.
ALTER TABLE public.school_applications
  ADD CONSTRAINT school_applications_country_length_check
    CHECK (country IS NULL OR (char_length(country) BETWEEN 2 AND 100 AND char_length(btrim(country)) >= 2)) NOT VALID,
  ADD CONSTRAINT school_applications_contact_email_length_check
    CHECK (char_length(contact_email) BETWEEN 3 AND 254 AND char_length(btrim(contact_email)) >= 3) NOT VALID,
  ADD CONSTRAINT school_applications_contact_phone_length_check
    CHECK (contact_phone IS NULL OR char_length(contact_phone) <= 40) NOT VALID,
  ADD CONSTRAINT school_applications_physical_address_length_check
    CHECK (physical_address IS NULL OR char_length(physical_address) <= 500) NOT VALID,
  ADD CONSTRAINT school_applications_region_length_check
    CHECK (region IS NULL OR char_length(btrim(region)) BETWEEN 1 AND 120) NOT VALID,
  ADD CONSTRAINT school_applications_contact_role_length_check
    CHECK (contact_role IS NULL OR char_length(btrim(contact_role)) BETWEEN 2 AND 120) NOT VALID;

ALTER TABLE public.school_applications
  VALIDATE CONSTRAINT school_applications_country_length_check;
ALTER TABLE public.school_applications
  VALIDATE CONSTRAINT school_applications_contact_email_length_check;
ALTER TABLE public.school_applications
  VALIDATE CONSTRAINT school_applications_contact_phone_length_check;
ALTER TABLE public.school_applications
  VALIDATE CONSTRAINT school_applications_physical_address_length_check;
ALTER TABLE public.school_applications
  VALIDATE CONSTRAINT school_applications_region_length_check;
ALTER TABLE public.school_applications
  VALIDATE CONSTRAINT school_applications_contact_role_length_check;
