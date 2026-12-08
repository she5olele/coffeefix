import type { Metadata } from "next";
import { PageHeader, Section } from "@/components/layout/PageHeader";
import { LinkButton } from "@/components/ui/Button";
import { getI18n } from "@/lib/i18n";

export async function generateMetadata(): Promise<Metadata> {
  const { t } = await getI18n();
  return { title: t.becomeTechnician.title };
}

export default async function BecomeTechnicianPage() {
  const { t } = await getI18n();
  const b = t.becomeTechnician;
  return (
    <>
      <PageHeader title={b.title} intro={b.intro}>
        <div className="mt-8 flex flex-wrap gap-3">
          <LinkButton href="/sign-up?type=technician" variant="accent" size="lg">{b.ctaIndividual}</LinkButton>
          <LinkButton href="/sign-up?type=company_manager" variant="outline" size="lg">{b.ctaCompany}</LinkButton>
        </div>
      </PageHeader>
      <Section>
        <h2 className="text-2xl font-bold text-espresso-900">{b.benefitsTitle}</h2>
        <dl className="mt-6 grid gap-4 md:grid-cols-2 lg:grid-cols-4">
          {t.home.techniciansBenefits.map((x) => (
            <div key={x.title} className="rounded-2xl border border-cream-200 bg-white p-5 shadow-card">
              <dt className="font-semibold text-espresso-900">{x.title}</dt>
              <dd className="mt-2 text-sm leading-7 text-charcoal-700">{x.body}</dd>
            </div>
          ))}
        </dl>
      </Section>
      <Section className="grid gap-6 pt-0 lg:grid-cols-2">
        <div className="rounded-3xl bg-cream-100 p-8">
          <h2 className="text-xl font-bold text-espresso-900">{b.requirementsTitle}</h2>
          <ul className="mt-5 list-disc space-y-2 ps-5 leading-7 text-charcoal-700">
            {b.requirements.map((r) => <li key={r}>{r}</li>)}
          </ul>
        </div>
        <div className="rounded-3xl bg-cream-100 p-8">
          <h2 className="text-xl font-bold text-espresso-900">{b.processTitle}</h2>
          <ol className="mt-5 list-decimal space-y-2 ps-5 leading-7 text-charcoal-700">
            {b.process.map((r) => <li key={r}>{r}</li>)}
          </ol>
        </div>
      </Section>
      <Section className="pt-0">
        <div className="rounded-3xl bg-espresso-800 p-8 text-cream-50">
          <h2 className="text-xl font-bold">{b.commissionTitle}</h2>
          <p className="mt-3 max-w-3xl leading-8 text-cream-200/85">{b.commissionBody}</p>
        </div>
      </Section>
    </>
  );
}
