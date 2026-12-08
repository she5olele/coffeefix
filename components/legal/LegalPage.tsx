import { PageHeader, Section } from "@/components/layout/PageHeader";
import { Alert } from "@/components/ui/Card";

type Props = { title: string; sections: { h: string; p: string }[]; draftNotice: string };

export function LegalPage({ title, sections, draftNotice }: Props) {
  return (
    <>
      <PageHeader title={title} />
      <Section className="max-w-3xl space-y-8">
        <Alert tone="warning">{draftNotice}</Alert>
        {sections.map((s) => (
          <section key={s.h}>
            <h2 className="text-lg font-bold text-espresso-900">{s.h}</h2>
            <p className="mt-2 leading-8 text-charcoal-700">{s.p}</p>
          </section>
        ))}
      </Section>
    </>
  );
}
