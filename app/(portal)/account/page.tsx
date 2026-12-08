import type { Metadata } from "next";
import { PortalHeading } from "@/components/portal/PortalShell";
import { AccountForm } from "@/components/portal/AccountForm";
import { Card } from "@/components/ui/Card";
import { getI18n } from "@/lib/i18n";
import { requireUser } from "@/lib/auth";

export async function generateMetadata(): Promise<Metadata> {
  const { t } = await getI18n();
  return { title: t.portal.account.title };
}

export default async function AccountPage() {
  const [{ t, locale }, user] = await Promise.all([getI18n(), requireUser()]);
  return (
    <>
      <PortalHeading title={t.portal.account.title} subtitle={user.email ?? undefined} />
      <Card className="max-w-lg">
        <AccountForm t={t} locale={locale} defaults={{ fullName: user.fullName, phone: user.phone ?? "" }} />
      </Card>
    </>
  );
}
