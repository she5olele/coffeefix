/** Money helpers. Amounts are EGP with 2 decimals; arithmetic is done in integer piastres
 *  so 0.1 + 0.2 style float errors never reach an invoice. The database (numeric(12,2))
 *  is the source of truth for stored amounts; these helpers mirror its rules for display and forms. */

export type Piastres = number; // integer

export function toPiastres(egp: number | string): Piastres {
  const n = typeof egp === "string" ? Number(egp.replace(/[,\s]/g, "")) : egp;
  if (!Number.isFinite(n)) throw new Error("invalid_amount");
  return Math.round(n * 100);
}

export function fromPiastres(p: Piastres): number {
  return p / 100;
}

/** Half-up rounding of piastres × rate, matching Postgres round(numeric, 2) for positive amounts. */
export function applyRate(base: Piastres, rate: number): Piastres {
  if (!Number.isInteger(base) || base < 0) throw new Error("invalid_amount");
  if (!(rate >= 0 && rate <= 1)) throw new Error("invalid_rate");
  // Work in basis points of a piastre to avoid binary float drift: rate has at most 4 decimals.
  const rateBp = Math.round(rate * 10000);
  return Math.floor((base * rateBp + 5000) / 10000);
}

export type CommissionInput = { laborPiastres: Piastres; invoiceTotalPiastres: Piastres; rate: number };
export type CommissionResult = { commission: Piastres; technicianNet: Piastres };

/** Commission is charged on labor only. Inspection fees, spare parts, transport and other costs are excluded. */
export function computeCommission({ laborPiastres, invoiceTotalPiastres, rate }: CommissionInput): CommissionResult {
  const commission = applyRate(laborPiastres, rate);
  return { commission, technicianNet: invoiceTotalPiastres - commission };
}

export function formatEGP(amount: number | string, locale: "ar" | "en" = "ar"): string {
  const n = typeof amount === "string" ? Number(amount) : amount;
  return new Intl.NumberFormat(locale === "ar" ? "ar-EG" : "en-EG", {
    style: "currency",
    currency: "EGP",
    minimumFractionDigits: 0,
    maximumFractionDigits: 2,
  }).format(n);
}
