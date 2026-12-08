import { Badge } from "@/components/ui/Card";
import type { Dictionary } from "@/lib/i18n";
import type { DirectoryEntry } from "@/lib/data/public";

/** Verified, public-safe technician summary (no contact details). */
export function TechnicianCard({ t, tech }: { t: Dictionary; tech: DirectoryEntry }) {
  const initials = tech.display_name.trim().slice(0, 1);
  return (
    <article className="flex h-full flex-col rounded-2xl border border-cream-200 bg-white p-5 shadow-card">
      <div className="flex items-start gap-3">
        <span className="flex h-12 w-12 shrink-0 items-center justify-center rounded-full bg-espresso-800 text-lg font-bold text-cream-50" aria-hidden="true">
          {initials}
        </span>
        <div className="min-w-0 flex-1">
          <h3 className="truncate font-semibold text-espresso-900">{tech.display_name}</h3>
          {tech.company_name ? <p className="truncate text-xs text-charcoal-500">{tech.company_name}</p> : null}
          <div className="mt-2 flex flex-wrap gap-1.5">
            <Badge tone="success">✓ {t.technicians.verified}</Badge>
            <Badge tone={tech.is_available ? "copper" : "neutral"}>
              {tech.is_available ? t.technicians.available : t.technicians.unavailable}
            </Badge>
          </div>
        </div>
      </div>
      <dl className="mt-5 grid grid-cols-3 gap-2 border-t border-cream-200 pt-4 text-center">
        <div>
          <dt className="text-[11px] text-charcoal-500">{t.technicians.reviews}</dt>
          <dd className="ltr-nums mt-1 font-bold text-espresso-900">
            {tech.rating_count > 0 ? `★ ${Number(tech.rating_avg).toFixed(1)}` : "—"}
          </dd>
        </div>
        <div>
          <dt className="text-[11px] text-charcoal-500">{t.technicians.jobs}</dt>
          <dd className="ltr-nums mt-1 font-bold text-espresso-900">{tech.jobs_completed}</dd>
        </div>
        <div>
          <dt className="text-[11px] text-charcoal-500">{t.technicians.years}</dt>
          <dd className="ltr-nums mt-1 font-bold text-espresso-900">{tech.years_experience ?? "—"}</dd>
        </div>
      </dl>
      {tech.rating_count === 0 ? <p className="mt-3 text-xs text-charcoal-500">{t.technicians.noRatings}</p> : null}
      {tech.areas.length > 0 ? (
        <p className="mt-3 line-clamp-2 text-xs leading-6 text-charcoal-700">{tech.areas.join(" · ")}</p>
      ) : null}
    </article>
  );
}
