REVOKE REFERENCES, TRIGGER, TRUNCATE ON TABLE
  public.institution_content_items,
  public.institution_memberships,
  public.platform_notifications,
  public.platform_payments,
  public.platform_settings,
  public.school_content_audit,
  public.school_content_item_audit,
  public.school_site_content,
  public.school_subscriptions,
  public.website_subscription_plans
FROM anon;
