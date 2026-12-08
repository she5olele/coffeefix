import { test } from "node:test";
import assert from "node:assert/strict";
import { toPiastres, fromPiastres, applyRate, computeCommission, formatEGP } from "../../lib/money.ts";

test("piastres round-trip", () => {
  assert.equal(toPiastres("1,000"), 100000);
  assert.equal(toPiastres(500), 50000);
  assert.equal(fromPiastres(138000), 1380);
});

test("applyRate is half-up on labor", () => {
  assert.equal(applyRate(100000, 0.12), 12000); // 1000 * 12% = 120.00
  assert.equal(applyRate(12345, 0.12), 1481);   // 123.45 * 12% = 14.814 -> 14.81
  assert.equal(applyRate(0, 0.12), 0);
});

test("brief example: 12% of 1,000 labor, 500 parts", () => {
  const labor = toPiastres(1000), parts = toPiastres(500);
  const invoice = labor + parts;
  const { commission, technicianNet } = computeCommission({ laborPiastres: labor, invoiceTotalPiastres: invoice, rate: 0.12 });
  assert.equal(fromPiastres(commission), 120);
  assert.equal(fromPiastres(technicianNet), 1380);
});

test("commission ignores non-labor (inspection only -> zero)", () => {
  const { commission, technicianNet } = computeCommission({ laborPiastres: 0, invoiceTotalPiastres: toPiastres(300), rate: 0.12 });
  assert.equal(commission, 0);
  assert.equal(fromPiastres(technicianNet), 300);
});

test("invalid rate rejected", () => {
  assert.throws(() => applyRate(1000, 1.5), /invalid_rate/);
});

test("formatEGP renders a number", () => {
  assert.match(formatEGP(1380, "en"), /1,380/);
});
