import type { Metadata } from "next";
import { PageHeader, Section } from "@/components/layout/PageHeader";
import { getI18n } from "@/lib/i18n";

export async function generateMetadata(): Promise<Metadata> {
  const { t } = await getI18n();
  return { title: t.faq.title };
}

export default async function FaqPage() {
  const { t } = await getI18n();
  return (
    <>
      <PageHeader title={t.faq.title} />
      <Section className="max-w-4xl">
        <div className="divide-y divide-cream-200 rounded-2xl border border-cream-200 bg-white">
          {t.faq.items.map((f) => (
            <details key={f.q} className="group p-5">
              <summary className="flex cursor-pointer list-none items-center justify-between gap-4 font-semibold text-espresso-900">
                {f.q}
                <span className="text-copper-500 transition group-open:rotate-45" aria-hidden="true">+</span>
              </summary>
              <p className="mt-3 leading-8 text-charcoal-700">{f.a}</p>
            </details>
          ))}
        </div>
      </Section>
    </>
  );
}
