import type { Metadata } from "next";
import { PortalHeading } from "@/components/portal/PortalShell";
import { BusinessProfileForm } from "@/components/portal/BusinessProfileForm";
import { Card, Alert } from "@/components/ui/Card";
import { LinkButton } from "@/components/ui/Button";
import { getI18n } from "@/lib/i18n";
import { requireRole } from "@/lib/auth";
import { getCustomerProfile } from "@/lib/data/portal";

export async function generateMetadata(): Promise<Metadata> {
  const { t } = await getI18n();
  return { title: t.portal.customer.title };
}

export default async function CustomerDashboard() {
  const { t } = await getI18n();
  await requireRole(["customer"]);
  const profile = await getCustomerProfile();
  const c = t.portal.customer;

  if (!profile) {
    return (
      <>
        <PortalHeading title={c.createProfileTitle} subtitle={c.createProfileBody} />
        <Card className="max-w-lg"><BusinessProfileForm a={t.auth} e={t.errors} loading={t.common.loading} /></Card>
      </>
    );
  }

  const stats = [c.branches, c.equipment, c.requests];
  return (
    <>
      <PortalHeading title={c.title} subtitle={profile.business_name} />
      <Card className="mb-6 max-w-2xl">
        <h2 className="font-semibold text-espresso-900">{c.profileTitle}</h2>
        <p className="mt-1 text-xs text-charcoal-500">{c.profileHint}</p>
        <dl className="mt-4 grid gap-3 sm:grid-cols-2">
          <div><dt className="text-xs text-charcoal-500">{t.auth.businessName}</dt><dd className="font-medium text-espresso-900">{profile.business_name}</dd></div>
          <div><dt className="text-xs text-charcoal-500">{t.auth.businessType}</dt><dd className="font-medium text-espresso-900">{t.auth.businessTypes[profile.business_type as keyof typeof t.auth.businessTypes]}</dd></div>
        </dl>
      </Card>
      <div className="mb-6 grid gap-4 sm:grid-cols-3">
        {stats.map((label) => (
          <Card key={label} className="text-center"><p className="text-sm font-medium text-charcoal-500">{label}</p><p className="ltr-nums mt-2 text-3xl font-bold text-espresso-900">—</p></Card>
        ))}
      </div>
      <Alert tone="neutral" className="flex flex-wrap items-center justify-between gap-3">
        <span>{c.comingSoon}</span>
        <LinkButton href="/request-maintenance" variant="accent" size="sm">{t.nav.requestMaintenance}</LinkButton>
      </Alert>
    </>
  );
}
