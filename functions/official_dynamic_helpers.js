"use strict";

const OFFICIAL_PREGUNTA_ID_REGEX = /^q2026_(00[1-9]|0[1-9]\d|[1-7]\d{2}|80[0-4])$/;
const FREE_OFFICIAL_WEEKLY_LIMIT = 3;
const FREE_OFFICIAL_CYCLE_HOURS = 168;
const OFFICIAL_RATE_LIMIT_PER_MIN = 15;

/**
 * Fórmula suavizada proporcional al peso real (bytes minificados + cantidad de tarjetas).
 * Rango garantizado: [0.50, 1.45].
 */
function computeOfficialWeightFactor(jsonBytes, frameCount) {
  const safeBytes = typeof jsonBytes === "number" && jsonBytes > 0 ? jsonBytes : 2400;
  const safeFrames = typeof frameCount === "number" && frameCount > 0 ? frameCount : 3;
  const raw = 0.6 * (safeBytes / 2400.0) + 0.4 * (safeFrames / 3.0);
  const clamped = Math.max(0.5, Math.min(1.45, raw));
  return Math.round(clamped * 10000) / 10000;
}

/**
 * Normaliza `preguntaId` ("q2026_001") o `repoId` numérico (1..804).
 */
function normalizeOfficialPreguntaId(rawPreguntaId, rawRepoId) {
  if (typeof rawPreguntaId === "string" && rawPreguntaId.trim().length > 0) {
    const clean = rawPreguntaId.trim().toLowerCase();
    if (OFFICIAL_PREGUNTA_ID_REGEX.test(clean)) return clean;
  }
  const num =
    typeof rawRepoId === "number"
      ? rawRepoId
      : typeof rawRepoId === "string" && /^\d+$/.test(rawRepoId.trim())
        ? Number.parseInt(rawRepoId.trim(), 10)
        : NaN;
  if (Number.isInteger(num) && num >= 1 && num <= 804) {
    return `q2026_${String(num).padStart(3, "0")}`;
  }
  return null;
}

/**
 * Política de persistencia en cliente Flutter:
 * - Planes 50 Bs (`vitalicio_50bs`) y 100 Bs (`tutor_vip`): bóveda cifrada AES-256-GCM offline.
 * - Planes 19 Bs (`mensual_20bs`) y 0 Bs (`free`): memoria RAM volátil únicamente.
 */
function resolveOfficialPersistencePolicy(tier) {
  return tier === "vitalicio_50bs" || tier === "tutor_vip"
    ? "encrypted_offline"
    : "ram_only";
}

function roundPct(val) {
  return Math.round(val * 100) / 100;
}

/**
 * Calcula el costo porcentual proporcional para planes pagos (`canvas_basic * weightFactor`).
 */
function computeProportionalCostPercent(baseCanvasCost, weightFactor) {
  if (typeof baseCanvasCost !== "number" || baseCanvasCost <= 0) return null;
  return roundPct(baseCanvasCost * weightFactor);
}

const LEGACY_ROBO_CHAR_REGEX = /^(?:robo[\s\-_]?bot|robo[\s\-_]?nova|robo|robobot|robot)$/i;
const LEGACY_ROBO_BRAND_REGEX = /\b(?:robo[\s\-_]?bot|robo[\s\-_]?nova|robobot)\b/gi;
const SKIP_SANITIZE_KEYS = new Set([
  "id",
  "tool",
  "th",
  "theme",
  "tr",
  "transition",
  "color",
  "bg",
  "type",
  "shape",
  "action",
  "gender",
  "role",
  "region",
  "preguntaId",
  "sha256",
]);

/**
 * Normaliza recursivamente cualquier payload oficial para sustituir nombres
 * legados (`Robo`, `Robo-Bot`) por `KAI` en todas las escenas y tarjetas.
 */
function sanitizeOfficialDynamicPayload(node, keyName = null) {
  if (Array.isArray(node)) {
    return node.map((item) => sanitizeOfficialDynamicPayload(item));
  }
  if (node && typeof node === "object") {
    const out = {};
    for (const [k, v] of Object.entries(node)) {
      out[k] = sanitizeOfficialDynamicPayload(v, k);
    }
    return out;
  }
  if (typeof node === "string") {
    if (keyName && SKIP_SANITIZE_KEYS.has(keyName)) return node;
    if (node.startsWith("#") && node.length <= 9) return node;
    if (keyName === "ch" && node.includes("|")) {
      const parts = node.split("|");
      if (parts.length >= 2 && LEGACY_ROBO_CHAR_REGEX.test(parts[0].trim())) {
        parts[0] = "KAI";
      }
      return parts.join("|").replace(LEGACY_ROBO_BRAND_REGEX, "KAI");
    }
    if (keyName === "label" && LEGACY_ROBO_CHAR_REGEX.test(node.trim())) {
      return "KAI";
    }
    return node.replace(LEGACY_ROBO_BRAND_REGEX, "KAI");
  }
  return node;
}

module.exports = {
  OFFICIAL_PREGUNTA_ID_REGEX,
  FREE_OFFICIAL_WEEKLY_LIMIT,
  FREE_OFFICIAL_CYCLE_HOURS,
  OFFICIAL_RATE_LIMIT_PER_MIN,
  computeOfficialWeightFactor,
  normalizeOfficialPreguntaId,
  resolveOfficialPersistencePolicy,
  computeProportionalCostPercent,
  sanitizeOfficialDynamicPayload,
};
