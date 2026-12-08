"use server";
import { revalidatePath } from "next/cache";
import { createClient } from "@/lib/supabase/server";
import { getCurrentUser } from "@/lib/auth";
import { businessSchema, accountSchema } from "@/lib/validators/profile";
import { fieldErrors, normalisePhone, type FieldErrors } from "@/lib/validators/auth";

export type ActionState = { ok?: boolean; error?: string; fields?: FieldErrors };

/** Create the business profile for a customer who signed up without one. */
export async function createBusinessProfile(_p: ActionState, formData: FormData): Promise<ActionState> {
  const user = await getCurrentUser();
  if (!user || user.role !== "customer") return { error: "forbidden" };
  const parsed = businessSchema.safeParse(Object.fromEntries(formData));
  if (!parsed.success) return { fields: fieldErrors(parsed.error) };
  const supabase = await createClient();
  const { error } = await supabase.from("customer_profiles").insert({
    owner_user_id: user.id,
    business_name: parsed.data.businessName,
    business_type: parsed.data.businessType,
    tax_id: parsed.data.taxId || null,
  });
  if (error) return { error: error.message.includes("duplicate") ? "generic" : "generic" };
  revalidatePath("/customer");
  return { ok: true };
}

/** Technician toggles whether they receive new requests. Only meaningful once approved (RLS allows the column). */
export async function setAvailability(formData: FormData): Promise<void> {
  const user = await getCurrentUser();
  if (!user) return;
  const available = formData.get("available") === "true";
  const supabase = await createClient();
  await supabase.from("technician_profiles").update({ is_available: available }).eq("user_id", user.id);
  revalidatePath("/technician");
}

/** Update the technician's professional profile text. */
export async function updateTechnicianProfile(_p: ActionState, formData: FormData): Promise<ActionState> {
  const user = await getCurrentUser();
  if (!user) return { error: "forbidden" };
  const bio = String(formData.get("bio") ?? "").slice(0, 2000);
  const yearsRaw = String(formData.get("yearsExperience") ?? "").trim();
  const years = yearsRaw === "" ? null : Math.max(0, Math.min(60, Number(yearsRaw) || 0));
  const supabase = await createClient();
  const { error } = await supabase.from("technician_profiles").update({ bio, years_experience: years }).eq("user_id", user.id);
  if (error) return { error: "generic" };
  revalidatePath("/technician");
  return { ok: true };
}

/** Update account name, phone and interface language. */
export async function updateAccount(_p: ActionState, formData: FormData): Promise<ActionState> {
  const user = await getCurrentUser();
  if (!user) return { error: "forbidden" };
  const parsed = accountSchema.safeParse(Object.fromEntries(formData));
  if (!parsed.success) return { fields: fieldErrors(parsed.error) };
  const supabase = await createClient();
  const { error } = await supabase.from("users").update({
    full_name: parsed.data.fullName,
    phone: parsed.data.phone ? normalisePhone(parsed.data.phone) : null,
    locale: parsed.data.locale,
  }).eq("id", user.id);
  if (error) return { error: "generic" };
  revalidatePath("/account");
  return { ok: true };
}
