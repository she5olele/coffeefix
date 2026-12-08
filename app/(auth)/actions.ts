"use server";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
import {
  fieldErrors, forgotPasswordSchema, normalisePhone, resetPasswordSchema, signInSchema, signUpSchema,
  type FieldErrors,
} from "@/lib/validators/auth";
import { homePathFor, type Role } from "@/lib/auth";
import { getLocale } from "@/lib/i18n";

export type FormState = { error?: string; fields?: FieldErrors; values?: Record<string, string>; ok?: boolean };

const siteUrl = () => process.env.NEXT_PUBLIC_SITE_URL ?? "http://localhost:3000";

/** Only same-site relative paths are accepted as a post-login destination. */
function safeNext(v: FormDataEntryValue | null): string | null {
  const s = typeof v === "string" ? v : "";
  return s.startsWith("/") && !s.startsWith("//") && !s.startsWith("/\\") ? s : null;
}

function authErrorKey(message: string): string {
  if (/invalid login credentials/i.test(message)) return "invalid_credentials";
  if (/email not confirmed/i.test(message)) return "email_not_confirmed";
  if (/already registered|already been registered|already exists/i.test(message)) return "email_taken";
  if (/rate limit|too many|security purposes/i.test(message)) return "rate_limited";
  if (/password/i.test(message)) return "password_short";
  return "generic";
}

export async function signInAction(_prev: FormState, formData: FormData): Promise<FormState> {
  const parsed = signInSchema.safeParse(Object.fromEntries(formData));
  const values = { email: String(formData.get("email") ?? "") };
  if (!parsed.success) return { fields: fieldErrors(parsed.error), values };

  const supabase = await createClient();
  const { data, error } = await supabase.auth.signInWithPassword(parsed.data);
  if (error || !data.user) return { error: authErrorKey(error?.message ?? ""), values };

  const { data: profile } = await supabase.from("users").select("role, status").eq("id", data.user.id).single();
  if (!profile) return { error: "generic", values };
  if (profile.status !== "active") {
    await supabase.auth.signOut();
    redirect("/forbidden?reason=suspended");
  }
  redirect(safeNext(formData.get("next")) ?? homePathFor(profile.role as Role));
}

export async function signUpAction(_prev: FormState, formData: FormData): Promise<FormState> {
  const raw = Object.fromEntries(formData);
  const values: Record<string, string> = {};
  for (const k of ["accountType", "fullName", "phone", "email", "businessName", "businessType", "companyName"]) {
    values[k] = String(raw[k] ?? "");
  }
  const parsed = signUpSchema.safeParse(raw);
  if (!parsed.success) return { fields: fieldErrors(parsed.error), values };
  const v = parsed.data;

  const supabase = await createClient();
  const { data, error } = await supabase.auth.signUp({
    email: v.email,
    password: v.password,
    options: {
      emailRedirectTo: `${siteUrl()}/auth/confirm`,
      // Read by the handle_new_auth_user() trigger. Admin roles can never be requested this way.
      data: {
        account_type: v.accountType,
        full_name: v.fullName,
        phone: normalisePhone(v.phone),
        locale: await getLocale(),
        business_name: v.accountType === "customer" ? v.businessName : undefined,
        business_type: v.accountType === "customer" ? v.businessType : undefined,
        company_name: v.accountType === "company_manager" ? v.companyName : undefined,
      },
    },
  });
  if (error) return { error: authErrorKey(error.message), values };
  // Supabase returns a user with no identities when the e-mail is already registered
  if (data.user && data.user.identities?.length === 0) return { error: "email_taken", values };

  if (data.session) redirect(homePathFor(v.accountType as Role)); // e-mail confirmation disabled
  redirect("/check-email");
}

export async function forgotPasswordAction(_prev: FormState, formData: FormData): Promise<FormState> {
  const parsed = forgotPasswordSchema.safeParse(Object.fromEntries(formData));
  if (!parsed.success) return { fields: fieldErrors(parsed.error), values: { email: String(formData.get("email") ?? "") } };
  const supabase = await createClient();
  const { error } = await supabase.auth.resetPasswordForEmail(parsed.data.email, {
    redirectTo: `${siteUrl()}/auth/confirm?next=/reset-password`,
  });
  if (error && /rate limit|security purposes/i.test(error.message)) return { error: "rate_limited" };
  // Same answer whether or not the e-mail exists: no account enumeration
  return { ok: true };
}

export async function resetPasswordAction(_prev: FormState, formData: FormData): Promise<FormState> {
  const parsed = resetPasswordSchema.safeParse(Object.fromEntries(formData));
  if (!parsed.success) return { fields: fieldErrors(parsed.error) };
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return { error: "link_invalid" };
  const { error } = await supabase.auth.updateUser({ password: parsed.data.password });
  if (error) return { error: authErrorKey(error.message) };
  return { ok: true };
}
