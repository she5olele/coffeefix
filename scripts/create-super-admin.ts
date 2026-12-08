/**
 * One-time bootstrap: invite the first super admin by e-mail.
 * Reads SUPER_ADMIN_EMAIL (and optional SUPER_ADMIN_NAME) and the service-role key from the env.
 * No password is stored here — Supabase e-mails an invite link and the person sets their own.
 *
 *   SUPER_ADMIN_EMAIL=you@example.com npm run create-super-admin
 */
import { createClient } from "@supabase/supabase-js";

async function main() {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const serviceKey = process.env.SUPABASE_SERVICE_ROLE_KEY;
  const email = process.env.SUPER_ADMIN_EMAIL;
  const name = process.env.SUPER_ADMIN_NAME ?? "Super Admin";
  const redirectTo = `${process.env.NEXT_PUBLIC_SITE_URL ?? "http://localhost:3000"}/auth/confirm?next=/reset-password`;

  if (!url || !serviceKey) throw new Error("NEXT_PUBLIC_SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are required");
  if (!email) throw new Error("SUPER_ADMIN_EMAIL is required");

  const admin = createClient(url, serviceKey, { auth: { persistSession: false } });

  // Invite (or find) the auth user
  let userId: string | undefined;
  const invited = await admin.auth.admin.inviteUserByEmail(email, { redirectTo, data: { full_name: name } });
  if (invited.error) {
    if (!/already been registered|already registered/i.test(invited.error.message)) throw invited.error;
    const { data: list } = await admin.auth.admin.listUsers();
    userId = list.users.find((u) => u.email?.toLowerCase() === email.toLowerCase())?.id;
    console.log("User already exists; promoting to super_admin.");
  } else {
    userId = invited.data.user?.id;
    console.log("Invitation e-mail sent.");
  }
  if (!userId) throw new Error("Could not resolve the user id");

  // The handle_new_auth_user trigger created the public.users row as a customer; promote it.
  const { error } = await admin.from("users").update({ role: "super_admin", full_name: name }).eq("id", userId);
  if (error) throw error;
  // Remove the auto-created customer profile if any
  await admin.from("customer_profiles").delete().eq("owner_user_id", userId);

  console.log(`✔ ${email} is now super_admin. They set their password via the e-mailed link.`);
}

main().catch((e) => { console.error("✖", e.message ?? e); process.exit(1); });
