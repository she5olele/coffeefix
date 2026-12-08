import type { Metadata } from "next";
import Link from "next/link";
import { PageHeader, Section } from "@/components/layout/PageHeader";
import { LinkButton } from "@/components/ui/Button";
import { Badge } from "@/components/ui/Card";
import { getI18n } from "@/lib/i18n";
import { getCurrentUser, homePathFor } from "@/lib/auth";

export async function generateMetadata(): Promise<Metadata> {
  const { t } = await getI18n();
  return { title: t.requestPage.title };
}

const urgencyTone = { emergency: "danger", urgent: "warning", normal: "neutral" } as const;

export default async function RequestMaintenancePage() {
  const [{ t }, user] = await Promise.all([getI18n(), getCurrentUser()]);
  const r = t.requestPage;
  return (
    <>
      <PageHeader title={r.title} intro={r.intro}>
        <div className="mt-8 flex flex-wrap items-center gap-4">
          {user ? (
            <LinkButton href={homePathFor(user.role)} variant="accent" size="lg">{r.ctaSignedIn}</LinkButton>
          ) : (
            <>
              <LinkButton href="/sign-up?type=customer" variant="accent" size="lg">{r.ctaSignedOut}</LinkButton>
              <Link href="/sign-in?next=/customer" className="text-sm font-semibold text-copper-600 hover:underline">{r.haveAccount}</Link>
            </>
          )}
        </div>
      </PageHeader>
      <Section>
        <ol className="grid gap-4 md:grid-cols-5">
          {r.steps.map((s, i) => (
            <li key={s.title} className="rounded-2xl border border-cream-200 bg-white p-5 shadow-card">
              <span className="ltr-nums text-sm font-bold text-copper-500">0{i + 1}</span>
              <h2 className="mt-2 font-semibold text-espresso-900">{s.title}</h2>
              <p className="mt-2 text-sm leading-7 text-charcoal-700">{s.body}</p>
            </li>
          ))}
        </ol>
      </Section>
      <Section className="pt-0">
        <h2 className="text-2xl font-bold text-espresso-900">{r.urgencyTitle}</h2>
        <ul className="mt-6 grid gap-4 md:grid-cols-3">
          {r.urgency.map((u) => (
            <li key={u.key} className="rounded-2xl bg-cream-100 p-5">
              <Badge tone={urgencyTone[u.key as keyof typeof urgencyTone]}>{u.title}</Badge>
              <p className="mt-3 text-sm leading-7 text-charcoal-700">{u.body}</p>
            </li>
          ))}
        </ul>
      </Section>
    </>
  );
}
