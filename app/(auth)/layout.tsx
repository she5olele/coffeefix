import Link from "next/link";
import { Logo } from "@/components/brand/Logo";
import { LanguageSwitch } from "@/components/layout/LanguageSwitch";
import { getI18n } from "@/lib/i18n";
import { currentPath } from "@/lib/request";

export default async function AuthLayout({ children }: { children: React.ReactNode }) {
  const [{ t, locale }, pathname] = await Promise.all([getI18n(), currentPath()]);
  return (
    <div className="flex min-h-dvh flex-col bg-cream-100">
      <header className="mx-auto flex w-full max-w-5xl items-center justify-between px-4 py-5 sm:px-6">
        <Logo name={t.meta.siteName} />
        <LanguageSwitch locale={locale} label={t.nav.language} returnTo={pathname} />
      </header>
      <main id="main" className="flex flex-1 items-start justify-center px-4 pb-16 pt-4 sm:pt-10">
        <div className="w-full max-w-lg">{children}</div>
      </main>
      <footer className="pb-6 text-center text-xs text-charcoal-500">
        <Link href="/terms" className="hover:underline">{t.footer.terms}</Link>
        <span className="mx-2">·</span>
        <Link href="/privacy" className="hover:underline">{t.footer.privacy}</Link>
      </footer>
    </div>
  );
}
