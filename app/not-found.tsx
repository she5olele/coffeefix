import Link from "next/link";
import { getI18n } from "@/lib/i18n";
import { dirFor } from "@/lib/i18n/config";

export default async function NotFound() {
  const { t, locale } = await getI18n();
  return (
    <html lang={locale} dir={dirFor(locale)}>
      <body className="flex min-h-dvh flex-col items-center justify-center bg-cream-100 px-4 text-center font-sans">
        <p className="ltr-nums text-6xl font-bold text-copper-500">404</p>
        <p className="mt-4 text-charcoal-700">{t.errors.generic}</p>
        <Link href="/" className="mt-6 rounded-xl bg-espresso-800 px-5 py-2.5 text-sm font-semibold text-cream-50">{t.nav.home}</Link>
      </body>
    </html>
  );
}
