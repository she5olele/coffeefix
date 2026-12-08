import "server-only";
import { cache } from "react";
import { createClient } from "@/lib/supabase/server";

export type Category = {
  id: string; slug: string; name_ar: string; name_en: string; sort_order: number; parent_id: string | null;
  children: Category[];
};
export type Area = { id: string; governorate: string; name_ar: string; name_en: string };
export type DirectoryEntry = {
  technician_id: string; display_name: string; company_name: string | null; years_experience: number | null;
  rating_avg: number; rating_count: number; jobs_completed: number; is_available: boolean;
  categories: string[]; areas: string[];
};
export type Testimonial = {
  review_id: string; overall: number; comment: string; business_type: string; technician_name: string; created_at: string;
};

/** Main categories with their subtypes, from the admin-managed catalogue. */
export const getCategoryTree = cache(async (): Promise<Category[]> => {
  const supabase = await createClient();
  const { data, error } = await supabase
    .from("equipment_categories")
    .select("id, slug, name_ar, name_en, sort_order, parent_id")
    .eq("is_active", true)
    .order("sort_order");
  if (error) throw error;
  const rows = (data ?? []).map((r) => ({ ...r, children: [] as Category[] }));
  const roots = rows.filter((r) => !r.parent_id);
  for (const r of rows) if (r.parent_id) roots.find((p) => p.id === r.parent_id)?.children.push(r);
  return roots;
});

export const getAreas = cache(async (): Promise<Area[]> => {
  const supabase = await createClient();
  const { data, error } = await supabase
    .from("service_areas")
    .select("id, governorate, name_ar, name_en")
    .eq("is_active", true)
    .order("sort_order");
  if (error) throw error;
  return data ?? [];
});

export async function getDirectory(categoryId?: string, areaId?: string): Promise<DirectoryEntry[]> {
  const supabase = await createClient();
  const { data, error } = await supabase.rpc("public_technician_directory", {
    p_category: categoryId ?? null,
    p_area: areaId ?? null,
  });
  if (error) throw error;
  return (data ?? []) as DirectoryEntry[];
}

export async function getTestimonials(): Promise<Testimonial[]> {
  const supabase = await createClient();
  const { data, error } = await supabase.rpc("public_testimonials", { p_limit: 6 });
  if (error) throw error;
  return (data ?? []) as Testimonial[];
}

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
export function asUuid(v: unknown): string | undefined {
  return typeof v === "string" && UUID.test(v) ? v : undefined;
}
