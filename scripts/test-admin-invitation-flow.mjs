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

test("existing Auth accounts are rejected and never deleted during rollback", () => {
  const accountLookup = invite.indexOf("admin.auth.admin.listUsers");
  const existingAccountGuard = invite.indexOf("if (existingAccount)");
  const linkGeneration = invite.indexOf("admin.auth.admin.generateLink");
  const membershipFailure = invite.indexOf("if (membershipError)");
  const auditFailure = invite.indexOf("if (auditError)");
  const membershipRollback = invite.indexOf('.delete().eq("school_id", schoolId).eq("user_id", targetId)', auditFailure);
  const sendEmail = invite.indexOf('fetch("https://api.resend.com/emails"');
  assert.ok(accountLookup >= 0);
  assert.ok(existingAccountGuard > accountLookup);
  assert.ok(linkGeneration > existingAccountGuard);
  assert.ok(membershipFailure > linkGeneration);
  assert.ok(auditFailure > membershipFailure);
  assert.ok(membershipRollback > auditFailure);
  assert.ok(sendEmail > membershipRollback);
  assert.doesNotMatch(invite, /admin\\.auth\\.admin\\.deleteUser/);
});
test("email delivery uncertainty is not reported as success", () => {
  assert.match(invite, /email_delivery: "unknown"/);
  assert.match(invite, /email_delivery: "failed"/);
  assert.match(invite, /email_delivery: "accepted"/);
});

test("both administrator invitation handlers redirect to the dedicated account setup page", async () => {
  const { readFileSync } = await import("node:fs");
  const handlers = [
    readFileSync(new URL("../supabase/functions/school-admin-management/index.ts", import.meta.url), "utf8"),
    readFileSync(new URL("../supabase/functions/super-admin-administrators/index.ts", import.meta.url), "utf8"),
  ];
  for (const handler of handlers) {
    assert.match(handler, /https:\/\/criprisolutions\.co\.ke\/admin-account-setup\.html/);
    assert.doesNotMatch(handler, /redirectTo:\s*["']https:\/\/criprisolutions\.co\.ke\/school-website-manager\.html/);
  }
});

test("the dedicated invitation setup page creates a password and never opens institution registration", async () => {
  const { readFileSync } = await import("node:fs");
  const page = readFileSync(new URL("../admin-account-setup.html", import.meta.url), "utf8");
  assert.match(page, /supabase\.auth\.updateUser\(\{\s*password/);
  assert.match(page, /account_setup_completed: true/);
  assert.match(page, /school-website-manager\.html/);
  assert.doesNotMatch(page, /school-registration\.html/);
});
