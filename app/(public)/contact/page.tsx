import type { Metadata } from "next";
import { PageHeader, Section } from "@/components/layout/PageHeader";
import { getI18n } from "@/lib/i18n";
import { getContactSettings } from "@/lib/settings";

export async function generateMetadata(): Promise<Metadata> {
  const { t } = await getI18n();
  return { title: t.contact.title };
}

/** Contact details come from platform_settings (editable by admins). Empty values are shown as "not set". */
export default async function ContactPage() {
  const [{ t, locale }, c] = await Promise.all([getI18n(), getContactSettings()]);
  const waNumber = c.whatsapp?.replace(/[^\d]/g, "");
  const rows = [
    { label: t.contact.email, value: c.email, href: c.email ? `mailto:${c.email}` : undefined, ltr: true },
    { label: t.contact.phone, value: c.phone, href: c.phone ? `tel:${c.phone}` : undefined, ltr: true },
    { label: t.contact.whatsapp, value: c.whatsapp, href: waNumber ? `https://wa.me/${waNumber}` : undefined, ltr: true },
    { label: t.contact.address, value: locale === "en" ? c.address_en ?? c.address_ar : c.address_ar, ltr: false },
  ];
  return (
    <>
      <PageHeader title={t.contact.title} intro={t.contact.intro} />
      <Section className="grid gap-6 lg:grid-cols-[1fr_1fr]">
        <dl className="divide-y divide-cream-200 rounded-3xl border border-cream-200 bg-white shadow-card">
          {rows.map((r) => (
            <div key={r.label} className="flex flex-wrap items-center justify-between gap-2 px-6 py-5">
              <dt className="text-sm text-charcoal-500">{r.label}</dt>
              <dd className={`font-semibold text-espresso-900 ${r.ltr ? "ltr-nums" : ""}`}>
                {r.value ? (r.href ? <a href={r.href} className="hover:text-copper-600">{r.value}</a> : r.value)
                  : <span className="font-normal text-charcoal-500">{t.common.notSet}</span>}
              </dd>
            </div>
          ))}
        </dl>
        <p className="self-start rounded-3xl bg-cream-100 p-6 leading-8 text-charcoal-700">{t.contact.complaintNote}</p>
      </Section>
    </>
  );
}
