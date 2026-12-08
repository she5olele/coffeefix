import type { Metadata } from "next";
import { PageHeader, Section } from "@/components/layout/PageHeader";
import { TechnicianCard } from "@/components/technicians/TechnicianCard";
import { Select } from "@/components/ui/Field";
import { Button } from "@/components/ui/Button";
import { getI18n, localName } from "@/lib/i18n";
import { asUuid, getAreas, getCategoryTree, getDirectory } from "@/lib/data/public";

export async function generateMetadata(): Promise<Metadata> {
  const { t } = await getI18n();
  return { title: t.technicians.title };
}

type SearchParams = Promise<{ category?: string; area?: string }>;

export default async function TechniciansPage({ searchParams }: { searchParams: SearchParams }) {
  const sp = await searchParams;
  const category = asUuid(sp.category);
  const area = asUuid(sp.area);
  const [{ t, locale }, categories, areas, technicians] = await Promise.all([
    getI18n(), getCategoryTree(), getAreas(), getDirectory(category, area),
  ]);
  const x = t.technicians;
  return (
    <>
      <PageHeader title={x.title} intro={x.intro} />
      <Section>
        <form method="get" className="grid gap-3 rounded-2xl border border-cream-200 bg-white p-4 shadow-card sm:grid-cols-[1fr_1fr_auto] sm:items-end">
          <label className="space-y-1.5 text-sm font-medium text-charcoal-700">
            <span>{x.filterCategory}</span>
            <Select name="category" defaultValue={category ?? ""}>
              <option value="">{x.all}</option>
              {categories.map((c) => <option key={c.id} value={c.id}>{localName(c, locale)}</option>)}
            </Select>
          </label>
          <label className="space-y-1.5 text-sm font-medium text-charcoal-700">
            <span>{x.filterArea}</span>
            <Select name="area" defaultValue={area ?? ""}>
              <option value="">{x.all}</option>
              {areas.map((a) => <option key={a.id} value={a.id}>{localName(a, locale)}</option>)}
            </Select>
          </label>
          <Button type="submit" variant="primary">{x.apply}</Button>
        </form>

        {technicians.length === 0 ? (
          <p className="mt-8 rounded-2xl border border-dashed border-cream-300 bg-white/60 p-8 text-center text-charcoal-700">{x.empty}</p>
        ) : (
          <ul className="mt-8 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
            {technicians.map((tech) => <li key={tech.technician_id}><TechnicianCard t={t} tech={tech} /></li>)}
          </ul>
        )}
        <p className="mt-8 text-sm text-charcoal-500">{x.howToHire}</p>
      </Section>
    </>
  );
}
