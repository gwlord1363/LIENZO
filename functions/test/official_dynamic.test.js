"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const {
  computeOfficialWeightFactor,
  normalizeOfficialPreguntaId,
  resolveOfficialPersistencePolicy,
  computeProportionalCostPercent,
  sanitizeOfficialDynamicPayload,
  FREE_OFFICIAL_WEEKLY_LIMIT,
  FREE_OFFICIAL_CYCLE_HOURS,
} = require("../official_dynamic_helpers");
const { computeWeightFactor } = require("../../scripts/upload_dinamicas_2026");

test("computeOfficialWeightFactor clamps smoothly within [0.50, 1.45] and matches upload script", () => {
  // Very light 1-card dynamic -> floor 0.50
  assert.equal(computeOfficialWeightFactor(700, 1), 0.5);
  assert.equal(computeWeightFactor(700, 1), 0.5);

  // Mid standard 3-card dynamic (~2400 B) -> 1.00
  assert.equal(computeOfficialWeightFactor(2400, 3), 1.0);
  assert.equal(computeWeightFactor(2400, 3), 1.0);

  // Typical 3-card dynamic (3272 B) -> 1.218
  assert.equal(computeOfficialWeightFactor(3272, 3), 1.218);
  assert.equal(computeWeightFactor(3272, 3), 1.218);

  // Extended reading 5-card dynamic (6125 B) -> ceiling 1.45
  assert.equal(computeOfficialWeightFactor(6125, 5), 1.45);
  assert.equal(computeWeightFactor(6125, 5), 1.45);
});

test("normalizeOfficialPreguntaId validates q2026_001..q2026_804 and rejects out-of-range/traversal", () => {
  assert.equal(normalizeOfficialPreguntaId("q2026_001", null), "q2026_001");
  assert.equal(normalizeOfficialPreguntaId("Q2026_100", null), "q2026_100");
  assert.equal(normalizeOfficialPreguntaId("q2026_804", null), "q2026_804");
  assert.equal(normalizeOfficialPreguntaId(null, 1), "q2026_001");
  assert.equal(normalizeOfficialPreguntaId(null, "804"), "q2026_804");

  // Invalid IDs and path traversal attempts
  assert.equal(normalizeOfficialPreguntaId("q2026_000", null), null);
  assert.equal(normalizeOfficialPreguntaId("q2026_805", null), null);
  assert.equal(normalizeOfficialPreguntaId("../secret", null), null);
  assert.equal(normalizeOfficialPreguntaId("manifest_2026", null), null);
  assert.equal(normalizeOfficialPreguntaId(null, 0), null);
  assert.equal(normalizeOfficialPreguntaId(null, 805), null);
});

test("resolveOfficialPersistencePolicy enforces encrypted_offline ONLY for 50 Bs and 100 Bs", () => {
  assert.equal(resolveOfficialPersistencePolicy("vitalicio_50bs"), "encrypted_offline");
  assert.equal(resolveOfficialPersistencePolicy("tutor_vip"), "encrypted_offline");
  assert.equal(resolveOfficialPersistencePolicy("mensual_20bs"), "ram_only");
  assert.equal(resolveOfficialPersistencePolicy("free"), "ram_only");
  assert.equal(resolveOfficialPersistencePolicy("unknown"), "ram_only");
});

test("computeProportionalCostPercent scales accurately across all paid tiers", () => {
  // 19 Bs (base 4.0%): 0.50x -> 2.0%, 1.45x -> 5.8%
  assert.equal(computeProportionalCostPercent(4.0, 0.5), 2.0);
  assert.equal(computeProportionalCostPercent(4.0, 1.45), 5.8);

  // 50 Bs (base 2.5%): 0.50x -> 1.25%, 1.45x -> 3.63%
  assert.equal(computeProportionalCostPercent(2.5, 0.5), 1.25);
  assert.equal(computeProportionalCostPercent(2.5, 1.45), 3.63);

  // 100 Bs (base 1.4%): 0.50x -> 0.7%, 1.45x -> 2.03%
  assert.equal(computeProportionalCostPercent(1.4, 0.5), 0.7);
  assert.equal(computeProportionalCostPercent(1.4, 1.45), 2.03);

  // Free weekly constants
  assert.equal(FREE_OFFICIAL_WEEKLY_LIMIT, 3);
  assert.equal(FREE_OFFICIAL_CYCLE_HOURS, 168);
});

test("sanitizeOfficialDynamicPayload replaces Robo and Robo-Bot with KAI across all scenes", () => {
  const raw = {
    t: "Prueba Robo-Bot",
    f: [
      {
        c: "Explicación guiada por Robo-Bot",
        ch: "Robo|tutor|m|explain|book|¡Observa!",
        cards: [{ label: "Robo", title: "RoboBot" }],
      },
    ],
  };
  const clean = sanitizeOfficialDynamicPayload(raw);
  assert.equal(clean.t, "Prueba KAI");
  assert.equal(clean.f[0].c, "Explicación guiada por KAI");
  assert.equal(clean.f[0].ch, "KAI|tutor|m|explain|book|¡Observa!");
  assert.equal(clean.f[0].cards[0].label, "KAI");
  assert.equal(clean.f[0].cards[0].title, "KAI");
});
