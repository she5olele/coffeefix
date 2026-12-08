"use server";
import { cookies, headers } from "next/headers";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
import { LOCALE_COOKIE, isLocale } from "@/lib/i18n/config";

/** Switch interface language; remembered in a cookie and, when signed in, on the profile. */
export async function setLocale(formData: FormData) {
  const locale = formData.get("locale");
  if (!isLocale(locale)) return;
  (await cookies()).set(LOCALE_COOKIE, locale, {
    path: "/",
    maxAge: 60 * 60 * 24 * 365,
    sameSite: "lax",
    secure: process.env.NODE_ENV === "production",
  });
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (user) await supabase.from("users").update({ locale }).eq("id", user.id);

  // Return to the page the switch was pressed on (same-origin paths only)
  const back = String(formData.get("returnTo") ?? "/");
  const referer = (await headers()).get("referer");
  const fallback = referer ? new URL(referer).pathname : "/";
  redirect(back.startsWith("/") && !back.startsWith("//") ? back : fallback);
}
