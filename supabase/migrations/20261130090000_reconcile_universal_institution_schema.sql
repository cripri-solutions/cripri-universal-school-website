-- Reconcile the live CRIPRI Platform database with the universal institution
-- registration and management workflow. Additive and data-preserving.
-- Existing application, school, membership, subscription and payment rows remain.
-- This migration is intended for the existing CRIPRI Platform project only.

BEGIN;

-- 1. Add the registration fields that the current public form submits.
ALTER TABLE public.school_applications
  ADD COLUMN IF NOT EXISTS other_institution_type text;

ALTER TABLE public.schools
  ADD COLUMN IF NOT EXISTS school_category text,
  ADD COLUMN IF NOT EXISTS other_institution_type text,
  ADD COLUMN IF NOT EXISTS region text,
  ADD COLUMN IF NOT EXISTS contact_person text,
  ADD COLUMN IF NOT EXISTS contact_role text;

GRANT INSERT (other_institution_type)
  ON public.school_applications TO anon, authenticated;

-- 2. Align the three institution-type allowlists with the live registration form.
ALTER TABLE public.school_applications
  DROP CONSTRAINT IF EXISTS school_applications_institution_type_check;
ALTER TABLE public.school_applications
  ADD CONSTRAINT school_applications_institution_type_check
  CHECK (institution_type IN (
    'school', 'college', 'university', 'tvet', 'training_centre',
    'medical_facility', 'church', 'mosque', 'ngo', 'company', 'association',
    'cooperative', 'government', 'union', 'other'
  ));

ALTER TABLE public.schools
  DROP CONSTRAINT IF EXISTS schools_institution_type_check;
ALTER TABLE public.schools
  ADD CONSTRAINT schools_institution_type_check
  CHECK (institution_type IN (
    'school', 'college', 'university', 'tvet', 'training_centre',
    'medical_facility', 'church', 'mosque', 'ngo', 'company', 'association',
    'cooperative', 'government', 'union', 'other'
  ));

ALTER TABLE public.platform_notifications
  DROP CONSTRAINT IF EXISTS platform_notifications_institution_type_check;
ALTER TABLE public.platform_notifications
  ADD CONSTRAINT platform_notifications_institution_type_check
  CHECK (institution_type IN (
    'school', 'college', 'university', 'tvet', 'training_centre',
    'medical_facility', 'church', 'mosque', 'ngo', 'company', 'association',
    'cooperative', 'government', 'union', 'other'
  ));

-- 3. Validate registration profile lengths before approval copies data into schools.
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='school_applications_other_institution_type_check' AND conrelid='public.school_applications'::regclass) THEN
    ALTER TABLE public.school_applications ADD CONSTRAINT school_applications_other_institution_type_check
      CHECK (
        (institution_type = 'other' AND other_institution_type IS NOT NULL AND char_length(btrim(other_institution_type)) BETWEEN 2 AND 120)
        OR (institution_type <> 'other' AND other_institution_type IS NULL)
      );
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='school_applications_country_length_check' AND conrelid='public.school_applications'::regclass) THEN
    ALTER TABLE public.school_applications ADD CONSTRAINT school_applications_country_length_check
      CHECK (country IS NULL OR (char_length(country) BETWEEN 2 AND 100 AND char_length(btrim(country)) >= 2));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='school_applications_contact_email_length_check' AND conrelid='public.school_applications'::regclass) THEN
    ALTER TABLE public.school_applications ADD CONSTRAINT school_applications_contact_email_length_check
      CHECK (char_length(contact_email) BETWEEN 3 AND 254 AND char_length(btrim(contact_email)) >= 3);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='school_applications_contact_phone_length_check' AND conrelid='public.school_applications'::regclass) THEN
    ALTER TABLE public.school_applications ADD CONSTRAINT school_applications_contact_phone_length_check
      CHECK (contact_phone IS NULL OR char_length(contact_phone) <= 40);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='school_applications_physical_address_length_check' AND conrelid='public.school_applications'::regclass) THEN
    ALTER TABLE public.school_applications ADD CONSTRAINT school_applications_physical_address_length_check
      CHECK (physical_address IS NULL OR char_length(physical_address) <= 500);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='school_applications_region_length_check' AND conrelid='public.school_applications'::regclass) THEN
    ALTER TABLE public.school_applications ADD CONSTRAINT school_applications_region_length_check
      CHECK (region IS NULL OR char_length(btrim(region)) BETWEEN 1 AND 120);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='school_applications_contact_role_length_check' AND conrelid='public.school_applications'::regclass) THEN
    ALTER TABLE public.school_applications ADD CONSTRAINT school_applications_contact_role_length_check
      CHECK (contact_role IS NULL OR char_length(btrim(contact_role)) BETWEEN 2 AND 120);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='schools_school_category_check' AND conrelid='public.schools'::regclass) THEN
    ALTER TABLE public.schools ADD CONSTRAINT schools_school_category_check
      CHECK (school_category IS NULL OR school_category IN ('Primary','Secondary','Primary and secondary','College','Other'));
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='schools_other_institution_type_check' AND conrelid='public.schools'::regclass) THEN
    ALTER TABLE public.schools ADD CONSTRAINT schools_other_institution_type_check
      CHECK (
        (institution_type = 'other' AND other_institution_type IS NOT NULL AND char_length(btrim(other_institution_type)) BETWEEN 2 AND 120)
        OR (institution_type <> 'other' AND other_institution_type IS NULL)
      );
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='schools_region_length_check' AND conrelid='public.schools'::regclass) THEN
    ALTER TABLE public.schools ADD CONSTRAINT schools_region_length_check
      CHECK (region IS NULL OR char_length(btrim(region)) BETWEEN 1 AND 120);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='schools_contact_person_length_check' AND conrelid='public.schools'::regclass) THEN
    ALTER TABLE public.schools ADD CONSTRAINT schools_contact_person_length_check
      CHECK (contact_person IS NULL OR char_length(btrim(contact_person)) BETWEEN 2 AND 120);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='schools_contact_role_length_check' AND conrelid='public.schools'::regclass) THEN
    ALTER TABLE public.schools ADD CONSTRAINT schools_contact_role_length_check
      CHECK (contact_role IS NULL OR char_length(btrim(contact_role)) BETWEEN 2 AND 120);
  END IF;
END
$$;

-- 4. Extend the existing compatibility view without changing its original columns.
CREATE OR REPLACE VIEW public.institutions
WITH (security_invoker = true)
AS
SELECT
  id AS institution_id,
  name,
  slug,
  institution_type,
  status,
  motto,
  description,
  welcome_message,
  physical_address,
  county,
  country,
  contact_phone,
  contact_email,
  logo_path,
  banner_path,
  created_at,
  updated_at,
  school_category,
  other_institution_type,
  region,
  contact_person,
  contact_role
FROM public.schools;

GRANT SELECT ON public.institutions TO anon, authenticated;
GRANT UPDATE (
  school_category, other_institution_type, region, contact_person, contact_role
) ON TABLE public.schools TO authenticated;
GRANT UPDATE (
  school_category, other_institution_type, region, contact_person, contact_role
) ON TABLE public.institutions TO authenticated;

-- 5. Fix approval ordering and preserve every submitted institution detail.
-- The notification trigger requires the audit association to exist before the
-- application status changes, because it runs synchronously AFTER that update.
CREATE OR REPLACE FUNCTION public.review_school_application(
  p_application_id uuid,
  p_decision text,
  p_reason text DEFAULT NULL
)
RETURNS public.school_applications
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_reviewer_id uuid;
  v_decision text;
  v_application public.school_applications%ROWTYPE;
  v_institution_id uuid;
BEGIN
  v_reviewer_id := auth.uid();

  IF v_reviewer_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.platform_reviewers pr
    WHERE pr.user_id = v_reviewer_id AND pr.active = true
  ) THEN
    RAISE EXCEPTION 'Active platform reviewer access required';
  END IF;

  v_decision := lower(btrim(coalesce(p_decision, '')));
  IF v_decision NOT IN ('approved', 'rejected') THEN
    RAISE EXCEPTION 'Decision must be approved or rejected';
  END IF;

  SELECT a.* INTO v_application
  FROM public.school_applications a
  WHERE a.id = p_application_id AND a.status = 'pending'
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Application not found or has already been reviewed';
  END IF;

  IF v_decision = 'approved' THEN
    INSERT INTO public.schools (
      name, slug, status, institution_type, school_category,
      other_institution_type, region, contact_person, contact_role,
      physical_address, country, contact_phone, contact_email
    )
    VALUES (
      v_application.school_name, v_application.requested_slug, 'pending',
      v_application.institution_type, v_application.school_category,
      v_application.other_institution_type, v_application.region,
      v_application.contact_person, v_application.contact_role,
      v_application.physical_address, COALESCE(v_application.country, 'Kenya'),
      v_application.contact_phone, v_application.contact_email
    )
    RETURNING id INTO v_institution_id;
  END IF;

  INSERT INTO public.application_review_audit (
    application_id, school_id, reviewer_id, decision, reason
  )
  VALUES (
    v_application.id, v_institution_id, v_reviewer_id, v_decision,
    NULLIF(btrim(coalesce(p_reason, '')), '')
  );

  UPDATE public.school_applications
  SET status = v_decision,
      reviewed_at = now(),
      reviewed_by = v_reviewer_id,
      review_reason = NULLIF(btrim(coalesce(p_reason, '')), '')
  WHERE id = p_application_id
  RETURNING * INTO v_application;

  RETURN v_application;
END;
$function$;

-- 6. Keep notification text aligned with the user-facing Medical Facility label.
CREATE OR REPLACE FUNCTION public.create_school_review_notification()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_school_id uuid;
  v_institution_label text;
  v_title text;
  v_message text;
  v_event text;
BEGIN
  IF OLD.status IS DISTINCT FROM NEW.status
     AND NEW.status IN ('approved', 'rejected') THEN
    SELECT ara.school_id INTO v_school_id
    FROM public.application_review_audit ara
    WHERE ara.application_id = NEW.id AND ara.decision = NEW.status
    ORDER BY ara.created_at DESC, ara.id DESC
    LIMIT 1;

    IF NOT FOUND THEN
      RAISE EXCEPTION 'Review notification requires a matching application audit record';
    END IF;
    IF NEW.status = 'approved' AND v_school_id IS NULL THEN
      RAISE EXCEPTION 'Approved application notification requires an institution ID in the review audit';
    END IF;

    v_institution_label := CASE NEW.institution_type
      WHEN 'school' THEN 'school'
      WHEN 'college' THEN 'college'
      WHEN 'university' THEN 'university'
      WHEN 'tvet' THEN 'TVET institution'
      WHEN 'training_centre' THEN 'training centre'
      WHEN 'medical_facility' THEN 'medical facility'
      WHEN 'church' THEN 'church'
      WHEN 'mosque' THEN 'mosque'
      WHEN 'union' THEN 'union'
      WHEN 'association' THEN 'association'
      WHEN 'ngo' THEN 'NGO'
      WHEN 'cooperative' THEN 'cooperative'
      WHEN 'company' THEN 'company'
      WHEN 'government' THEN 'government institution'
      ELSE 'institution'
    END;

    v_event := CASE WHEN NEW.status = 'approved'
      THEN 'application_approved' ELSE 'application_rejected' END;
    v_title := CASE WHEN NEW.status = 'approved'
      THEN 'Institution application approved' ELSE 'Institution application update' END;
    v_message := CASE WHEN NEW.status = 'approved'
      THEN format('Your application for %s (%s) has been approved by CRIPRI. The next step is institution activation and onboarding.', NEW.school_name, v_institution_label)
      ELSE format('There is an update to your application for %s (%s). Please contact CRIPRI for further information.', NEW.school_name, v_institution_label)
    END;

    INSERT INTO public.platform_notifications
      (application_id, school_id, institution_type, event_type, title, message, recipient_email)
    VALUES
      (NEW.id, v_school_id, NEW.institution_type, v_event, v_title, v_message, NEW.contact_email)
    ON CONFLICT (application_id, event_type) DO NOTHING;
  END IF;
  RETURN NEW;
END;
$function$;

-- 7. Make email sending idempotent under concurrent retries.
ALTER TABLE public.platform_notifications
  ADD COLUMN IF NOT EXISTS email_claimed_at timestamptz;
ALTER TABLE public.platform_notifications
  DROP CONSTRAINT IF EXISTS platform_notifications_email_status_check;
ALTER TABLE public.platform_notifications
  ADD CONSTRAINT platform_notifications_email_status_check
  CHECK (email_status IN ('pending','sending','sent','failed','skipped'));

-- 8. Add the institution facilities/services content type to the existing pipeline.
ALTER TABLE public.school_content_items
  DROP CONSTRAINT IF EXISTS school_content_items_content_type_check;
ALTER TABLE public.school_content_items
  ADD CONSTRAINT school_content_items_content_type_check
  CHECK (content_type IN (
    'announcement','event','vacancy','gallery','live_update','live_stream','facility_service'
  ));

COMMIT;
