import "server-only";
import { cookies } from "next/headers";
import ar, { type Dictionary } from "./dictionaries/ar";
import en from "./dictionaries/en";
import { DEFAULT_LOCALE, LOCALE_COOKIE, isLocale, type Locale } from "./config";

export type { Dictionary, Locale };

/** Arabic by default. The choice is a cookie, so every page renders in one language on the server. */
export async function getLocale(): Promise<Locale> {
  const value = (await cookies()).get(LOCALE_COOKIE)?.value;
  return isLocale(value) ? value : DEFAULT_LOCALE;
}

export function getDictionary(locale: Locale): Dictionary {
  return locale === "en" ? en : ar;
}

export async function getI18n(): Promise<{ locale: Locale; t: Dictionary }> {
  const locale = await getLocale();
  return { locale, t: getDictionary(locale) };
}

/** Pick the localized name from a catalogue row ({name_ar, name_en}). */
export function localName(row: { name_ar: string; name_en: string }, locale: Locale): string {
  return locale === "en" ? row.name_en : row.name_ar;
}
