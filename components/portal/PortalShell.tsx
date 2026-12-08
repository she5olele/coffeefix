import Link from "next/link";
import { Logo } from "@/components/brand/Logo";
import { LanguageSwitch } from "@/components/layout/LanguageSwitch";
import { cn } from "@/components/ui/cn";
import type { Dictionary, Locale } from "@/lib/i18n";
import type { CurrentUser } from "@/lib/auth";

export type NavItem = { href: string; label: string };

/** Shared chrome for every portal: brand, role nav, language, notifications, sign out. */
export function PortalShell({
  t, locale, user, nav, pathname, unread, children,
}: {
  t: Dictionary; locale: Locale; user: CurrentUser; nav: NavItem[];
  pathname: string; unread: number; children: React.ReactNode;
}) {
  const roleLabel = t.portal.roles[user.role];
  return (
    <div className="flex min-h-dvh flex-col bg-cream-50">
      <header className="border-b border-cream-200 bg-white">
        <div className="mx-auto flex h-16 max-w-7xl items-center justify-between gap-4 px-4 sm:px-6">
          <div className="flex items-center gap-6">
            <Logo name={t.meta.siteName} href="/" />
            <span className="hidden rounded-full bg-cream-100 px-3 py-1 text-xs font-semibold text-espresso-700 sm:inline">{roleLabel}</span>
          </div>
          <div className="flex items-center gap-1.5">
            <Link href="/account" aria-label={t.nav.account}
              className="relative inline-flex h-10 w-10 items-center justify-center rounded-lg text-espresso-700 hover:bg-cream-100">
              <svg viewBox="0 0 24 24" className="h-5 w-5" aria-hidden="true"><path d="M12 3a6 6 0 0 0-6 6v3l-1.5 3h15L18 12V9a6 6 0 0 0-6-6ZM9.5 18a2.5 2.5 0 0 0 5 0" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round"/></svg>
              {unread > 0 ? <span className="ltr-nums absolute -end-0.5 -top-0.5 flex h-4 min-w-4 items-center justify-center rounded-full bg-copper-500 px-1 text-[10px] font-bold text-white">{unread > 9 ? "9+" : unread}</span> : null}
            </Link>
            <LanguageSwitch locale={locale} label={t.nav.language} returnTo={pathname} />
            <form action="/auth/sign-out" method="post">
              <button type="submit" className="rounded-lg px-3 py-2 text-sm font-medium text-espresso-700 hover:bg-cream-100">{t.nav.signOut}</button>
            </form>
          </div>
        </div>
      </header>

      <div className="mx-auto flex w-full max-w-7xl flex-1 flex-col gap-6 px-4 py-6 sm:px-6 lg:flex-row lg:py-8">
        <aside className="lg:w-56 lg:shrink-0">
          <nav className="flex gap-1 overflow-x-auto lg:flex-col" aria-label={t.nav.dashboard}>
            {nav.map((item) => {
              const active = pathname === item.href;
              return (
                <Link key={item.href} href={item.href} aria-current={active ? "page" : undefined}
                  className={cn(
                    "whitespace-nowrap rounded-xl px-4 py-2.5 text-sm font-medium transition-colors",
                    active ? "bg-espresso-800 text-cream-50" : "text-charcoal-700 hover:bg-cream-100",
                  )}>
                  {item.label}
                </Link>
              );
            })}
          </nav>
        </aside>
        <main id="main" className="min-w-0 flex-1">{children}</main>
      </div>
    </div>
  );
}

export function PortalHeading({ title, subtitle }: { title: string; subtitle?: string }) {
  return (
    <div className="mb-6">
      <h1 className="text-2xl font-bold text-espresso-900">{title}</h1>
      {subtitle ? <p className="mt-1 text-charcoal-500">{subtitle}</p> : null}
    </div>
  );
}
