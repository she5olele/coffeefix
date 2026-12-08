import Link from "next/link";
import { LogoMark } from "@/components/brand/Logo";
import type { Dictionary } from "@/lib/i18n";

export function SiteFooter({ t, contactEmail }: { t: Dictionary; contactEmail?: string | null }) {
  const year = new Date().getFullYear();
  const col = "space-y-2.5 text-sm";
  const link = "text-cream-200/80 hover:text-cream-50";
  return (
    <footer className="mt-auto bg-espresso-900 text-cream-100">
      <div className="mx-auto grid max-w-7xl gap-10 px-4 py-14 sm:px-6 md:grid-cols-4">
        <div className="space-y-3 md:col-span-1">
          <div className="flex items-center gap-2.5 text-lg font-bold">
            <LogoMark /> {t.meta.siteName}
          </div>
          <p className="text-sm leading-7 text-cream-200/80">{t.footer.blurb}</p>
          {contactEmail ? (
            <a href={`mailto:${contactEmail}`} className="ltr-nums inline-block text-sm text-copper-300 hover:text-copper-100">
              {contactEmail}
            </a>
          ) : null}
        </div>
        <div>
          <h2 className="mb-3 text-sm font-semibold text-cream-50">{t.footer.platform}</h2>
          <ul className={col}>
            <li><Link className={link} href="/request-maintenance">{t.nav.requestMaintenance}</Link></li>
            <li><Link className={link} href="/technicians">{t.nav.technicians}</Link></li>
            <li><Link className={link} href="/equipment">{t.nav.equipment}</Link></li>
            <li><Link className={link} href="/how-it-works">{t.nav.howItWorks}</Link></li>
          </ul>
        </div>
        <div>
          <h2 className="mb-3 text-sm font-semibold text-cream-50">{t.footer.company}</h2>
          <ul className={col}>
            <li><Link className={link} href="/about">{t.nav.about}</Link></li>
            <li><Link className={link} href="/become-technician">{t.nav.becomeTechnician}</Link></li>
            <li><Link className={link} href="/contact">{t.nav.contact}</Link></li>
            <li><Link className={link} href="/faq">{t.nav.faq}</Link></li>
          </ul>
        </div>
        <div>
          <h2 className="mb-3 text-sm font-semibold text-cream-50">{t.footer.legal}</h2>
          <ul className={col}>
            <li><Link className={link} href="/terms">{t.footer.terms}</Link></li>
            <li><Link className={link} href="/privacy">{t.footer.privacy}</Link></li>
          </ul>
        </div>
      </div>
      <div className="border-t border-cream-50/10">
        <p className="mx-auto max-w-7xl px-4 py-5 text-xs text-cream-200/60 sm:px-6">
          © <span className="ltr-nums">{year}</span> {t.meta.siteName}. {t.footer.rights}
        </p>
      </div>
    </footer>
  );
}
