import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "https://criprisolutions.co.ke",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Vary": "Origin",
};
const reply = (body: unknown, status = 200) => new Response(JSON.stringify(body), {
  status, headers: { ...corsHeaders, "Content-Type": "application/json" },
});

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return reply({ error: "Method not allowed" }, 405);
  try {
    const auth = req.headers.get("Authorization") || "";
    if (!auth.startsWith("Bearer ")) return reply({ error: "Sign in required." }, 401);
    const url = Deno.env.get("SUPABASE_URL")!;
    const anon = Deno.env.get("SUPABASE_ANON_KEY")!;
    const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if (!service) return reply({ error: "Server admin configuration is missing." }, 500);

    const caller = createClient(url, anon, { global: { headers: { Authorization: auth } }, auth: { persistSession: false } });
    const { data: userData, error: userError } = await caller.auth.getUser(auth.slice(7));
    if (userError || !userData.user) return reply({ error: "Invalid session." }, 401);
    const { data: reviewer, error: reviewerError } = await caller.from("platform_reviewers")
      .select("user_id").eq("user_id", userData.user.id).eq("active", true).maybeSingle();
    if (reviewerError || !reviewer) return reply({ error: "Active CRIPRI Super Admin access is required." }, 403);

    const admin = createClient(url, service, { auth: { persistSession: false, autoRefreshToken: false } });
    const body = await req.json().catch(() => ({}));
    const action = String(body.action || "");
    const schoolId = String(body.school_id || "");
    const role = String(body.role || "");
    if (!schoolId || !["institution_admin", "school_admin", "content_editor"].includes(role))
      return reply({ error: "An institution and valid role are required." }, 400);

    const { data: school, error: schoolError } = await admin.from("schools").select("id,name,status").eq("id", schoolId).maybeSingle();
    if (schoolError || !school) return reply({ error: "School not found." }, 404);
    if (school.status !== "active") return reply({ error: "Only active institutions can receive administrator memberships." }, 409);

    if (action === "invite") {
      const email = String(body.email || "").trim().toLowerCase();
      if (!/^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$/.test(email)) return reply({ error: "Enter a valid email address." }, 400);

      const resendKey = Deno.env.get("RESEND_API_KEY");
      const fromEmail = Deno.env.get("RESEND_FROM_EMAIL");
      if (!resendKey || !fromEmail)
        return reply({ error: "Invitation email service is not configured. No invitation was created." }, 500);

      // Fail closed for existing accounts. Never run invite generation against an
      // existing Auth user, and never delete Auth users as part of rollback.
      let existingAccount = false;
      let page = 1;
      const perPage = 1000;
      while (page <= 100) {
        const { data: usersPage, error: usersError } = await admin.auth.admin.listUsers({ page, perPage });
        if (usersError) return reply({ error: "Could not safely verify whether this email already has an Auth account. No invitation was created." }, 503);
        const users = usersPage?.users || [];
        if (users.some((user) => (user.email || "").trim().toLowerCase() === email)) {
          existingAccount = true;
          break;
        }
        if (users.length < perPage) break;
        page += 1;
      }
      if (!existingAccount && page > 100)
        return reply({ error: "Auth account lookup reached its safety limit. No invitation was created." }, 503);
      if (existingAccount)
        return reply({
          error: "This email already has a CRIPRI Auth account. No invitation was sent. Use the existing-user membership workflow instead.",
          existing_account: true,
          email,
        }, 409);

      // Generate the invitation only after confirming that the email is not already registered.
      const { data: generated, error: generateError } = await admin.auth.admin.generateLink({
        type: "invite",
        email,
        options: {
          redirectTo: "https://criprisolutions.co.ke/school-website-manager.html",
          data: { invited_school_id: schoolId, invited_role: role },
        },
      });
      if (generateError || !generated?.user?.id || !generated.properties?.action_link)
        return reply({ error: generateError?.message || "Could not prepare the invitation link." }, 400);

      const targetId = generated.user.id;
      const actionLink = generated.properties.action_link;

      const { error: membershipError } = await admin.from("school_memberships")
        .upsert({ school_id: schoolId, user_id: targetId, role }, { onConflict: "school_id,user_id" });
      if (membershipError) {
        return reply({ error: "Membership could not be recorded; no invitation email was sent. The Auth user was left intact for safety. " + membershipError.message }, 500);
      }

      const { error: auditError } = await admin.from("school_admin_audit").insert({
        school_id: schoolId, target_user_id: targetId, actor_user_id: userData.user.id,
        action: "invitation_prepared", role, target_email: email
      });
      if (auditError) {
        const { error: membershipCleanupError } = await admin.from("school_memberships")
          .delete().eq("school_id", schoolId).eq("user_id", targetId);
        if (membershipCleanupError) console.error("Failed to roll back membership after audit failure:", membershipCleanupError);
        return reply({ error: "Audit recording failed; membership was rolled back where possible. The Auth user was left intact for safety, and no invitation email was sent. " + auditError.message }, 500);
      }

      const emailPayload = {
        from: fromEmail,
        to: [email],
        subject: "You are invited to manage your institution website",
        text: `You have been invited to manage ${school.name} on CRIPRI. Open this secure invitation link to accept and set up your account: ${actionLink}\\n\\nIf you were not expecting this invitation, you can ignore this email.`,
        html: `<p>You have been invited to manage <strong>${String(school.name).replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]!))}</strong> on CRIPRI.</p><p><a href="${actionLink}">Accept invitation and set up your account</a></p><p>If you were not expecting this invitation, you can ignore this email.</p>`,
      };
      let resendResponse: Response;
      let resendBody: Record<string, unknown> = {};
      try {
        resendResponse = await fetch("https://api.resend.com/emails", {
          method: "POST",
          headers: {
            Authorization: `Bearer ${resendKey}`,
            "Content-Type": "application/json",
            "Idempotency-Key": `cripri-admin-invite-${schoolId}-${targetId}-${crypto.randomUUID()}`,
          },
          body: JSON.stringify(emailPayload),
        });
        resendBody = await resendResponse.json().catch(() => ({}));
      } catch (sendError) {
        console.error("Invitation email delivery outcome is uncertain:", sendError);
        return reply({
          error: "Membership and audit were recorded, but email delivery could not be confirmed. Check Resend logs before retrying.",
          invitation_prepared: true,
          email_delivery: "unknown",
          email: email,
        }, 502);
      }

      if (!resendResponse.ok) {
        const providerMessage = String(resendBody.message || resendBody.error || "Email provider rejected the invitation.");
        await admin.from("school_admin_audit").insert({
          school_id: schoolId, target_user_id: targetId, actor_user_id: userData.user.id,
          action: "invitation_email_failed", role, target_email: email
        });
        return reply({
          error: "Membership and preparation audit were recorded, but the email provider rejected delivery: " + providerMessage,
          invitation_prepared: true,
          email_delivery: "failed",
          email: email,
        }, 502);
      }

      const { error: sentAuditError } = await admin.from("school_admin_audit").insert({
        school_id: schoolId, target_user_id: targetId, actor_user_id: userData.user.id,
        action: "invited", role, target_email: email
      });
      if (sentAuditError) console.error("Invitation sent but final audit insert failed; preparation audit remains:", sentAuditError);

      return reply({
        success: true,
        message: "Invitation email accepted by Resend; institution membership and preparation audit were recorded.",
        email,
        email_delivery: "accepted",
        resend_id: resendBody.id || null,
        audit_finalized: !sentAuditError,
      });
    }

    const userId = String(body.user_id || "");
    if (!userId) return reply({ error: "User ID is required." }, 400);
    const { data: membership, error: membershipReadError } = await admin.from("school_memberships")
      .select("id,role").eq("school_id", schoolId).eq("user_id", userId).maybeSingle();
    if (membershipReadError || !membership) return reply({ error: "Institution membership not found." }, 404);

    if (action === "change_role") {
      const { error } = await admin.from("school_memberships").update({ role }).eq("id", membership.id);
      if (error) return reply({ error: error.message }, 400);
      await admin.from("school_admin_audit").insert({ school_id: schoolId, target_user_id: userId, actor_user_id: userData.user.id, action: "role_changed", role });
      return reply({ success: true, message: "Membership role updated." });
    }
    if (action === "remove") {
      const { error } = await admin.from("school_memberships").delete().eq("id", membership.id);
      if (error) return reply({ error: error.message }, 400);
      await admin.from("school_admin_audit").insert({ school_id: schoolId, target_user_id: userId, actor_user_id: userData.user.id, action: "removed", role: membership.role });
      return reply({ success: true, message: "Institution membership removed. The Auth account remains intact." });
    }
    return reply({ error: "Unsupported action." }, 400);
  } catch (error) {
    console.error("school-admin-management:", error);
    return reply({ error: error instanceof Error ? error.message : "Unexpected server error." }, 500);
  }
});