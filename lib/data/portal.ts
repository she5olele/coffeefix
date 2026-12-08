import "server-only";
import { createClient } from "@/lib/supabase/server";

export type DashboardStats = Record<string, number | null>;

/** Live admin metrics from the database function (admins only, enforced by RLS + the function). */
export async function getAdminStats(): Promise<DashboardStats> {
  const supabase = await createClient();
  const { data, error } = await supabase.rpc("admin_dashboard_stats");
  if (error) throw error;
  return (data ?? {}) as DashboardStats;
}

export type CustomerProfile = { id: string; business_name: string; business_type: string; tax_id: string | null };

export async function getCustomerProfile(): Promise<CustomerProfile | null> {
  const supabase = await createClient();
  const { data } = await supabase
    .from("customer_profiles")
    .select("id, business_name, business_type, tax_id")
    .maybeSingle();
  return data ?? null;
}

export type TechnicianProfile = {
  id: string; bio: string | null; years_experience: number | null; approval_status: string;
  approval_note: string | null; is_available: boolean; rating_avg: number; rating_count: number; jobs_completed: number;
};

export async function getTechnicianProfile(): Promise<TechnicianProfile | null> {
  const supabase = await createClient();
  const { data } = await supabase
    .from("technician_profiles")
    .select("id, bio, years_experience, approval_status, approval_note, is_available, rating_avg, rating_count, jobs_completed")
    .maybeSingle();
  return data ?? null;
}

export async function getUnreadNotificationCount(): Promise<number> {
  const supabase = await createClient();
  const { count } = await supabase
    .from("notifications")
    .select("id", { count: "exact", head: true })
    .is("read_at", null);
  return count ?? 0;
}
