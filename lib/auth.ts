import "server-only";
import { cache } from "react";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";

export type Role = "customer" | "technician" | "company_manager" | "admin" | "super_admin";

export type CurrentUser = {
  id: string;
  email: string | null;
  role: Role;
  fullName: string;
  phone: string | null;
  locale: "ar" | "en";
  status: "active" | "suspended";
};

/** The signed-in user with their role, read through RLS. Cached per request. */
export const getCurrentUser = cache(async (): Promise<CurrentUser | null> => {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return null;
  const { data } = await supabase
    .from("users")
    .select("id, email, role, full_name, phone, locale, status")
    .eq("id", user.id)
    .single();
  if (!data) return null;
  return {
    id: data.id,
    email: data.email,
    role: data.role as Role,
    fullName: data.full_name,
    phone: data.phone,
    locale: data.locale === "en" ? "en" : "ar",
    status: data.status as CurrentUser["status"],
  };
});

export { homePathFor } from "@/lib/auth-paths";

/** Server-side guard for pages and actions. The database re-checks everything through RLS. */
export async function requireRole(roles: Role[]): Promise<CurrentUser> {
  const user = await getCurrentUser();
  if (!user) redirect("/sign-in");
  if (user.status !== "active") redirect("/forbidden?reason=suspended");
  if (!roles.includes(user.role)) redirect("/forbidden");
  return user;
}

export async function requireUser(): Promise<CurrentUser> {
  const user = await getCurrentUser();
  if (!user) redirect("/sign-in");
  return user;
}

export const ADMIN_ROLES: Role[] = ["admin", "super_admin"];
export const TECHNICIAN_ROLES: Role[] = ["technician", "company_manager"];
