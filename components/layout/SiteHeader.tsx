import Link from "next/link";
import { Logo } from "@/components/brand/Logo";
import { LinkButton } from "@/components/ui/Button";
import { MobileNav } from "./MobileNav";
import { LanguageSwitch } from "./LanguageSwitch";
import type { Dictionary, Locale } from "@/lib/i18n";
import type { Role } from "@/lib/auth";
import { homePathFor } from "@/lib/auth-paths";

type Props = { t: Dictionary; locale: Locale; user: { role: Role } | null; pathname: string };

export function SiteHeader({ t, locale, user, pathname }: Props) {
  const links = [
    { href: "/how-it-works", label: t.nav.howItWorks },
    { href: "/technicians", label: t.nav.technicians },
    { href: "/equipment", label: t.nav.equipment },
    { href: "/become-technician", label: t.nav.becomeTechnician },
    { href: "/about", label: t.nav.about },
    { href: "/contact", label: t.nav.contact },
  ];
  const account = user ? (
    <LinkButton href={homePathFor(user.role)} variant="primary" size="sm">{t.nav.dashboard}</LinkButton>
  ) : (
    <>
      <LinkButton href="/sign-in" variant="ghost" size="sm">{t.nav.signIn}</LinkButton>
      <LinkButton href="/request-maintenance" variant="accent" size="sm">{t.nav.requestMaintenance}</LinkButton>
    </>
  );

  return (
    <header className="sticky top-0 z-30 border-b border-cream-200/80 bg-cream-50/90 backdrop-blur">
      <a href="#main" className="sr-only focus:not-sr-only focus:absolute focus:start-4 focus:top-3 focus:z-50 focus:rounded-lg focus:bg-white focus:px-3 focus:py-2">
        {t.nav.skipToContent}
      </a>
      <div className="relative mx-auto flex h-16 max-w-7xl items-center justify-between gap-4 px-4 sm:px-6">
        <Logo name={t.meta.siteName} />
        <nav className="hidden items-center gap-1 lg:flex" aria-label={t.nav.menu}>
          {links.map((l) => (
            <Link
              key={l.href}
              href={l.href}
              aria-current={pathname === l.href ? "page" : undefined}
              className="rounded-lg px-3 py-2 text-sm font-medium text-charcoal-700 hover:bg-cream-100 hover:text-espresso-900 aria-[current=page]:text-copper-600"
            >
              {l.label}
            </Link>
          ))}
        </nav>
        <div className="hidden items-center gap-2 lg:flex">
          <LanguageSwitch locale={locale} label={t.nav.language} returnTo={pathname} />
          {account}
        </div>
        <MobileNav
          items={[{ href: "/", label: t.nav.home }, ...links, { href: "/faq", label: t.nav.faq }]}
          menuLabel={t.nav.menu}
          closeLabel={t.nav.closeMenu}
          footer={
            <>
              {account}
              <LanguageSwitch locale={locale} label={t.nav.language} returnTo={pathname} />
            </>
          }
        />
      </div>
    </header>
  );
}
