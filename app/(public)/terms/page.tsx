import type { Metadata } from "next";
import { LegalPage } from "@/components/legal/LegalPage";
import { getI18n } from "@/lib/i18n";

export async function generateMetadata(): Promise<Metadata> {
  const { t } = await getI18n();
  return { title: t.legal.terms.title };
}

export default async function Page() {
  const { t } = await getI18n();
  return <LegalPage title={t.legal.terms.title} sections={t.legal.terms.sections} draftNotice={t.legal.draftNotice} />;
}
