REVOKE REFERENCES, TRIGGER, TRUNCATE ON TABLE
  public.platform_notifications,
  public.platform_payments,
  public.platform_reviewers,
  public.platform_settings,
  public.school_subscriptions
FROM authenticated;
