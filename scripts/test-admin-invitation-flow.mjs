import test from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

const source = readFileSync(
  new URL("../supabase/functions/school-admin-management/index.ts", import.meta.url),
  "utf8",
);
const inviteStart = source.indexOf('if (action === "invite") {');
const inviteEnd = source.indexOf("\n    const userId =", inviteStart);
assert.ok(inviteStart >= 0 && inviteEnd > inviteStart, "invite action block must exist");
const invite = source.slice(inviteStart, inviteEnd);

test("invitation validates email and mail configuration before creating a user", () => {
  const emailValidation = invite.indexOf("Enter a valid email address.");
  const mailConfiguration = invite.indexOf("Invitation email service is not configured");
  const linkGeneration = invite.indexOf("admin.auth.admin.generateLink");
  assert.ok(emailValidation >= 0 && mailConfiguration > emailValidation);
  assert.ok(linkGeneration > mailConfiguration);
});

test("membership and preparation audit must succeed before email is sent", () => {
  const linkGeneration = invite.indexOf("admin.auth.admin.generateLink");
  const membershipWrite = invite.indexOf(".upsert({ school_id: schoolId, user_id: targetId, role }");
  const auditWrite = invite.indexOf('action: "invitation_prepared"');
  const sendEmail = invite.indexOf('fetch("https://api.resend.com/emails"');
  assert.ok(linkGeneration >= 0);
  assert.ok(membershipWrite > linkGeneration);
  assert.ok(auditWrite > membershipWrite);
  assert.ok(sendEmail > auditWrite);
});

test("membership failure and audit failure prevent email delivery and attempt cleanup", () => {
  const membershipFailure = invite.indexOf("if (membershipError)");
  const membershipCleanup = invite.indexOf("admin.auth.admin.deleteUser(targetId)", membershipFailure);
  const auditFailure = invite.indexOf("if (auditError)");
  const auditMembershipCleanup = invite.indexOf(".delete().eq(\"school_id\", schoolId).eq(\"user_id\", targetId)", auditFailure);
  const auditUserCleanup = invite.indexOf("admin.auth.admin.deleteUser(targetId)", auditFailure);
  const sendEmail = invite.indexOf('fetch("https://api.resend.com/emails"');
  assert.ok(membershipFailure >= 0 && membershipCleanup > membershipFailure);
  assert.ok(auditFailure > membershipCleanup);
  assert.ok(auditMembershipCleanup > auditFailure);
  assert.ok(auditUserCleanup > auditMembershipCleanup);
  assert.ok(sendEmail > auditUserCleanup);
  assert.match(invite.slice(membershipFailure, membershipCleanup), /no invitation email was sent/i);
  assert.match(invite.slice(auditFailure, auditMembershipCleanup), /no invitation email was sent/i);
});

test("email delivery uncertainty is not reported as success", () => {
  assert.match(invite, /email_delivery: "unknown"/);
  assert.match(invite, /email_delivery: "failed"/);
  assert.match(invite, /email_delivery: "accepted"/);
});
