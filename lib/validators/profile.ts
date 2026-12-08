import { z } from "zod";
import { BUSINESS_TYPES } from "./auth";

export const accountSchema = z.object({
  fullName: z.string().trim().min(2, "name_required").max(120, "name_required"),
  phone: z
    .string()
    .trim()
    .transform((v) => v.replace(/[\s-]/g, ""))
    .refine((v) => v === "" || /^(\+?20)?0?1[0125]\d{8}$/.test(v) || /^\+[1-9]\d{7,14}$/.test(v), "phone_invalid"),
  locale: z.enum(["ar", "en"]),
});

export const businessSchema = z.object({
  businessName: z.string().trim().min(2, "business_required").max(120, "business_required"),
  businessType: z.enum(BUSINESS_TYPES),
  taxId: z.string().trim().max(40).optional().default(""),
});

export const technicianProfileSchema = z.object({
  bio: z.string().trim().max(2000).optional().default(""),
  yearsExperience: z.coerce.number().int().min(0).max(60).optional(),
});
