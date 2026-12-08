import { setLocale } from "@/app/actions/locale";
import type { Locale } from "@/lib/i18n/config";

export function LanguageSwitch({ locale, label, returnTo, className = "" }: {
  locale: Locale; label: string; returnTo: string; className?: string;
}) {
  return (
    <form action={setLocale} className={className}>
      <input type="hidden" name="locale" value={locale === "ar" ? "en" : "ar"} />
      <input type="hidden" name="returnTo" value={returnTo} />
      <button
        type="submit"
        lang={locale === "ar" ? "en" : "ar"}
        className="rounded-lg px-2.5 py-1.5 text-sm font-medium text-espresso-700 hover:bg-cream-100"
      >
        {label}
      </button>
    </form>
  );
}
