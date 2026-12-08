import type { Dictionary } from "@/lib/i18n/dictionaries/ar";

/** Database functions raise stable keys (e.g. 'reason_required'). Map them to user-facing text. */
export function messageForError(err: { message?: string } | null | undefined, dict: Dictionary): string {
  const raw = err?.message ?? "";
  const key = raw.trim();
  const known = (dict.errors as Record<string, string>)[key];
  if (known) return known;
  if (/invalid login credentials/i.test(raw)) return dict.errors.invalid_credentials;
  if (/email not confirmed/i.test(raw)) return dict.errors.email_not_confirmed;
  if (/already registered|already exists/i.test(raw)) return dict.errors.email_taken;
  if (/rate limit|too many/i.test(raw)) return dict.errors.rate_limited;
  if (/permission denied|row-level security/i.test(raw)) return dict.errors.forbidden;
  return dict.errors.generic;
}
