import type { Metadata } from "next";
import { PortalHeading } from "@/components/portal/PortalShell";
import { AvailabilityToggle } from "@/components/portal/AvailabilityToggle";
import { Card, Alert, Badge } from "@/components/ui/Card";
import { getI18n } from "@/lib/i18n";
import { requireRole } from "@/lib/auth";
import { getTechnicianProfile } from "@/lib/data/portal";

export async function generateMetadata(): Promise<Metadata> {
  const { t } = await getI18n();
  return { title: t.portal.technician.title };
}

const statusTone = { pending: "warning", approved: "success", rejected: "danger", suspended: "danger" } as const;

export default async function TechnicianDashboard() {
  const { t } = await getI18n();
  await requireRole(["technician", "company_manager"]);
  const profile = await getTechnicianProfile();
  const p = t.portal.technician;
  const status = (profile?.approval_status ?? "pending") as keyof typeof p.statuses;
  const approved = status === "approved";

  return (
    <>
      <PortalHeading title={p.title} />

      <Card className="mb-6">
        <div className="flex flex-wrap items-start justify-between gap-4">
          <div>
            <h2 className="font-semibold text-espresso-900">{p.statusTitle}</h2>
            <div className="mt-2 flex items-center gap-2">
              <Badge tone={statusTone[status]}>{p.statuses[status].title}</Badge>
            </div>
            <p className="mt-2 max-w-md text-sm leading-7 text-charcoal-700">{p.statuses[status].body}</p>
            {profile?.approval_note ? (
              <p className="mt-2 text-sm text-charcoal-500"><span className="font-medium">{p.note}:</span> {profile.approval_note}</p>
            ) : null}
          </div>
          <div className="rounded-xl bg-cream-100 p-4">
            <h3 className="mb-2 text-xs font-semibold text-charcoal-500">{p.availabilityTitle}</h3>
            <AvailabilityToggle p={p} available={Boolean(profile?.is_available)} locked={!approved} />
          </div>
        </div>
      </Card>

      <div className="mb-6 grid gap-4 sm:grid-cols-3">
        <Card className="text-center"><p className="text-sm font-medium text-charcoal-500">{p.stats.jobs}</p><p className="ltr-nums mt-2 text-3xl font-bold text-espresso-900">{profile?.jobs_completed ?? 0}</p></Card>
        <Card className="text-center"><p className="text-sm font-medium text-charcoal-500">{p.stats.rating}</p><p className="ltr-nums mt-2 text-3xl font-bold text-espresso-900">{profile && profile.rating_count > 0 ? `★ ${Number(profile.rating_avg).toFixed(1)}` : "—"}</p></Card>
        <Card className="text-center"><p className="text-sm font-medium text-charcoal-500">{p.stats.reviews}</p><p className="ltr-nums mt-2 text-3xl font-bold text-espresso-900">{profile?.rating_count ?? 0}</p></Card>
      </div>

      <Alert tone="neutral">{p.comingSoon}</Alert>
    </>
  );
}
