import { setAvailability } from "@/app/(portal)/actions";
import type { Dictionary } from "@/lib/i18n/dictionaries/ar";

/** Progressive-enhancement toggle: a plain form button, works without JS. */
export function AvailabilityToggle({ p, available, locked }: { p: Dictionary["portal"]["technician"]; available: boolean; locked: boolean }) {
  if (locked) return <p className="text-sm text-charcoal-500">{p.availabilityLocked}</p>;
  return (
    <form action={setAvailability} className="flex items-center gap-3">
      <input type="hidden" name="available" value={(!available).toString()} />
      <span className={`inline-flex items-center gap-2 text-sm font-medium ${available ? "text-success-600" : "text-charcoal-500"}`}>
        <span className={`h-2.5 w-2.5 rounded-full ${available ? "bg-success-600" : "bg-charcoal-300"}`} aria-hidden="true" />
        {available ? p.availableNow : p.notAvailable}
      </span>
      <button type="submit" className="rounded-lg border border-espresso-800/20 px-3 py-1.5 text-sm font-semibold text-espresso-800 hover:bg-cream-100">
        {available ? p.makeUnavailable : p.makeAvailable}
      </button>
    </form>
  );
}
