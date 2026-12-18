"use strict";

const BASIC_MODEL_CASCADE = ["gemini-3.1-flash-lite"];
const ADVANCED_MODEL_CASCADE = [
  "gemini-3.8-flash",
  "gemini-3.5-flash-lite",
  "gemini-3.1-flash-lite",
];

// Tarifas vigentes por 1,000,000 tokens en USD (Vertex AI).
// `output` aplica a outputTokens + thinkingTokens.
const MODEL_PRICING_PER_1M_USD = {
  "gemini-3.1-flash-lite": { input: 0.25, cachedInput: 0.025, output: 1.50 },
  "gemini-3.5-flash-lite": { input: 0.30, cachedInput: 0.030, output: 2.50 },
  "gemini-3.8-flash": { input: 1.50, cachedInput: 0.150, output: 7.50 },
};

// Google Cloud Text-to-Speech Chirp 3: HD Voices ($30 / 1M caracteres)
const CHIRP3_HD_PRICE_PER_1M_CHARS_USD = 30.0;
const CHIRP3_HD_MODEL = "chirp-3.0-generate-001";

/**
 * Políticas de IA por plan basadas en presupuesto real en USD por ciclo:
 * - free (0 Bs): ciclo semanal (168h) -> $0.015 USD. Solo basic, texto plano, memoria 2, TTS nativo.
 * - mensual_20bs (19 Bs): ciclo cada 3 días (72h) -> $0.08 USD. Solo basic, texto + lienzos, memoria 6, TTS nativo.
 * - vitalicio_50bs (50 Bs / promo 39 Bs): ciclo diario (00:00 UTC-4) -> $0.06 USD. basic + advanced, memoria 6, Voz HD.
 * - tutor_vip (100 Bs / promo 79 Bs): ciclo diario (00:00 UTC-4) -> $0.13 USD. basic + advanced, memoria 6, Voz HD.
 */
const PLAN_AI_POLICIES = {
  free: {
    claimPlan: "free",
    cycleType: "rolling_hours",
    cycleHours: 168,
    cycleLabel: "cada 7 días",
    cycleBudgetUsd: 0.015,
    canUseCanvas: false,
    canUseAdvancedModel: false,
    canSaveHistory: false,
    hasHdVoice: false,
    maxHistoryTurns: 3, // 1 intercambio previo (2 mensajes) + mensaje actual
    officialDynamicBasePercent: null, // 3 pruebas semanales RAM-only
    estimatedReserveUsd: {
      plain_basic: 0.0015,
      plain_advanced: null,
      canvas_basic: null,
      canvas_advanced: null,
    },
  },
  mensual_20bs: {
    claimPlan: "basico",
    cycleType: "rolling_hours",
    cycleHours: 72,
    cycleLabel: "cada 3 días",
    cycleBudgetUsd: 0.08,
    canUseCanvas: true,
    canUseAdvancedModel: false,
    canSaveHistory: false,
    hasHdVoice: false,
    maxHistoryTurns: 7, // 3 intercambios previos (6 mensajes) + mensaje actual
    officialDynamicBasePercent: 2.0, // Cuota reducida para las 804 JSON prehechas (~50/ciclo)
    estimatedReserveUsd: {
      plain_basic: 0.0015,
      plain_advanced: null,
      canvas_basic: 0.0045,
      canvas_advanced: null,
    },
  },
  vitalicio_50bs: {
    claimPlan: "completo",
    cycleType: "daily_bolivia",
    cycleHours: 24,
    cycleLabel: "diario (00:00 Bolivia)",
    cycleBudgetUsd: 0.06,
    canUseCanvas: true,
    canUseAdvancedModel: true,
    canSaveHistory: true,
    hasHdVoice: true,
    maxHistoryTurns: 7, // 3 intercambios previos (6 mensajes) + mensaje actual
    officialDynamicBasePercent: 1.5, // Cuota reducida para las 804 JSON prehechas (~66/día)
    estimatedReserveUsd: {
      plain_basic: 0.0015,
      plain_advanced: 0.0065,
      canvas_basic: 0.0045,
      canvas_advanced: 0.0220,
    },
  },
  tutor_vip: {
    claimPlan: "vip",
    cycleType: "daily_bolivia",
    cycleHours: 24,
    cycleLabel: "diario (00:00 Bolivia)",
    cycleBudgetUsd: 0.13,
    canUseCanvas: true,
    canUseAdvancedModel: true,
    canSaveHistory: true,
    hasHdVoice: true,
    maxHistoryTurns: 7, // 3 intercambios previos (6 mensajes) + mensaje actual
    officialDynamicBasePercent: 0.8, // Cuota reducida para las 804 JSON prehechas (~125/día)
    estimatedReserveUsd: {
      plain_basic: 0.0015,
      plain_advanced: 0.0065,
      canvas_basic: 0.0045,
      canvas_advanced: 0.0220,
    },
  },
};

function roundUsd(val) {
  if (typeof val !== "number" || !Number.isFinite(val)) return 0;
  return Math.round(val * 1e7) / 1e7;
}

function roundPct(val) {
  if (typeof val !== "number" || !Number.isFinite(val)) return 0;
  return Math.round(val * 100) / 100;
}

/**
 * Resuelve el thinking_level óptimo según calidad y modo para evitar gastos
 * excesivos en tokens de razonamiento.
 */
function resolveThinkingLevel(qualityTier, mode) {
  if (qualityTier === "advanced") {
    return mode === "canvas" ? "medium" : "low";
  }
  return mode === "canvas" ? "low" : "minimal";
}

/**
 * Calcula el costo real en USD usando el `usageMetadata` de Vertex AI:
 * costUsd = (inputTokens / 1e6 * inputRate)
 *         + (cachedTokens / 1e6 * cachedRate)
 *         + ((outputTokens + thinkingTokens) / 1e6 * outputRate)
 */
function computeVertexCostUsd(model, usageMetadata) {
  const pricing =
    MODEL_PRICING_PER_1M_USD[model] ||
    MODEL_PRICING_PER_1M_USD[BASIC_MODEL_CASCADE[0]];

  if (!usageMetadata || typeof usageMetadata !== "object") {
    return {
      costUsd: 0,
      inputTokens: 0,
      cachedTokens: 0,
      outputTokens: 0,
      thinkingTokens: 0,
    };
  }

  const promptTokens = Math.max(0, Number(usageMetadata.promptTokenCount) || 0);
  const cachedTokens = Math.max(
    0,
    Math.min(promptTokens, Number(usageMetadata.cachedContentTokenCount) || 0)
  );
  const inputTokens = Math.max(0, promptTokens - cachedTokens);
  const outputTokens = Math.max(0, Number(usageMetadata.candidatesTokenCount) || 0);
  const thinkingTokens = Math.max(
    0,
    Number(usageMetadata.thoughtsTokenCount ?? usageMetadata.thinkingTokenCount) || 0
  );

  const rawCost =
    (inputTokens / 1e6) * pricing.input +
    (cachedTokens / 1e6) * pricing.cachedInput +
    ((outputTokens + thinkingTokens) / 1e6) * pricing.output;

  return {
    costUsd: roundUsd(rawCost),
    inputTokens,
    cachedTokens,
    outputTokens,
    thinkingTokens,
  };
}

/**
 * Calcula el costo en USD para síntesis de voz Google Cloud TTS Chirp 3 HD.
 */
function computeChirpTtsCostUsd(charCount) {
  const safeChars = Math.max(0, Math.floor(Number(charCount) || 0));
  return roundUsd((safeChars / 1e6) * CHIRP3_HD_PRICE_PER_1M_CHARS_USD);
}

/**
 * Convierte un monto en USD al porcentaje de energía del ciclo (0% a 100%).
 */
function usdToEnergyPercent(costUsd, cycleBudgetUsd) {
  if (typeof cycleBudgetUsd !== "number" || cycleBudgetUsd <= 0) return 100;
  if (typeof costUsd !== "number" || costUsd <= 0) return 0;
  return roundPct((costUsd / cycleBudgetUsd) * 100);
}

/**
 * Convierte un porcentaje de energía del ciclo a su monto equivalente en USD.
 */
function energyPercentToUsd(percent, cycleBudgetUsd) {
  if (typeof cycleBudgetUsd !== "number" || cycleBudgetUsd <= 0) return 0;
  if (typeof percent !== "number" || percent <= 0) return 0;
  return roundUsd((percent / 100) * cycleBudgetUsd);
}

module.exports = {
  BASIC_MODEL_CASCADE,
  ADVANCED_MODEL_CASCADE,
  MODEL_PRICING_PER_1M_USD,
  CHIRP3_HD_PRICE_PER_1M_CHARS_USD,
  CHIRP3_HD_MODEL,
  PLAN_AI_POLICIES,
  roundUsd,
  roundPct,
  resolveThinkingLevel,
  computeVertexCostUsd,
  computeChirpTtsCostUsd,
  usdToEnergyPercent,
  energyPercentToUsd,
};
