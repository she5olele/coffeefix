import { SiteHeader } from "@/components/layout/SiteHeader";
import { SiteFooter } from "@/components/layout/SiteFooter";
import { getI18n } from "@/lib/i18n";
import { getCurrentUser } from "@/lib/auth";
import { currentPath } from "@/lib/request";
import { getContactSettings } from "@/lib/settings";

export default async function PublicLayout({ children }: { children: React.ReactNode }) {
  const [{ t, locale }, user, pathname, contact] = await Promise.all([
    getI18n(), getCurrentUser(), currentPath(), getContactSettings(),
  ]);
  return (
    <>
      <SiteHeader t={t} locale={locale} user={user} pathname={pathname} />
      <main id="main" className="flex-1">{children}</main>
      <SiteFooter t={t} contactEmail={contact.email} />
    </>
  );
}
