"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const {
  BASIC_MODEL_CASCADE,
  ADVANCED_MODEL_CASCADE,
  MODEL_PRICING_PER_1M_USD,
  PLAN_AI_POLICIES,
  resolveThinkingLevel,
  computeVertexCostUsd,
  computeChirpTtsCostUsd,
  usdToEnergyPercent,
  energyPercentToUsd,
} = require("../ai_billing_helpers");
const { computeProportionalCostPercent } = require("../official_dynamic_helpers");

test("Vertex AI model cascades and thinking levels match ESFM 2027 spec", () => {
  assert.deepEqual(BASIC_MODEL_CASCADE, ["gemini-3.1-flash-lite"]);
  assert.deepEqual(ADVANCED_MODEL_CASCADE, [
    "gemini-3.8-flash",
    "gemini-3.5-flash-lite",
    "gemini-3.1-flash-lite",
  ]);

  assert.equal(resolveThinkingLevel("basic", "plain"), "minimal");
  assert.equal(resolveThinkingLevel("basic", "canvas"), "low");
  assert.equal(resolveThinkingLevel("advanced", "plain"), "low");
  assert.equal(resolveThinkingLevel("advanced", "canvas"), "medium");
});

test("MODEL_PRICING_PER_1M_USD matches exact approved Vertex AI rates", () => {
  assert.deepEqual(MODEL_PRICING_PER_1M_USD["gemini-3.1-flash-lite"], {
    input: 0.25,
    cachedInput: 0.025,
    output: 1.5,
  });
  assert.deepEqual(MODEL_PRICING_PER_1M_USD["gemini-3.5-flash-lite"], {
    input: 0.3,
    cachedInput: 0.03,
    output: 2.5,
  });
  assert.deepEqual(MODEL_PRICING_PER_1M_USD["gemini-3.8-flash"], {
    input: 1.5,
    cachedInput: 0.15,
    output: 7.5,
  });
});

test("PLAN_AI_POLICIES budgets, reserves, HD voice and 804 base percents match spec", () => {
  assert.equal(PLAN_AI_POLICIES.free.cycleBudgetUsd, 0.015);
  assert.equal(PLAN_AI_POLICIES.free.cycleHours, 168);
  assert.equal(PLAN_AI_POLICIES.free.hasHdVoice, false);
  assert.equal(PLAN_AI_POLICIES.free.estimatedReserveUsd.plain_basic, 0.0015);

  assert.equal(PLAN_AI_POLICIES.mensual_20bs.cycleBudgetUsd, 0.08);
  assert.equal(PLAN_AI_POLICIES.mensual_20bs.cycleHours, 72);
  assert.equal(PLAN_AI_POLICIES.mensual_20bs.hasHdVoice, false);
  assert.equal(PLAN_AI_POLICIES.mensual_20bs.officialDynamicBasePercent, 2.0);
  assert.equal(PLAN_AI_POLICIES.mensual_20bs.estimatedReserveUsd.canvas_basic, 0.0045);

  assert.equal(PLAN_AI_POLICIES.vitalicio_50bs.cycleBudgetUsd, 0.06);
  assert.equal(PLAN_AI_POLICIES.vitalicio_50bs.cycleType, "daily_bolivia");
  assert.equal(PLAN_AI_POLICIES.vitalicio_50bs.hasHdVoice, true);
  assert.equal(PLAN_AI_POLICIES.vitalicio_50bs.officialDynamicBasePercent, 1.5);
  assert.equal(PLAN_AI_POLICIES.vitalicio_50bs.estimatedReserveUsd.plain_advanced, 0.0065);
  assert.equal(PLAN_AI_POLICIES.vitalicio_50bs.estimatedReserveUsd.canvas_advanced, 0.022);

  assert.equal(PLAN_AI_POLICIES.tutor_vip.cycleBudgetUsd, 0.13);
  assert.equal(PLAN_AI_POLICIES.tutor_vip.cycleType, "daily_bolivia");
  assert.equal(PLAN_AI_POLICIES.tutor_vip.hasHdVoice, true);
  assert.equal(PLAN_AI_POLICIES.tutor_vip.officialDynamicBasePercent, 0.8);
  assert.equal(PLAN_AI_POLICIES.tutor_vip.estimatedReserveUsd.canvas_advanced, 0.022);
});

test("computeVertexCostUsd calculates input, cachedInput, output and thinking tokens accurately", () => {
  // 2000 prompt tokens of which 1000 are cached -> 1000 billable input + 1000 cached
  // 500 output + 300 thinking = 800 output tokens
  const res = computeVertexCostUsd("gemini-3.8-flash", {
    promptTokenCount: 2000,
    cachedContentTokenCount: 1000,
    candidatesTokenCount: 500,
    thoughtsTokenCount: 300,
  });

  // (1000/1e6 * 1.50) + (1000/1e6 * 0.15) + (800/1e6 * 7.50)
  // = 0.0015 + 0.00015 + 0.006 = 0.00765
  assert.equal(res.inputTokens, 1000);
  assert.equal(res.cachedTokens, 1000);
  assert.equal(res.outputTokens, 500);
  assert.equal(res.thinkingTokens, 300);
  assert.equal(res.costUsd, 0.00765);

  // On Plan Completo ($0.06/day): 0.00765 / 0.06 * 100 = 12.75%
  assert.equal(usdToEnergyPercent(res.costUsd, 0.06), 12.75);
});

test("computeChirpTtsCostUsd and 804 pre-made JSON proportional billing work coherently", () => {
  // 300 chars at $30/1M = $0.009
  assert.equal(computeChirpTtsCostUsd(300), 0.009);

  // 804 official dynamic on Plan Completo (base 1.5%) with weightFactor 1.0 -> 1.5% = $0.0009
  const pct = computeProportionalCostPercent(
    PLAN_AI_POLICIES.vitalicio_50bs.officialDynamicBasePercent,
    1.0
  );
  assert.equal(pct, 1.5);
  assert.equal(energyPercentToUsd(pct, PLAN_AI_POLICIES.vitalicio_50bs.cycleBudgetUsd), 0.0009);
});
