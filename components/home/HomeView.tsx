import Link from "next/link";
import { LinkButton } from "@/components/ui/Button";
import { CategoryIcon, EspressoMachineArt } from "@/components/brand/Illustrations";
import { TechnicianCard } from "@/components/technicians/TechnicianCard";
import type { Dictionary, Locale } from "@/lib/i18n";
import type { Category, DirectoryEntry, Testimonial } from "@/lib/data/public";

type Props = {
  t: Dictionary;
  locale: Locale;
  categories: Category[];
  technicians: DirectoryEntry[];
  testimonials: Testimonial[];
  signedIn: boolean;
};

function Check() {
  return (
    <svg viewBox="0 0 20 20" className="mt-0.5 h-5 w-5 shrink-0 text-copper-400" aria-hidden="true">
      <path d="M5 10.5l3 3 7-7" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  );
}

export function HomeView({ t, locale, categories, technicians, testimonials, signedIn }: Props) {
  const h = t.home;
  const requestHref = signedIn ? "/request-maintenance" : "/sign-up?type=customer";
  return (
    <>
      {/* 1–2. Hero + main call to action */}
      <section className="relative overflow-hidden bg-gradient-to-b from-espresso-900 via-espresso-900 to-espresso-800 text-cream-50">
        <div className="pointer-events-none absolute -end-32 -top-40 h-[560px] w-[560px] rounded-full bg-copper-500/25 blur-3xl" />
        <div className="pointer-events-none absolute -start-40 bottom-[-12rem] h-[460px] w-[460px] rounded-full bg-copper-400/15 blur-3xl" />
        <div className="relative mx-auto grid max-w-7xl items-center gap-12 px-4 py-16 sm:px-6 md:py-24 lg:grid-cols-[1.1fr_0.9fr]">
          <div>
            <p className="inline-flex items-center gap-2 rounded-full bg-cream-50/10 px-3.5 py-1.5 text-sm font-medium text-copper-300 ring-1 ring-inset ring-cream-50/15">
              <span className="h-1.5 w-1.5 rounded-full bg-copper-400" aria-hidden="true" />
              {h.eyebrow}
            </p>
            <h1 className="mt-5 text-4xl font-bold leading-[1.22] tracking-tight sm:text-5xl lg:text-[3.4rem]">{h.heroTitle}</h1>
            <p className="mt-6 max-w-xl text-lg leading-8 text-cream-200/85">{h.heroSubtitle}</p>
            <div className="mt-9 flex flex-wrap gap-3">
              <LinkButton href={requestHref} variant="accent" size="lg" className="shadow-lg shadow-copper-500/30">{h.ctaPrimary}</LinkButton>
              <LinkButton href="/how-it-works" variant="light" size="lg" className="!bg-cream-50/5 !text-cream-50 ring-1 ring-inset ring-cream-50/30 backdrop-blur hover:!bg-cream-50/15">
                {h.ctaSecondary}
              </LinkButton>
            </div>
            <ul className="mt-10 grid gap-3 text-sm text-cream-200/90">
              {h.trust.map((x) => (
                <li key={x} className="flex gap-2.5"><Check />{x}</li>
              ))}
            </ul>
          </div>
          <div className="mx-auto w-full max-w-md lg:max-w-none">
            <div className="rounded-[2rem] bg-gradient-to-br from-cream-50 to-cream-100 p-6 shadow-2xl shadow-black/40 ring-1 ring-cream-50/10 sm:p-10">
              <EspressoMachineArt className="h-auto w-full" />
            </div>
          </div>
        </div>
      </section>

      {/* 3. Equipment categories */}
      <section className="mx-auto max-w-7xl px-4 py-18 sm:px-6">
        <div className="max-w-2xl">
          <h2 className="text-3xl font-bold text-espresso-900">{h.categoriesTitle}</h2>
          <p className="mt-3 text-charcoal-700">{h.categoriesSubtitle}</p>
        </div>
        <ul className="mt-10 grid gap-4 sm:grid-cols-2 lg:grid-cols-5">
          {categories.map((c) => (
            <li key={c.id}>
              <Link
                href={`/equipment#${c.slug}`}
                className="group flex h-full flex-col rounded-2xl border border-cream-200 bg-white p-5 shadow-card transition duration-200 hover:-translate-y-1 hover:border-copper-300 hover:shadow-[0_18px_42px_-18px_rgb(46_16_101_/_0.32)] focus-visible:-translate-y-1"
              >
                <span className="inline-flex h-14 w-14 items-center justify-center rounded-xl bg-gradient-to-br from-cream-100 to-copper-100 text-espresso-700 transition-colors group-hover:from-copper-100 group-hover:to-copper-300/60 group-hover:text-espresso-900">
                  <CategoryIcon slug={c.slug} className="h-8 w-8" />
                </span>
                <span className="mt-4 font-semibold text-espresso-900">{locale === "en" ? c.name_en : c.name_ar}</span>
                <span className="mt-1 text-xs leading-6 text-charcoal-500">
                  {c.children.slice(0, 3).map((s) => (locale === "en" ? s.name_en : s.name_ar)).join(" · ")}
                </span>
              </Link>
            </li>
          ))}
        </ul>
      </section>

      {/* 4. How it works */}
      <section className="bg-cream-100">
        <div className="mx-auto max-w-7xl px-4 py-18 sm:px-6">
          <h2 className="text-3xl font-bold text-espresso-900">{h.howTitle}</h2>
          <ol className="mt-10 grid gap-5 md:grid-cols-2 lg:grid-cols-4">
            {h.steps.map((s, i) => (
              <li key={s.title} className="relative rounded-2xl bg-white p-6 shadow-card transition duration-200 hover:shadow-lift">
                <span className="ltr-nums flex h-11 w-11 items-center justify-center rounded-xl bg-gradient-to-br from-espresso-800 to-copper-600 text-sm font-bold text-cream-50 shadow-sm">
                  {i + 1}
                </span>
                <h3 className="mt-4 font-semibold text-espresso-900">{s.title}</h3>
                <p className="mt-2 text-sm leading-7 text-charcoal-700">{s.body}</p>
              </li>
            ))}
          </ol>
        </div>
      </section>

      {/* 5–6. Benefits for coffee shops and for technicians */}
      <section className="mx-auto grid max-w-7xl gap-6 px-4 py-18 sm:px-6 lg:grid-cols-2">
        <div className="rounded-3xl border border-cream-200 bg-white p-8 shadow-card">
          <h2 className="text-2xl font-bold text-espresso-900">{h.customersTitle}</h2>
          <dl className="mt-6 grid gap-5 sm:grid-cols-2">
            {h.customersBenefits.map((b) => (
              <div key={b.title}>
                <dt className="font-semibold text-espresso-800">{b.title}</dt>
                <dd className="mt-1 text-sm leading-7 text-charcoal-700">{b.body}</dd>
              </div>
            ))}
          </dl>
          <LinkButton href={requestHref} variant="primary" className="mt-8">{h.ctaPrimary}</LinkButton>
        </div>
        <div className="rounded-3xl bg-espresso-800 p-8 text-cream-50">
          <h2 className="text-2xl font-bold">{h.techniciansTitle}</h2>
          <dl className="mt-6 grid gap-5 sm:grid-cols-2">
            {h.techniciansBenefits.map((b) => (
              <div key={b.title}>
                <dt className="font-semibold text-copper-300">{b.title}</dt>
                <dd className="mt-1 text-sm leading-7 text-cream-200/85">{b.body}</dd>
              </div>
            ))}
          </dl>
          <LinkButton href="/become-technician" variant="accent" className="mt-8">{h.techniciansCta}</LinkButton>
        </div>
      </section>

      {/* 7. Verified technician profiles (live data; empty state until approvals exist) */}
      <section className="bg-cream-100">
        <div className="mx-auto max-w-7xl px-4 py-18 sm:px-6">
          <div className="flex flex-wrap items-end justify-between gap-4">
            <div className="max-w-2xl">
              <h2 className="text-3xl font-bold text-espresso-900">{h.verifiedTitle}</h2>
              <p className="mt-3 text-charcoal-700">{h.verifiedSubtitle}</p>
            </div>
            {technicians.length > 0 ? (
              <Link href="/technicians" className="text-sm font-semibold text-copper-600 hover:underline">{t.common.seeAll}</Link>
            ) : null}
          </div>
          {technicians.length > 0 ? (
            <ul className="mt-8 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
              {technicians.slice(0, 3).map((tech) => (
                <li key={tech.technician_id}><TechnicianCard t={t} tech={tech} /></li>
              ))}
            </ul>
          ) : (
            <p className="mt-8 rounded-2xl border border-dashed border-cream-300 bg-white/60 p-6 text-sm text-charcoal-700">
              {h.verifiedEmpty}
            </p>
          )}
        </div>
      </section>

      {/* 8. Testimonials — rendered only when real published reviews exist */}
      {testimonials.length > 0 ? (
        <section className="mx-auto max-w-7xl px-4 py-18 sm:px-6">
          <h2 className="text-3xl font-bold text-espresso-900">{h.testimonialsTitle}</h2>
          <ul className="mt-8 grid gap-4 md:grid-cols-3">
            {testimonials.slice(0, 3).map((r) => (
              <li key={r.review_id} className="rounded-2xl border border-cream-200 bg-white p-6 shadow-card">
                <p className="text-copper-500" aria-label={`${r.overall}/5`}>{"★".repeat(r.overall)}<span className="text-cream-300">{"★".repeat(5 - r.overall)}</span></p>
                <blockquote className="mt-3 leading-8 text-charcoal-900">“{r.comment}”</blockquote>
                <p className="mt-4 text-xs text-charcoal-500">
                  {t.auth.businessTypes[r.business_type as keyof typeof t.auth.businessTypes] ?? r.business_type}
                </p>
              </li>
            ))}
          </ul>
        </section>
      ) : null}

      {/* 9. FAQ */}
      <section className="mx-auto max-w-4xl px-4 py-18 sm:px-6">
        <h2 className="text-3xl font-bold text-espresso-900">{h.faqTitle}</h2>
        <div className="mt-8 divide-y divide-cream-200 rounded-2xl border border-cream-200 bg-white">
          {t.faq.items.slice(0, 5).map((f) => (
            <details key={f.q} className="group p-5">
              <summary className="flex cursor-pointer list-none items-center justify-between gap-4 font-semibold text-espresso-900">
                {f.q}
                <span className="text-copper-500 transition group-open:rotate-45" aria-hidden="true">+</span>
              </summary>
              <p className="mt-3 text-sm leading-7 text-charcoal-700">{f.a}</p>
            </details>
          ))}
        </div>
        <Link href="/faq" className="mt-5 inline-block text-sm font-semibold text-copper-600 hover:underline">{h.faqMore}</Link>
      </section>

      {/* Closing call to action */}
      <section className="px-4 pb-18 sm:px-6">
        <div className="mx-auto flex max-w-7xl flex-col items-start justify-between gap-6 rounded-3xl bg-copper-500 px-8 py-10 text-white md:flex-row md:items-center">
          <div>
            <h2 className="text-2xl font-bold">{h.finalTitle}</h2>
            <p className="mt-2 text-white/85">{h.finalBody}</p>
          </div>
          <LinkButton href={requestHref} variant="primary" size="lg">{h.ctaPrimary}</LinkButton>
        </div>
      </section>
    </>
  );
}
