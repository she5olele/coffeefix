import { z } from "zod";

/** Shared by the forms (client hints) and the server actions (authoritative). Error messages are
 *  dictionary keys under `errors`, translated at render time. */

export const PASSWORD_MIN = 10;

const email = z.string().trim().toLowerCase().email("invalid_email").max(254, "invalid_email");
const password = z.string().min(PASSWORD_MIN, "password_short").max(128, "password_short");
// Egyptian mobile (01x xxxx xxxx) or international format
const phone = z
  .string()
  .trim()
  .transform((v) => v.replace(/[\s-]/g, ""))
  .refine((v) => /^(\+?20)?0?1[0125]\d{8}$/.test(v) || /^\+[1-9]\d{7,14}$/.test(v), "phone_invalid");

export const ACCOUNT_TYPES = ["customer", "technician", "company_manager"] as const;
export const BUSINESS_TYPES = ["specialty_cafe", "cafe", "restaurant", "hotel", "office", "bakery", "other"] as const;

export const signInSchema = z.object({
  email,
  password: z.string().min(1, "password_short"),
});

export const signUpSchema = z
  .object({
    accountType: z.enum(ACCOUNT_TYPES),
    fullName: z.string().trim().min(2, "name_required").max(120, "name_required"),
    phone,
    email,
    password,
    confirmPassword: z.string(),
    businessName: z.string().trim().max(120).optional().default(""),
    businessType: z.enum(BUSINESS_TYPES).optional().default("specialty_cafe"),
    companyName: z.string().trim().max(120).optional().default(""),
    agree: z.literal("on", { errorMap: () => ({ message: "terms_required" }) }),
  })
  .superRefine((v, ctx) => {
    if (v.password !== v.confirmPassword) {
      ctx.addIssue({ code: z.ZodIssueCode.custom, path: ["confirmPassword"], message: "password_mismatch" });
    }
    if (v.accountType === "customer" && v.businessName.length < 2) {
      ctx.addIssue({ code: z.ZodIssueCode.custom, path: ["businessName"], message: "business_required" });
    }
    if (v.accountType === "company_manager" && v.companyName.length < 2) {
      ctx.addIssue({ code: z.ZodIssueCode.custom, path: ["companyName"], message: "company_required" });
    }
  });

export const forgotPasswordSchema = z.object({ email });

export const resetPasswordSchema = z
  .object({ password, confirmPassword: z.string() })
  .refine((v) => v.password === v.confirmPassword, { path: ["confirmPassword"], message: "password_mismatch" });

export type FieldErrors = Partial<Record<string, string>>;

/** First error message (a dictionary key) per field. */
export function fieldErrors(error: z.ZodError): FieldErrors {
  const out: FieldErrors = {};
  for (const issue of error.issues) {
    const key = String(issue.path[0] ?? "form");
    if (!out[key]) out[key] = issue.message;
  }
  return out;
}

/** Normalise a valid Egyptian mobile to +20 format for storage. */
export function normalisePhone(v: string): string {
  const d = v.replace(/[\s-]/g, "");
  if (d.startsWith("+")) return d;
  if (d.startsWith("20")) return "+" + d;
  if (d.startsWith("01")) return "+2" + d;
  if (d.startsWith("1")) return "+20" + d;
  return d;
}
