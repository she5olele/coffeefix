import { PortalShell, type NavItem } from "@/components/portal/PortalShell";
import { getI18n } from "@/lib/i18n";
import { requireUser } from "@/lib/auth";
import { currentPath } from "@/lib/request";
import { getUnreadNotificationCount } from "@/lib/data/portal";

export default async function PortalLayout({ children }: { children: React.ReactNode }) {
  const [{ t, locale }, user, pathname] = await Promise.all([getI18n(), requireUser(), currentPath()]);
  const unread = await getUnreadNotificationCount().catch(() => 0);

  let nav: NavItem[] = [];
  if (user.role === "customer") {
    nav = [
      { href: "/customer", label: t.portal.customer.title },
      { href: "/account", label: t.portal.account.title },
    ];
  } else if (user.role === "technician" || user.role === "company_manager") {
    nav = [
      { href: "/technician", label: t.portal.technician.title },
      { href: "/account", label: t.portal.account.title },
    ];
  } else {
    nav = [
      { href: "/admin", label: t.portal.admin.title },
      { href: "/account", label: t.portal.account.title },
    ];
  }

  return (
    <PortalShell t={t} locale={locale} user={user} nav={nav} pathname={pathname} unread={unread}>
      {children}
    </PortalShell>
  );
}
