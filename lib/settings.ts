import "server-only";
import { cache } from "react";
import { createClient } from "@/lib/supabase/server";

export type ContactSettings = { email?: string; phone?: string; whatsapp?: string; address_ar?: string; address_en?: string };

/** Public platform settings (readable by anyone through RLS). */
export const getContactSettings = cache(async (): Promise<ContactSettings> => {
  const supabase = await createClient();
  const { data } = await supabase.from("platform_settings").select("value").eq("key", "contact").maybeSingle();
  return (data?.value as ContactSettings | null) ?? {};
});
