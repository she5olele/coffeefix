import type { Metadata } from "next";
import { PageHeader, Section } from "@/components/layout/PageHeader";
import { getI18n } from "@/lib/i18n";

export async function generateMetadata(): Promise<Metadata> {
  const { t } = await getI18n();
  return { title: t.about.title };
}

export default async function AboutPage() {
  const { t } = await getI18n();
  const [first, ...rest] = t.about.paragraphs;
  return (
    <>
      <PageHeader title={t.about.title} intro={first} />
      <Section className="max-w-3xl space-y-5">
        {rest.map((p) => <p key={p} className="text-lg leading-9 text-charcoal-700">{p}</p>)}
      </Section>
      <Section className="pt-0">
        <h2 className="text-2xl font-bold text-espresso-900">{t.about.valuesTitle}</h2>
        <dl className="mt-6 grid gap-4 md:grid-cols-3">
          {t.about.values.map((v) => (
            <div key={v.title} className="rounded-2xl border border-cream-200 bg-white p-6 shadow-card">
              <dt className="font-semibold text-espresso-900">{v.title}</dt>
              <dd className="mt-2 text-sm leading-7 text-charcoal-700">{v.body}</dd>
            </div>
          ))}
        </dl>
      </Section>
    </>
  );
}
