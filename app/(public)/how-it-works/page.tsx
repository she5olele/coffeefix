import type { Metadata } from "next";
import { PageHeader, Section } from "@/components/layout/PageHeader";
import { LinkButton } from "@/components/ui/Button";
import { getI18n } from "@/lib/i18n";

export async function generateMetadata(): Promise<Metadata> {
  const { t } = await getI18n();
  return { title: t.howItWorks.title };
}

function Steps({ title, steps }: { title: string; steps: string[] }) {
  return (
    <div className="rounded-3xl border border-cream-200 bg-white p-8 shadow-card">
      <h2 className="text-2xl font-bold text-espresso-900">{title}</h2>
      <ol className="mt-6 space-y-4">
        {steps.map((s, i) => (
          <li key={s} className="flex gap-4">
            <span className="ltr-nums flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-cream-100 text-sm font-bold text-espresso-800">{i + 1}</span>
            <p className="pt-1 leading-7 text-charcoal-700">{s}</p>
          </li>
        ))}
      </ol>
    </div>
  );
}

export default async function HowItWorksPage() {
  const { t } = await getI18n();
  const h = t.howItWorks;
  return (
    <>
      <PageHeader title={h.title} intro={h.intro} />
      <Section className="grid gap-6 lg:grid-cols-2">
        <Steps title={h.customerTitle} steps={h.customerSteps} />
        <Steps title={h.technicianTitle} steps={h.technicianSteps} />
      </Section>
      <Section className="grid gap-6 pt-0 md:grid-cols-2">
        <div className="rounded-3xl bg-espresso-800 p-8 text-cream-50">
          <h2 className="text-xl font-bold">{h.pricingTitle}</h2>
          <p className="mt-3 leading-8 text-cream-200/85">{h.pricingBody}</p>
        </div>
        <div className="rounded-3xl bg-cream-100 p-8">
          <h2 className="text-xl font-bold text-espresso-900">{h.paymentTitle}</h2>
          <p className="mt-3 leading-8 text-charcoal-700">{h.paymentBody}</p>
        </div>
      </Section>
      <Section className="flex flex-wrap gap-3 pt-0">
        <LinkButton href="/request-maintenance" variant="accent" size="lg">{t.home.ctaPrimary}</LinkButton>
        <LinkButton href="/become-technician" variant="outline" size="lg">{t.home.techniciansCta}</LinkButton>
      </Section>
    </>
  );
}
