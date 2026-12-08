import type { Metadata } from "next";
import { LegalPage } from "@/components/legal/LegalPage";
import { getI18n } from "@/lib/i18n";

export async function generateMetadata(): Promise<Metadata> {
  const { t } = await getI18n();
  return { title: t.legal.privacy.title };
}

export default async function Page() {
  const { t } = await getI18n();
  return <LegalPage title={t.legal.privacy.title} sections={t.legal.privacy.sections} draftNotice={t.legal.draftNotice} />;
}
