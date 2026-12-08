import type { Metadata } from "next";
import { PageHeader, Section } from "@/components/layout/PageHeader";
import { CategoryIcon } from "@/components/brand/Illustrations";
import { LinkButton } from "@/components/ui/Button";
import { getI18n, localName } from "@/lib/i18n";
import { getCategoryTree } from "@/lib/data/public";

export async function generateMetadata(): Promise<Metadata> {
  const { t } = await getI18n();
  return { title: t.equipmentPage.title };
}

export default async function EquipmentPage() {
  const [{ t, locale }, categories] = await Promise.all([getI18n(), getCategoryTree()]);
  return (
    <>
      <PageHeader title={t.equipmentPage.title} intro={t.equipmentPage.intro} />
      <Section className="space-y-6">
        {categories.map((c) => (
          <article key={c.id} id={c.slug} className="scroll-mt-24 rounded-3xl border border-cream-200 bg-white p-6 shadow-card sm:p-8">
            <div className="flex items-center gap-4">
              <span className="flex h-14 w-14 items-center justify-center rounded-xl bg-cream-100 text-espresso-800">
                <CategoryIcon slug={c.slug} className="h-8 w-8" />
              </span>
              <h2 className="text-xl font-bold text-espresso-900">{localName(c, locale)}</h2>
            </div>
            <ul className="mt-5 grid gap-2 sm:grid-cols-2 lg:grid-cols-3">
              {c.children.map((s) => (
                <li key={s.id} className="rounded-xl bg-cream-50 px-4 py-3 text-sm text-charcoal-700">{localName(s, locale)}</li>
              ))}
            </ul>
            <LinkButton href="/request-maintenance" variant="outline" size="sm" className="mt-5">{t.equipmentPage.requestCta}</LinkButton>
          </article>
        ))}
      </Section>
    </>
  );
}
