import type { Metadata } from "next";
import { PortalHeading } from "@/components/portal/PortalShell";
import { Card, Alert } from "@/components/ui/Card";
import { getI18n } from "@/lib/i18n";
import { requireRole } from "@/lib/auth";
import { getAdminStats } from "@/lib/data/portal";
import { formatEGP } from "@/lib/money";

export async function generateMetadata(): Promise<Metadata> {
  const { t } = await getI18n();
  return { title: t.portal.admin.title };
}

const GROUPS: { key: "people" | "requests" | "money" | "trust"; keys: string[] }[] = [
  { key: "people", keys: ["customers", "technicians", "technicians_pending", "technicians_approved", "technicians_rejected", "technicians_suspended"] },
  { key: "requests", keys: ["requests_total", "requests_active", "requests_completed", "requests_cancelled", "requests_disputed", "requests_unassigned"] },
  { key: "money", keys: ["transaction_value", "commission_total", "commission_collected", "commission_outstanding"] },
  { key: "trust", keys: ["rating_avg", "reviews_count", "complaints_open", "reports_open"] },
];
const MONEY = new Set(["transaction_value", "commission_total", "commission_collected", "commission_outstanding"]);

export default async function AdminDashboard() {
  const [{ t, locale }] = await Promise.all([getI18n()]);
  await requireRole(["admin", "super_admin"]);
  const stats = await getAdminStats();
  const a = t.portal.admin;

  const fmt = (key: string) => {
    const v = stats[key];
    if (v == null) return key === "rating_avg" ? "—" : "0";
    if (MONEY.has(key)) return formatEGP(v, locale);
    if (key === "rating_avg") return `★ ${Number(v).toFixed(2)}`;
    return new Intl.NumberFormat(locale === "ar" ? "ar-EG" : "en").format(v);
  };

  return (
    <>
      <PortalHeading title={a.title} subtitle={a.subtitle} />
      <div className="space-y-8">
        {GROUPS.map((g) => (
          <section key={g.key}>
            <h2 className="mb-3 text-sm font-semibold uppercase tracking-wide text-charcoal-500">{a.groups[g.key]}</h2>
            <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4">
              {g.keys.map((key) => (
                <Card key={key} className="p-5">
                  <p className="text-sm font-medium text-charcoal-500">{a.stats[key as keyof typeof a.stats]}</p>
                  <p className="ltr-nums mt-2 text-2xl font-bold text-espresso-900">{fmt(key)}</p>
                </Card>
              ))}
            </div>
          </section>
        ))}
      </div>
      <Alert tone="neutral" className="mt-8">{a.comingSoon}</Alert>
    </>
  );
}
