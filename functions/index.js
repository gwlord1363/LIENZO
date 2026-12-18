const crypto = require("crypto");
const { onRequest } = require("firebase-functions/v2/https");
const logger = require("firebase-functions/logger");
const admin = require("firebase-admin");
const { GoogleGenAI } = require("@google/genai");
const {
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
} = require("./ai_billing_helpers");
const {
  REFERRAL_MILESTONE_TARGET,
  computeReferralCommissionBs,
  computeMilestoneRewardTransition,
} = require("./referral_helpers");

let _db = null;
function getDb() {
  if (!admin.apps.length) {
    admin.initializeApp();
  }
  if (!_db) {
    _db = admin.firestore();
  }
  return _db;
}

let _ai = null;
function getAi() {
  if (!_ai) {
    // Inicializa el SDK @google/genai con Vertex AI (ADC / Service Account de GCP, sin API Keys expuestas)
    _ai = new GoogleGenAI({
      vertexai: true,
      project: "esfm-2027",
      location: "global",
    });
  }
  return _ai;
}

const DEFAULT_MODEL = BASIC_MODEL_CASCADE[0];
const DEFAULT_DAILY_LIMIT = 15;
const MAX_PLAIN_OUTPUT_TOKENS = 1024;
const MAX_CANVAS_OUTPUT_TOKENS = 4096;
const MAX_PLAIN_PROMPT_CHARS = 3500;
const MAX_CANVAS_PROMPT_CHARS = 5000;
const MAX_SYSTEM_INSTRUCTION_CHARS = 18000;
const MAX_PLAIN_SYSTEM_INSTRUCTION_CHARS = 4500;
const MAX_HISTORY_TURNS = 7; // 3 turnos previos (user+model) + mensaje actual
const MIN_CONTEXT_CACHE_CHARS = 6000; // Umbral mínimo aprox. para Context Caching en Vertex AI
const CONTEXT_CACHE_TTL_SECONDS = 3600;
const _canvasContextCacheMap = new Map();
const SERVER_SYSTEM_INSTRUCTION =
  "Eres KAI, tutor experto de Kamui para admisión docente ESFM Bolivia. Responde en español boliviano neutro, claro, directo, pedagógico y breve (máximo 140 palabras), sin tablas ni markdown pesado. PROHIBIDO mencionar letras de incisos (como opción A, inciso B, literal C o D): indica únicamente el resultado o concepto exacto.";
const SUPER_ADMIN_EMAILS = new Set([
  "kamuilabs1@gmail.com",
  "jhoeloblitascolque@gmail.com",
]);

const SHORT_GREETING_REGEX =
  /^(hola+|holi+|buenas(\s+(tardes|noches|dias|días))?|buenos\s+(dias|días)|hey+|saludos|gracias+|muchas\s+gracias|mil\s+gracias|ok+|oki+|okay|dale|listo|genial|perfecto|entendido|chau|adios|adiós|hasta\s+luego)[!.,¡¿?\s]*$/i;

function isShortGreetingOrClosing(text) {
  if (typeof text !== "string") return false;
  const clean = text.trim();
  if (clean.length === 0 || clean.length > 40) return false;
  return SHORT_GREETING_REGEX.test(clean);
}

function parseFirestoreDate(raw) {
  if (!raw) return null;
  if (typeof raw.toDate === "function") return raw.toDate();
  const d = new Date(raw);
  return isNaN(d.getTime()) ? null : d;
}

/**
 * Extrae el consumo acumulado en USD del ciclo activo desde `users/{uid}`.
 * Si el documento solo tenía el campo legado `ai_usage_percent_today`, convierte
 * suavemente ese porcentaje a USD del ciclo vigente.
 */
function resolveCycleStateFromUserData(data, policy, dateKey, now) {
  const storedUsdRaw =
    typeof data.ai_usage_usd_cycle === "number" && Number.isFinite(data.ai_usage_usd_cycle)
      ? Math.max(0, data.ai_usage_usd_cycle)
      : null;
  const storedPctRaw =
    typeof data.ai_usage_percent_today === "number"
      ? data.ai_usage_percent_today
      : typeof data.ai_usage_percent === "number"
        ? data.ai_usage_percent
        : 0;
  const fallbackUsd = energyPercentToUsd(
    Math.max(0, Math.min(100, storedPctRaw)),
    policy.cycleBudgetUsd
  );
  const storedCountRaw =
    typeof data.ai_queries_used_today === "number"
      ? Math.max(0, data.ai_queries_used_today)
      : 0;

  let currentUsedUsd = 0;
  let currentQueriesCount = 0;
  let effectiveCycleStartedAtIso = null;

  if (policy.cycleType === "rolling_hours") {
    const cycleStartDate = parseFirestoreDate(
      data.ai_cycle_started_at || data.cycle_started_at
    );
    const cycleMs = policy.cycleHours * 60 * 60 * 1000;
    const cycleExpired =
      !cycleStartDate || now.getTime() - cycleStartDate.getTime() >= cycleMs;

    if (cycleExpired) {
      currentUsedUsd = 0;
      currentQueriesCount = 0;
      effectiveCycleStartedAtIso = now.toISOString();
    } else {
      currentUsedUsd = storedUsdRaw !== null ? storedUsdRaw : fallbackUsd;
      currentQueriesCount = storedCountRaw;
      effectiveCycleStartedAtIso = cycleStartDate.toISOString();
    }
  } else {
    // Ciclo diario a las 00:00 hora Bolivia (UTC-4)
    const storedDate =
      typeof data.ai_quota_date === "string" ? data.ai_quota_date : "";
    if (storedDate === dateKey) {
      currentUsedUsd = storedUsdRaw !== null ? storedUsdRaw : fallbackUsd;
      currentQueriesCount = storedCountRaw;
    } else {
      currentUsedUsd = 0;
      currentQueriesCount = 0;
    }
    effectiveCycleStartedAtIso = now.toISOString();
  }

  return {
    currentUsedUsd: roundUsd(currentUsedUsd),
    currentQueriesCount,
    effectiveCycleStartedAtIso,
  };
}

/**
 * Devuelve la fecha actual YYYY-MM-DD en zona horaria de Bolivia (UTC-4).
 */
function getTodayDateKey() {
  const now = new Date();
  const boliviaMs = now.getTime() - 4 * 60 * 60 * 1000;
  const boliviaDate = new Date(boliviaMs);
  return boliviaDate.toISOString().slice(0, 10);
}

/**
 * Resuelve el plan efectivo vigente del usuario (`free` | `mensual_20bs` | `vitalicio_50bs` | `tutor_vip`).
 * Si el plan expiró, degrada a `free`. SuperAdmin siempre recibe política `tutor_vip`.
 */
function resolveEffectivePlanTier(userData, decodedToken) {
  const email = (decodedToken && decodedToken.email ? decodedToken.email : "")
    .toString()
    .trim()
    .toLowerCase();
  if (decodedToken && decodedToken.email_verified === true && SUPER_ADMIN_EMAILS.has(email)) {
    return "tutor_vip";
  }

  const rawTier = (userData.access_tier || userData.tier || "free")
    .toString()
    .trim()
    .toLowerCase();

  let tier = "free";
  if (rawTier === "tutor_vip" || rawTier === "tutorvip" || rawTier === "tutor_100bs" || userData.is_tutor_vip === true) {
    tier = "tutor_vip";
  } else if (
    rawTier === "vitalicio_50bs" ||
    rawTier === "vitalicio" ||
    rawTier === "completo_50bs" ||
    rawTier === "estandar_50bs" ||
    userData.is_vip === true
  ) {
    tier = "vitalicio_50bs";
  } else if (
    rawTier === "mensual_20bs" ||
    rawTier === "mensual" ||
    rawTier === "basico_19bs" ||
    rawTier === "entrada_20bs"
  ) {
    tier = "mensual_20bs";
  }

  if (tier === "free") return "free";

  const rawExpires = userData.expires_at || userData.expiresAt;
  if (rawExpires) {
    const expDate =
      typeof rawExpires.toDate === "function"
        ? rawExpires.toDate()
        : new Date(rawExpires);
    if (!isNaN(expDate.getTime()) && Date.now() > expDate.getTime()) {
      return "free";
    }
  }
  return tier;
}

/**
 * Normaliza y valida una clave de caché compartida para explicaciones de preguntas.
 */
function sanitizeCacheKey(rawKey) {
  if (typeof rawKey !== "string") return null;
  const clean = rawKey.trim().replace(/[^a-zA-Z0-9_-]/g, "");
  if (clean.length < 3 || clean.length > 80) return null;
  return clean;
}

/**
 * Extrae y valida el idToken de Firebase Auth desde el header Authorization: Bearer <token>.
 */
async function verifyAuthHeader(req) {
  const authHeader = req.headers.authorization || req.headers.Authorization;
  if (!authHeader || typeof authHeader !== "string" || !authHeader.startsWith("Bearer ")) {
    const err = new Error("Missing or malformed Authorization: Bearer <token> header.");
    err.statusCode = 401;
    throw err;
  }

  const idToken = authHeader.slice("Bearer ".length).trim();
  if (!idToken) {
    const err = new Error("Empty Bearer token.");
    err.statusCode = 401;
    throw err;
  }

  try {
    getDb();
    return await admin.auth().verifyIdToken(idToken);
  } catch (error) {
    logger.warn("Firebase Auth token verification failed:", error.message);
    const err = new Error("Invalid or expired Firebase Auth ID token.");
    err.statusCode = 401;
    throw err;
  }
}

/**
 * Sanitiza el arreglo `contents` (máximo 7 turnos: 3 intercambios previos + mensaje actual).
 */
function sanitizeContentsPayload(body, isCanvas) {
  const maxPromptChars = isCanvas ? MAX_CANVAS_PROMPT_CHARS : MAX_PLAIN_PROMPT_CHARS;

  if (Array.isArray(body.contents) && body.contents.length > 0) {
    const trimmed = body.contents.slice(-MAX_HISTORY_TURNS);
    const sanitized = [];
    for (const turn of trimmed) {
      if (!turn || typeof turn !== "object") continue;
      const role = turn.role === "model" ? "model" : "user";
      const parts = Array.isArray(turn.parts) ? turn.parts : [];
      const textParts = [];
      for (const p of parts) {
        if (p && typeof p.text === "string" && p.text.trim().length > 0) {
          textParts.push({ text: p.text.trim().slice(0, maxPromptChars) });
        }
      }
      if (textParts.length > 0) {
        // Fusionar turnos consecutivos con el mismo rol para evitar HTTP 400 en Vertex AI
        if (sanitized.length > 0 && sanitized[sanitized.length - 1].role === role) {
          sanitized[sanitized.length - 1].parts.push(...textParts);
        } else {
          sanitized.push({ role, parts: textParts });
        }
      }
    }
    // Vertex AI requiere iniciar con turno 'user' y evitar roles repetidos al inicio.
    while (sanitized.length > 0 && sanitized[0].role !== "user") {
      sanitized.shift();
    }
    if (sanitized.length > 0) return sanitized;
  }

  const rawPrompt =
    typeof body.prompt === "string"
      ? body.prompt.trim()
      : typeof body.contents === "string"
        ? body.contents.trim()
        : "";
  if (!rawPrompt) return null;
  if (rawPrompt.length > maxPromptChars) {
    return { error: `Prompt exceeds maximum allowed length (${maxPromptChars} chars).` };
  }
  return rawPrompt;
}

/**
 * Reserva atómicamente un estimado seguro en USD del presupuesto del ciclo en Cloud Firestore (`users/{uid}`)
 * ANTES de llamar a Vertex AI. Luego se reconcilia con el `usageMetadata` real.
 */
async function reserveCycleBudgetAtomically(uid, decodedToken, mode, qualityTier) {
  const db = getDb();
  const dateKey = getTodayDateKey();
  const userRef = db.collection("users").doc(uid);

  return await db.runTransaction(async (tx) => {
    const snap = await tx.get(userRef);
    const data = snap.exists ? snap.data() || {} : {};

    const tier = resolveEffectivePlanTier(data, decodedToken);
    const policy = PLAN_AI_POLICIES[tier] || PLAN_AI_POLICIES.free;

    if (mode === "canvas" && !policy.canUseCanvas) {
      return {
        forbidden: true,
        forbiddenReason: "canvas_requires_paid_plan",
        allowed: false,
        tier,
        policy,
        dateKey,
      };
    }

    const effectiveQuality =
      qualityTier === "advanced" && !policy.canUseAdvancedModel
        ? null
        : qualityTier === "advanced"
          ? "advanced"
          : "basic";

    if (effectiveQuality === null) {
      return {
        forbidden: true,
        forbiddenReason: "advanced_model_requires_pro_plan",
        allowed: false,
        tier,
        policy,
        dateKey,
      };
    }

    const costKey = `${mode}_${effectiveQuality}`;
    const reservedUsd = policy.estimatedReserveUsd[costKey];
    if (typeof reservedUsd !== "number" || reservedUsd <= 0) {
      return {
        forbidden: true,
        forbiddenReason: "mode_not_allowed",
        allowed: false,
        tier,
        policy,
        dateKey,
      };
    }

    const now = new Date();
    const { currentUsedUsd, currentQueriesCount, effectiveCycleStartedAtIso } =
      resolveCycleStateFromUserData(data, policy, dateKey, now);

    const budgetUsd = policy.cycleBudgetUsd;
    const currentUsedPercent = Math.min(100, usdToEnergyPercent(currentUsedUsd, budgetUsd));
    const reservedPercent = usdToEnergyPercent(reservedUsd, budgetUsd);

    if (currentUsedUsd + reservedUsd > budgetUsd + 1e-6) {
      return {
        forbidden: false,
        allowed: false,
        tier,
        policy,
        usedUsd: currentUsedUsd,
        budgetUsd,
        reservedUsd,
        usedPercent: roundPct(currentUsedPercent),
        remainingPercent: roundPct(Math.max(0, 100 - currentUsedPercent)),
        costPercent: reservedPercent,
        usedToday: currentQueriesCount,
        dateKey,
        cycleStartedAt: effectiveCycleStartedAtIso,
      };
    }

    const nextUsedUsd = roundUsd(currentUsedUsd + reservedUsd);
    const nextUsedPercent = roundPct(Math.min(100, usdToEnergyPercent(nextUsedUsd, budgetUsd)));
    const nextQueriesCount = currentQueriesCount + 1;

    tx.set(
      userRef,
      {
        ai_usage_usd_cycle: nextUsedUsd,
        ai_cycle_budget_usd: budgetUsd,
        ai_usage_percent: nextUsedPercent,
        ai_usage_percent_today: nextUsedPercent,
        ai_queries_used_today: nextQueriesCount,
        ai_quota_date: dateKey,
        ai_cycle_started_at: effectiveCycleStartedAtIso,
        cycle_started_at: effectiveCycleStartedAtIso,
        ai_last_query_at: admin.firestore.FieldValue.serverTimestamp(),
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    return {
      forbidden: false,
      allowed: true,
      tier,
      policy,
      effectiveQuality,
      budgetUsd,
      reservedUsd,
      usedUsd: nextUsedUsd,
      costPercent: reservedPercent,
      usedPercent: nextUsedPercent,
      remainingPercent: roundPct(Math.max(0, 100 - nextUsedPercent)),
      usedToday: nextQueriesCount,
      dateKey,
      cycleStartedAt: effectiveCycleStartedAtIso,
    };
  });
}

/**
 * Reconcilia el gasto real en USD reportado por Vertex AI (`usageMetadata`) frente
 * al monto reservado antes de la llamada, actualizando la barra 0%–100%.
 */
async function reconcileCycleUsdAfterSuccess({
  uid,
  dateKey,
  cycleStartedAt,
  reservedUsd,
  actualCostUsd,
  budgetUsd,
}) {
  const safeActualUsd =
    typeof actualCostUsd === "number" && Number.isFinite(actualCostUsd) && actualCostUsd > 0
      ? roundUsd(actualCostUsd)
      : roundUsd(reservedUsd);
  const deltaUsd = roundUsd(safeActualUsd - reservedUsd);

  try {
    const db = getDb();
    const userRef = db.collection("users").doc(uid);
    return await db.runTransaction(async (tx) => {
      const snap = await tx.get(userRef);
      if (!snap.exists) {
        const pct = Math.min(100, usdToEnergyPercent(safeActualUsd, budgetUsd));
        return {
          usedUsd: safeActualUsd,
          usedPercent: pct,
          remainingPercent: roundPct(Math.max(0, 100 - pct)),
          costUsd: safeActualUsd,
          costPercent: usdToEnergyPercent(safeActualUsd, budgetUsd),
        };
      }
      const data = snap.data() || {};
      const storedCycle = data.ai_cycle_started_at || data.cycle_started_at;
      const currentUsd =
        typeof data.ai_usage_usd_cycle === "number" && Number.isFinite(data.ai_usage_usd_cycle)
          ? data.ai_usage_usd_cycle
          : energyPercentToUsd(
              typeof data.ai_usage_percent_today === "number" ? data.ai_usage_percent_today : 0,
              budgetUsd
            );

      if (data.ai_quota_date !== dateKey && storedCycle !== cycleStartedAt) {
        const pct = Math.min(100, usdToEnergyPercent(currentUsd, budgetUsd));
        return {
          usedUsd: roundUsd(currentUsd),
          usedPercent: pct,
          remainingPercent: roundPct(Math.max(0, 100 - pct)),
          costUsd: safeActualUsd,
          costPercent: usdToEnergyPercent(safeActualUsd, budgetUsd),
        };
      }

      const reconciledUsd = roundUsd(Math.max(0, currentUsd + deltaUsd));
      const reconciledPct = roundPct(Math.min(100, usdToEnergyPercent(reconciledUsd, budgetUsd)));

      tx.update(userRef, {
        ai_usage_usd_cycle: reconciledUsd,
        ai_cycle_budget_usd: budgetUsd,
        ai_usage_percent: reconciledPct,
        ai_usage_percent_today: reconciledPct,
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      });

      return {
        usedUsd: reconciledUsd,
        usedPercent: reconciledPct,
        remainingPercent: roundPct(Math.max(0, 100 - reconciledPct)),
        costUsd: safeActualUsd,
        costPercent: usdToEnergyPercent(safeActualUsd, budgetUsd),
      };
    });
  } catch (err) {
    logger.warn("Cycle USD reconciliation fallback (non-fatal):", err.message);
    const pct = Math.min(100, usdToEnergyPercent(safeActualUsd, budgetUsd));
    return {
      usedUsd: safeActualUsd,
      usedPercent: pct,
      remainingPercent: roundPct(Math.max(0, 100 - pct)),
      costUsd: safeActualUsd,
      costPercent: usdToEnergyPercent(safeActualUsd, budgetUsd),
    };
  }
}

/**
 * Reembolsa el monto USD reservado si Vertex AI, Storage o TTS fallaron.
 */
async function refundCycleUsdOnFailure(
  uid,
  dateKey,
  refundUsd,
  cycleStartedAt,
  budgetUsd,
  decrementQueryCount = true
) {
  try {
    const db = getDb();
    const userRef = db.collection("users").doc(uid);
    await db.runTransaction(async (tx) => {
      const snap = await tx.get(userRef);
      if (!snap.exists) return;
      const data = snap.data() || {};
      const storedCycle = data.ai_cycle_started_at || data.cycle_started_at;
      if (data.ai_quota_date !== dateKey && storedCycle !== cycleStartedAt) return;

      const currentUsd =
        typeof data.ai_usage_usd_cycle === "number" && Number.isFinite(data.ai_usage_usd_cycle)
          ? data.ai_usage_usd_cycle
          : energyPercentToUsd(
              typeof data.ai_usage_percent_today === "number"
                ? data.ai_usage_percent_today
                : typeof data.ai_usage_percent === "number"
                  ? data.ai_usage_percent
                  : 0,
              budgetUsd
            );
      const currentUsed =
        typeof data.ai_queries_used_today === "number" ? data.ai_queries_used_today : 0;

      const nextUsd = roundUsd(Math.max(0, currentUsd - refundUsd));
      const nextPct = roundPct(Math.min(100, usdToEnergyPercent(nextUsd, budgetUsd)));
      const updatePayload = {
        ai_usage_usd_cycle: nextUsd,
        ai_usage_percent: nextPct,
        ai_usage_percent_today: nextPct,
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      };
      if (decrementQueryCount) {
        updatePayload.ai_queries_used_today = Math.max(0, currentUsed - 1);
      }
      tx.update(userRef, updatePayload);
    });
  } catch (refundErr) {
    logger.warn("Quota USD refund failed (non-fatal):", refundErr.message);
  }
}

/**
 * Prepara Context Caching en Vertex AI para el `systemInstruction` largo de los lienzos.
 * Si el texto no supera el umbral mínimo o el modelo no soporta caché explícita,
 * devuelve `null` y la llamada usa `systemInstruction` inline sin fallo.
 */
async function tryGetOrCreateCanvasContextCache(model, systemInstruction) {
  if (
    typeof systemInstruction !== "string" ||
    systemInstruction.length < MIN_CONTEXT_CACHE_CHARS
  ) {
    return null;
  }

  const ai = getAi();
  if (!ai.caches || typeof ai.caches.create !== "function") {
    return null;
  }

  const hash = crypto
    .createHash("sha256")
    .update(`${model}::${systemInstruction}`)
    .digest("hex");
  const cached = _canvasContextCacheMap.get(hash);
  if (cached && cached.expiresAtMs > Date.now() + 60 * 1000) {
    return cached.name;
  }

  try {
    const created = await ai.caches.create({
      model,
      config: {
        systemInstruction,
        ttl: `${CONTEXT_CACHE_TTL_SECONDS}s`,
      },
    });
    if (created && created.name) {
      _canvasContextCacheMap.set(hash, {
        name: created.name,
        expiresAtMs: Date.now() + (CONTEXT_CACHE_TTL_SECONDS - 120) * 1000,
      });
      return created.name;
    }
  } catch (cacheErr) {
    logger.info(
      `Context Caching skipped for ${model} (inline fallback):`,
      cacheErr && cacheErr.message ? cacheErr.message : String(cacheErr)
    );
  }
  return null;
}

/**
 * Invoca Vertex AI con cascada de modelos (básico o potente), control de `thinkingLevel`,
 * Context Caching opcional para lienzos y cálculo real de costo en USD.
 */
async function callVertexWithCascade({
  qualityTier,
  mode,
  contents,
  systemInstruction,
  temperature,
  maxOutputTokens,
  expectJson,
}) {
  const cascade =
    qualityTier === "advanced" ? ADVANCED_MODEL_CASCADE : BASIC_MODEL_CASCADE;
  const thinkingLevel = resolveThinkingLevel(qualityTier, mode);
  let lastError = null;

  for (let i = 0; i < cascade.length; i++) {
    const model = cascade[i];
    try {
      const cachedContentName =
        mode === "canvas"
          ? await tryGetOrCreateCanvasContextCache(model, systemInstruction)
          : null;

      const config = {
        temperature,
        maxOutputTokens,
        thinkingConfig: {
          thinkingLevel,
        },
      };
      if (cachedContentName) {
        config.cachedContent = cachedContentName;
      } else {
        config.systemInstruction = systemInstruction;
      }
      if (expectJson) {
        config.responseMimeType = "application/json";
      }

      const response = await getAi().models.generateContent({
        model,
        contents,
        config,
      });
      const text = (response.text || "").trim();
      if (text) {
        const usageMeta = response.usageMetadata || null;
        const billing = computeVertexCostUsd(model, usageMeta);
        return {
          text,
          modelUsed: model,
          thinkingLevel,
          usedContextCache: Boolean(cachedContentName),
          billing,
          usage: usageMeta
            ? {
                promptTokenCount: usageMeta.promptTokenCount || 0,
                cachedContentTokenCount: usageMeta.cachedContentTokenCount || 0,
                candidatesTokenCount: usageMeta.candidatesTokenCount || 0,
                thoughtsTokenCount:
                  usageMeta.thoughtsTokenCount ?? usageMeta.thinkingTokenCount ?? 0,
                totalTokenCount: usageMeta.totalTokenCount || 0,
              }
            : null,
        };
      }
    } catch (err) {
      lastError = err;
      logger.warn(
        `Vertex model ${model} (thinking=${thinkingLevel}) failed, trying fallback if available:`,
        err.message
      );
    }
  }

  throw lastError || new Error("Empty response from Vertex AI cascade.");
}

/**
 * Cloud Function enrutadora blindada para el Tutor IA + Lienzo IA de ESFM 2027.
 * Soporta:
 * - Modo texto plano (`mode: "plain"`) y modo Lienzo visual (`mode: "canvas"`).
 * - Cascadas optimizadas (`gemini-3.1-flash-lite` básica; `gemini-3.8-flash` -> `3.5-flash-lite` -> `3.1-flash-lite` avanzada).
 * - Presupuesto real en USD por ciclo convertido a barra de energía 0%–100% en `users/{uid}`.
 * - Caché compartida en `ai_explanations_cache/{cacheKey}` (0% costo en repeticiones).
 */
exports.geminiRouter = onRequest(
  {
    region: "us-central1",
    cors: true,
    timeoutSeconds: 60,
    memory: "512MiB",
  },
  async (req, res) => {
    if (req.method !== "POST") {
      res.status(405).json({ error: "Method Not Allowed. Use POST." });
      return;
    }

    let decodedToken;
    try {
      decodedToken = await verifyAuthHeader(req);
    } catch (authError) {
      res.status(authError.statusCode || 401).json({
        error: authError.message || "Unauthorized",
      });
      return;
    }

    const uid = decodedToken.uid;
    const body = req.body || {};
    const mode = body.mode === "canvas" ? "canvas" : "plain";
    const requestedQuality = body.qualityTier === "advanced" ? "advanced" : "basic";
    const expectJson = mode === "canvas" || body.expectJson === true;

    const sanitizedContents = sanitizeContentsPayload(body, mode === "canvas");
    if (!sanitizedContents) {
      res.status(400).json({
        error: "Missing required field: 'prompt' or 'contents'.",
      });
      return;
    }
    if (sanitizedContents && typeof sanitizedContents === "object" && !Array.isArray(sanitizedContents) && sanitizedContents.error) {
      res.status(400).json({ error: sanitizedContents.error });
      return;
    }

    // Paso 0A: Saludos o cierres breves a costo $0 y 0% de energía (sin llamar a Vertex AI)
    const lastUserText = Array.isArray(sanitizedContents)
      ? (sanitizedContents[sanitizedContents.length - 1]?.parts?.[0]?.text || "")
      : String(sanitizedContents);
    if (mode === "plain" && isShortGreetingOrClosing(lastUserText)) {
      const specialtyLabel =
        typeof body.specialty === "string" && body.specialty.trim().length > 0
          ? body.specialty.trim()
          : "General ESFM";
      const lowerText = lastUserText.toLowerCase();
      const isClosing =
        lowerText.includes("gracias") ||
        lowerText.includes("listo") ||
        lowerText.includes("genial") ||
        lowerText.includes("chau") ||
        lowerText.includes("adi");
      res.status(200).json({
        text: isClosing
          ? `¡Con gusto! Soy KAI (${specialtyLabel}); cuando quieras seguimos practicando.`
          : `¡Hola! Soy KAI (${specialtyLabel}). Dime qué pregunta o tema del examen ESFM quieres repasar hoy.`,
        modelUsed: "local-greeting-0pct",
        cached: true,
        costUsd: 0,
        costPercent: 0,
      });
      return;
    }

    const cacheKey = sanitizeCacheKey(body.cacheKey);

    // Paso 0: Caché compartida en Firestore para solucionarios repetitivos (0 tokens IA, 0% cuota)
    if (cacheKey) {
      try {
        const cacheSnap = await getDb()
          .collection("ai_explanations_cache")
          .doc(cacheKey)
          .get();
        if (cacheSnap.exists && cacheSnap.data() && typeof cacheSnap.data().text === "string") {
          const cachedText = cacheSnap.data().text.trim();
          if (cachedText.length > 0) {
            res.status(200).json({
              text: cachedText,
              modelUsed: "shared-cache",
              cached: true,
              costUsd: 0,
              costPercent: 0,
            });
            return;
          }
        }
      } catch (cacheErr) {
        logger.warn("Shared AI cache read skipped:", cacheErr.message);
      }
    }

    // Paso 1: Validar plan + permisos (lienzo / modelo potente) + reservar estimado USD atómicamente
    let reserved;
    try {
      reserved = await reserveCycleBudgetAtomically(
        uid,
        decodedToken,
        mode,
        requestedQuality
      );
    } catch (dbError) {
      logger.error("Firestore quota reservation failed:", dbError);
      res.status(503).json({
        error: "Unable to verify AI budget in Cloud Firestore.",
        details: dbError && dbError.message ? dbError.message : String(dbError),
      });
      return;
    }

    if (reserved.forbidden) {
      const msg =
        reserved.forbiddenReason === "canvas_requires_paid_plan"
          ? "El Lienzo IA interactivo está disponible desde el Plan Básico (19 Bs). Mejora tu plan para crear animaciones visuales."
          : "Los modelos IA Potentes están disponibles en el Plan Completo (50 Bs) y Plan Tutor Premium (100 Bs).";
      res.status(403).json({
        error: msg,
        forbiddenReason: reserved.forbiddenReason,
        tier: reserved.tier,
      });
      return;
    }

    if (!reserved.allowed) {
      const cycleText = reserved.policy.cycleLabel || "próximo ciclo";
      res.status(429).json({
        error: `Alcanzaste el 100% de tu energía de IA (recarga ${cycleText}).`,
        isQuotaExceeded: true,
        quota: {
          usedPercent: reserved.usedPercent,
          remainingPercent: reserved.remainingPercent,
          costPercent: reserved.costPercent,
          usedUsd: reserved.usedUsd,
          budgetUsd: reserved.budgetUsd,
          usedToday: reserved.usedToday,
          dailyLimit: DEFAULT_DAILY_LIMIT,
          remaining: 0,
          tier: reserved.tier,
          cycleType: reserved.policy.cycleType,
          cycleHours: reserved.policy.cycleHours,
          cycleStartedAt: reserved.cycleStartedAt,
          canUseCanvas: reserved.policy.canUseCanvas,
          canUseAdvancedModel: reserved.policy.canUseAdvancedModel,
          canSaveHistory: reserved.policy.canSaveHistory,
          hasHdVoice: reserved.policy.hasHdVoice,
          dateKey: reserved.dateKey,
        },
      });
      return;
    }

    // Paso 2: Preparar configuración segura para Vertex AI
    const genConfig = body.generationConfig || {};
    const maxCap = mode === "canvas" ? MAX_CANVAS_OUTPUT_TOKENS : MAX_PLAIN_OUTPUT_TOKENS;
    const defaultTokens = mode === "canvas" ? 2400 : 512;
    const requestedTokens =
      typeof genConfig.maxOutputTokens === "number" && Number.isFinite(genConfig.maxOutputTokens)
        ? Math.floor(genConfig.maxOutputTokens)
        : defaultTokens;
    const maxOutputTokens = Math.min(Math.max(requestedTokens, 48), maxCap);
    const temperature =
      typeof genConfig.temperature === "number" && Number.isFinite(genConfig.temperature)
        ? Math.min(Math.max(genConfig.temperature, 0.0), 0.7)
        : mode === "canvas"
          ? 0.3
          : 0.4;

    // Para Lienzo IA se permite el systemInstruction del esquema JSON (acotado);
    // para texto especializado + contexto de pregunta se permiten hasta 4500 chars.
    let systemInstruction = SERVER_SYSTEM_INSTRUCTION;
    if (typeof body.systemInstruction === "string" && body.systemInstruction.trim().length > 0) {
      const limit =
        mode === "canvas"
          ? MAX_SYSTEM_INSTRUCTION_CHARS
          : MAX_PLAIN_SYSTEM_INSTRUCTION_CHARS;
      systemInstruction = body.systemInstruction.trim().slice(0, limit);
    }

    let effectiveContents = sanitizedContents;
    if (Array.isArray(sanitizedContents)) {
      const planMaxTurns =
        typeof reserved.policy.maxHistoryTurns === "number" &&
        reserved.policy.maxHistoryTurns > 0
          ? reserved.policy.maxHistoryTurns
          : MAX_HISTORY_TURNS;
      effectiveContents = sanitizedContents.slice(-planMaxTurns);
      while (effectiveContents.length > 0 && effectiveContents[0].role !== "user") {
        effectiveContents.shift();
      }
    }

    try {
      const result = await callVertexWithCascade({
        qualityTier: reserved.effectiveQuality,
        mode,
        contents: effectiveContents,
        systemInstruction,
        temperature,
        maxOutputTokens,
        expectJson,
      });

      const actualCostUsd =
        result.billing && result.billing.costUsd > 0
          ? result.billing.costUsd
          : reserved.reservedUsd;

      const reconciled = await reconcileCycleUsdAfterSuccess({
        uid,
        dateKey: reserved.dateKey,
        cycleStartedAt: reserved.cycleStartedAt,
        reservedUsd: reserved.reservedUsd,
        actualCostUsd,
        budgetUsd: reserved.budgetUsd,
      });

      if (cacheKey) {
        getDb()
          .collection("ai_explanations_cache")
          .doc(cacheKey)
          .set(
            {
              text: result.text,
              model: result.modelUsed,
              updated_at: admin.firestore.FieldValue.serverTimestamp(),
            },
            { merge: true }
          )
          .catch((e) => logger.warn("Shared AI cache write skipped:", e.message));
      }

      res.status(200).json({
        text: result.text,
        modelUsed: result.modelUsed,
        thinkingLevel: result.thinkingLevel,
        usedContextCache: result.usedContextCache,
        qualityTier: reserved.effectiveQuality,
        cached: false,
        usageMetadata: result.usage,
        billing: {
          ...result.billing,
          costUsd: reconciled.costUsd,
          costPercent: reconciled.costPercent,
          pricingTable: MODEL_PRICING_PER_1M_USD[result.modelUsed] || null,
        },
        quota: {
          usedPercent: reconciled.usedPercent,
          remainingPercent: reconciled.remainingPercent,
          costPercent: reconciled.costPercent,
          costUsd: reconciled.costUsd,
          usedUsd: reconciled.usedUsd,
          budgetUsd: reserved.budgetUsd,
          usedToday: reserved.usedToday,
          dailyLimit: DEFAULT_DAILY_LIMIT,
          remaining:
            reconciled.costPercent > 0
              ? Math.max(0, Math.floor(reconciled.remainingPercent / reconciled.costPercent))
              : 0,
          tier: reserved.tier,
          cycleType: reserved.policy.cycleType,
          cycleHours: reserved.policy.cycleHours,
          cycleStartedAt: reserved.cycleStartedAt,
          canUseCanvas: reserved.policy.canUseCanvas,
          canUseAdvancedModel: reserved.policy.canUseAdvancedModel,
          canSaveHistory: reserved.policy.canSaveHistory,
          hasHdVoice: reserved.policy.hasHdVoice,
          dateKey: reserved.dateKey,
        },
      });
    } catch (error) {
      await refundCycleUsdOnFailure(
        uid,
        reserved.dateKey,
        reserved.reservedUsd,
        reserved.cycleStartedAt,
        reserved.budgetUsd,
        true
      );
      logger.error("geminiRouter Vertex AI error (USD refunded):", error);
      res.status(500).json({
        error: "Failed to generate content via Vertex AI.",
        details: error && error.message ? error.message : String(error),
      });
    }
  }
);

/**
 * Cloud Function transaccional para canjear códigos de activación y acreditar referidos.
 * Todos los planes son mensuales (30 días por defecto o según duration_hours del código).
 */
exports.redeemActivationCode = onRequest(
  {
    region: "us-central1",
    cors: true,
    timeoutSeconds: 30,
    memory: "256MiB",
  },
  async (req, res) => {
    if (req.method !== "POST") {
      res.status(405).json({ error: "Method Not Allowed. Use POST." });
      return;
    }

    let decodedToken;
    try {
      decodedToken = await verifyAuthHeader(req);
    } catch (authError) {
      res.status(authError.statusCode || 401).json({
        success: false,
        message: authError.message || "No autorizado.",
      });
      return;
    }

    const uid = decodedToken.uid;
    const body = req.body || {};
    const rawCode = typeof body.code === "string" ? body.code.trim().toUpperCase() : "";
    const rawReferredBy =
      typeof body.referredByCode === "string"
        ? body.referredByCode.trim().toUpperCase()
        : "";

    if (!rawCode) {
      res.status(400).json({
        success: false,
        message: "Por favor, ingresa un código de activación.",
      });
      return;
    }

    const db = getDb();
    const codeRef = db.collection("activation_codes").doc(rawCode);
    const userRef = db.collection("users").doc(uid);

    try {
      // Buscar posible referente antes de la transacción
      const preSnap = await codeRef.get();
      if (!preSnap.exists) {
        res.status(404).json({
          success: false,
          message: "Código inválido o no encontrado. Verifica el texto e intenta de nuevo.",
        });
        return;
      }

      const preData = preSnap.data() || {};
      const candidateRefCode =
        (preData.referred_by_code || preData.referredByCode || rawReferredBy || "")
          .toString()
          .trim()
          .toUpperCase();

      let referrerUid = null;
      if (candidateRefCode) {
        const refIndexSnap = await db
          .collection("referral_codes")
          .doc(candidateRefCode)
          .get();
        if (refIndexSnap.exists && refIndexSnap.data() && refIndexSnap.data().uid) {
          referrerUid = refIndexSnap.data().uid;
        } else {
          const userQuery = await db
            .collection("users")
            .where("referral_code", "==", candidateRefCode)
            .limit(1)
            .get();
          if (!userQuery.empty) {
            referrerUid = userQuery.docs[0].id;
          }
        }
        // Nunca auto-referirse
        if (referrerUid === uid) {
          referrerUid = null;
        }
      }

      // Configuración de comisiones por referidos (5 Bs plan 50 Bs / 15 Bs plan 100 Bs; solo esos dos planes)
      let monetizationCfg = {};
      try {
        const cfgSnap = await db.collection("app_config").doc("monetization").get();
        if (cfgSnap.exists && cfgSnap.data()) {
          monetizationCfg = cfgSnap.data();
        }
      } catch (_) {}

      const result = await db.runTransaction(async (tx) => {
        const codeSnap = await tx.get(codeRef);
        if (!codeSnap.exists) {
          return {
            status: 404,
            payload: {
              success: false,
              message: "Código inválido o no encontrado.",
            },
          };
        }

        const codeData = codeSnap.data() || {};
        if (codeData.is_active !== true) {
          return {
            status: 400,
            payload: {
              success: false,
              message: "Este código ha sido desactivado por administración.",
            },
          };
        }

        const maxUses = typeof codeData.max_uses === "number" ? codeData.max_uses : 0;
        const currentUses =
          typeof codeData.current_uses === "number" ? codeData.current_uses : 0;
        if (maxUses > 0 && currentUses >= maxUses) {
          return {
            status: 400,
            payload: {
              success: false,
              message: "Este código ya alcanzó su límite máximo de usos.",
            },
          };
        }

        if (codeData.expires_at) {
          const expDate =
            typeof codeData.expires_at.toDate === "function"
              ? codeData.expires_at.toDate()
              : new Date(codeData.expires_at);
          if (!isNaN(expDate.getTime()) && Date.now() > expDate.getTime()) {
            return {
              status: 400,
              payload: {
                success: false,
                message: "Este código de activación ha expirado.",
              },
            };
          }
        }

        const redeemedBy = Array.isArray(codeData.redeemed_by)
          ? codeData.redeemed_by
          : [];
        if (redeemedBy.includes(uid)) {
          return {
            status: 400,
            payload: {
              success: false,
              message: "Ya canjeaste este código anteriormente.",
            },
          };
        }

        const rawTier = (codeData.tier || "mensual_20bs").toString().trim().toLowerCase();
        let tier = "mensual_20bs";
        if (rawTier === "tutor_vip" || rawTier === "tutorvip" || rawTier === "tutor_100bs") {
          tier = "tutor_vip";
        } else if (
          rawTier === "vitalicio_50bs" ||
          rawTier === "vitalicio" ||
          rawTier === "completo_50bs" ||
          rawTier === "estandar_50bs"
        ) {
          tier = "vitalicio_50bs";
        }

        // Todos los planes son MENSUALES (30 días = 720h por defecto)
        const durationHours =
          typeof codeData.duration_hours === "number" && codeData.duration_hours > 0
            ? codeData.duration_hours
            : 720;
        const now = new Date();
        const expiresAt = new Date(now.getTime() + durationHours * 60 * 60 * 1000);

        const isVip = tier === "vitalicio_50bs" || tier === "tutor_vip";
        const isTutorVip = tier === "tutor_vip";
        const alreadyPaidCommission = codeData.referral_commission_paid === true;
        const commissionBs = computeReferralCommissionBs(tier, monetizationCfg);
        let commissionCredited = false;

        if (referrerUid && !alreadyPaidCommission && commissionBs > 0) {
          const referrerRef = db.collection("users").doc(referrerUid);
          const referrerSnap = await tx.get(referrerRef);
          if (referrerSnap.exists) {
            const refData = referrerSnap.data() || {};
            const currentBalance =
              typeof refData.referral_balance_bs === "number"
                ? refData.referral_balance_bs
                : typeof refData.referralBalanceBs === "number"
                  ? refData.referralBalanceBs
                  : 0;
            const currentCount =
              typeof refData.referred_friends_count === "number"
                ? refData.referred_friends_count
                : typeof refData.referredFriendsCount === "number"
                  ? refData.referredFriendsCount
                  : 0;

            const nextBalance = currentBalance + commissionBs;
            const nextCount = currentCount + 1;
            tx.set(
              referrerRef,
              {
                referral_balance_bs: nextBalance,
                referralBalanceBs: nextBalance,
                referred_friends_count: nextCount,
                referredFriendsCount: nextCount,
                updated_at: admin.firestore.FieldValue.serverTimestamp(),
              },
              { merge: true }
            );
            commissionCredited = true;
          }
        }

        tx.update(codeRef, {
          current_uses: currentUses + 1,
          redeemed_by: admin.firestore.FieldValue.arrayUnion(uid),
          referral_commission_paid: alreadyPaidCommission || commissionCredited,
          ...(candidateRefCode ? { referred_by_code: candidateRefCode } : {}),
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
        });

        tx.set(
          userRef,
          {
            tier,
            access_tier: tier,
            subscription_status: "active",
            is_vip: isVip,
            is_tutor_vip: isTutorVip,
            expires_at: expiresAt.toISOString(),
            expiresAt: expiresAt.toISOString(),
            plan_activated_at: now.toISOString(),
            planActivatedAt: now.toISOString(),
            last_redeemed_code: rawCode,
            ...(candidateRefCode && referrerUid
              ? {
                  referred_by_code: candidateRefCode,
                  referredByCode: candidateRefCode,
                }
              : {}),
            updated_at: admin.firestore.FieldValue.serverTimestamp(),
          },
          { merge: true }
        );

        return {
          status: 200,
          payload: {
            success: true,
            code: rawCode,
            tier,
            durationHours,
            expiresAt: expiresAt.toISOString(),
            referredByCode: referrerUid ? candidateRefCode : null,
            referralCommissionCredited: commissionCredited,
            referralCommissionBs: commissionCredited ? commissionBs : 0,
            message: isTutorVip
              ? "¡Plan Tutor Premium Mensual (30 días) activado con éxito!"
              : isVip
                ? "¡Plan Completo Mensual (30 días) activado con éxito!"
                : "¡Plan Básico Mensual (30 días) activado con éxito!",
          },
        };
      });

      // Sincronizar Custom Claims en Firebase Auth para acceso inmediato a Storage (/audio_hd/)
      if (result.status === 200 && result.payload && result.payload.tier) {
        try {
          const activatedTier = result.payload.tier;
          const activatedPolicy = PLAN_AI_POLICIES[activatedTier] || PLAN_AI_POLICIES.free;
          const userRecord = await admin.auth().getUser(uid);
          const existingClaims = userRecord.customClaims || {};
          await admin.auth().setCustomUserClaims(uid, {
            ...existingClaims,
            plan: activatedPolicy.claimPlan,
            tier: activatedTier,
            hasHdVoice: activatedPolicy.hasHdVoice === true,
          });
          result.payload.claimsUpdated = true;
        } catch (claimsErr) {
          logger.warn("Custom claims update skipped (non-fatal):", claimsErr.message);
        }
      }

      res.status(result.status).json(result.payload);
    } catch (error) {
      logger.error("redeemActivationCode transaction error:", error);
      res.status(500).json({
        success: false,
        message: "Error al validar el código en el servidor. Intenta de nuevo.",
      });
    }
  }
);

// =============================================================================
// ARQUITECTURA HÍBRIDA 2026: ENTREGA SEGURA DE DINÁMICAS OFICIALES (804 JSON)
// =============================================================================
const {
  FREE_OFFICIAL_WEEKLY_LIMIT,
  FREE_OFFICIAL_CYCLE_HOURS,
  OFFICIAL_RATE_LIMIT_PER_MIN,
  computeOfficialWeightFactor,
  normalizeOfficialPreguntaId,
  resolveOfficialPersistencePolicy,
  computeProportionalCostPercent,
  sanitizeOfficialDynamicPayload,
} = require("./official_dynamic_helpers");

const OFFICIAL_DYNAMICS_BUCKET = "esfm-2027.firebasestorage.app";
const OFFICIAL_DYNAMICS_PREFIX = "dinamicas_oficiales_2026";
const OFFICIAL_DYNAMICS_INDEX_COLLECTION = "official_dynamics_index";
const OFFICIAL_DYNAMICS_INDEX_DOC = "v2026";
const AUDIO_SIGNED_URL_TTL_MS = 15 * 60 * 1000;
const INDEX_CACHE_TTL_MS = 5 * 60 * 1000;
const INDEX_FORCE_REFRESH_MIN_GAP_MS = 15 * 1000;
const MAX_PAYLOAD_CACHE_ITEMS = 150;

let _officialIndexCache = {
  fetchedAtMs: 0,
  items: null,
};
const _officialPayloadCache = new Map();

function getOfficialBucket() {
  getDb();
  return admin.storage().bucket(OFFICIAL_DYNAMICS_BUCKET);
}

function setCachedOfficialPayload(preguntaId, entry) {
  if (_officialPayloadCache.has(preguntaId)) {
    _officialPayloadCache.delete(preguntaId);
  }
  _officialPayloadCache.set(preguntaId, entry);
  if (_officialPayloadCache.size > MAX_PAYLOAD_CACHE_ITEMS) {
    const oldestKey = _officialPayloadCache.keys().next().value;
    if (oldestKey) _officialPayloadCache.delete(oldestKey);
  }
}

async function getOfficialIndexEntry(preguntaId) {
  const nowMs = Date.now();
  const isFresh =
    _officialIndexCache.items !== null &&
    nowMs - _officialIndexCache.fetchedAtMs < INDEX_CACHE_TTL_MS;

  if (isFresh && _officialIndexCache.items[preguntaId]) {
    return _officialIndexCache.items[preguntaId];
  }

  const canRefresh =
    !isFresh || nowMs - _officialIndexCache.fetchedAtMs >= INDEX_FORCE_REFRESH_MIN_GAP_MS;

  if (canRefresh) {
    try {
      const snap = await getDb()
        .collection(OFFICIAL_DYNAMICS_INDEX_COLLECTION)
        .doc(OFFICIAL_DYNAMICS_INDEX_DOC)
        .get();
      if (snap.exists && snap.data() && typeof snap.data().items === "object") {
        _officialIndexCache = {
          fetchedAtMs: nowMs,
          items: snap.data().items,
        };
      } else if (_officialIndexCache.items === null) {
        _officialIndexCache = { fetchedAtMs: nowMs, items: {} };
      }
    } catch (err) {
      logger.warn("Failed to read official_dynamics_index/v2026:", err.message);
    }
  }

  return _officialIndexCache.items ? _officialIndexCache.items[preguntaId] || null : null;
}

async function loadOfficialDynamicFromStorage(preguntaId, indexMeta) {
  const cached = _officialPayloadCache.get(preguntaId);
  if (cached && indexMeta && indexMeta.sha256 && cached.sha256 === indexMeta.sha256) {
    return cached;
  }

  const objectPath = `${OFFICIAL_DYNAMICS_PREFIX}/${preguntaId}.json`;
  const file = getOfficialBucket().file(objectPath);
  const [exists] = await file.exists();
  if (!exists) {
    return null;
  }

  const [buffer] = await file.download();
  const text = buffer.toString("utf8");
  const payloadJson = sanitizeOfficialDynamicPayload(JSON.parse(text));
  const frames = Array.isArray(payloadJson.f) ? payloadJson.f.length : 3;
  const bytes = buffer.byteLength;
  const weightFactor =
    indexMeta && typeof indexMeta.weightFactor === "number"
      ? indexMeta.weightFactor
      : computeOfficialWeightFactor(bytes, frames);
  const version =
    (indexMeta && indexMeta.version) ||
    (payloadJson.meta && payloadJson.meta.schemaVersion) ||
    "2.0";
  const sha256 = (indexMeta && indexMeta.sha256) || null;
  const hasAudio = Boolean(indexMeta && indexMeta.hasAudio);

  const entry = {
    payloadJson,
    bytes,
    frames,
    weightFactor,
    version: String(version),
    sha256,
    hasAudio,
  };
  setCachedOfficialPayload(preguntaId, entry);
  return entry;
}

/**
 * Reserva atómicamente cuota proporcional (planes pagos) o prueba semanal (plan gratuito 0 Bs)
 * en `users/{uid}`, aplicando además rate-limit anti-scraping por minuto.
 */
async function reserveOfficialDynamicQuotaAtomically(uid, decodedToken, weightFactor) {
  const db = getDb();
  const dateKey = getTodayDateKey();
  const userRef = db.collection("users").doc(uid);

  return await db.runTransaction(async (tx) => {
    const snap = await tx.get(userRef);
    const data = snap.exists ? snap.data() || {} : {};
    const now = new Date();

    // Anti-scraping: máximo 15 solicitudes por minuto por usuario
    const minuteKey = now.toISOString().slice(0, 16);
    const storedMinKey =
      typeof data.official_dynamic_last_min === "string" ? data.official_dynamic_last_min : "";
    const currentMinHits =
      storedMinKey === minuteKey && typeof data.official_dynamic_hits_minute === "number"
        ? data.official_dynamic_hits_minute
        : 0;

    if (currentMinHits >= OFFICIAL_RATE_LIMIT_PER_MIN) {
      return {
        rateLimited: true,
        allowed: false,
        forbidden: false,
      };
    }

    const tier = resolveEffectivePlanTier(data, decodedToken);
    const policy = PLAN_AI_POLICIES[tier] || PLAN_AI_POLICIES.free;
    const persistencePolicy = resolveOfficialPersistencePolicy(tier);

    // -------------------------------------------------------------------------
    // CASO 0: Crédito de Ejemplo Interactivo Gratis por compartir referido
    //         Consume 1 crédito de `bonus_interactive_examples` a 0% de cuota.
    // -------------------------------------------------------------------------
    const bonusInteractive =
      typeof data.bonus_interactive_examples === "number"
        ? Math.max(0, Math.floor(data.bonus_interactive_examples))
        : 0;
    if (bonusInteractive > 0) {
      const remainingBonus = bonusInteractive - 1;
      tx.set(
        userRef,
        {
          bonus_interactive_examples: remainingBonus,
          official_dynamic_last_min: minuteKey,
          official_dynamic_hits_minute: currentMinHits + 1,
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true }
      );
      return {
        rateLimited: false,
        forbidden: false,
        allowed: true,
        tier,
        policy,
        persistencePolicy,
        usedBonusInteractiveExample: true,
        bonusInteractiveExamplesRemaining: remainingBonus,
        costPercent: 0,
        usedPercent:
          typeof data.ai_usage_percent_today === "number"
            ? roundPct(data.ai_usage_percent_today)
            : 0,
        remainingPercent: roundPct(
          Math.max(
            0,
            100 -
              (typeof data.ai_usage_percent_today === "number"
                ? data.ai_usage_percent_today
                : 0)
          )
        ),
        usedToday:
          typeof data.ai_queries_used_today === "number" ? data.ai_queries_used_today : 0,
        dateKey,
        cycleStartedAt:
          typeof data.ai_cycle_started_at === "string"
            ? data.ai_cycle_started_at
            : now.toISOString(),
      };
    }

    // -------------------------------------------------------------------------
    // CASO A: Plan Gratuito (0 Bs) -> hasta 3 dinámicas oficiales / semana (168h) RAM-only
    // -------------------------------------------------------------------------
    if (tier === "free") {
      const trialStartDate = parseFirestoreDate(data.free_official_cycle_start_at);
      const trialCycleMs = FREE_OFFICIAL_CYCLE_HOURS * 60 * 60 * 1000;
      const trialExpired =
        !trialStartDate || now.getTime() - trialStartDate.getTime() >= trialCycleMs;

      const currentTrials = trialExpired
        ? 0
        : typeof data.free_official_trials_used === "number"
          ? Math.max(0, Math.floor(data.free_official_trials_used))
          : 0;
      const effectiveTrialStartIso = trialExpired
        ? now.toISOString()
        : trialStartDate.toISOString();

      if (currentTrials >= FREE_OFFICIAL_WEEKLY_LIMIT) {
        return {
          rateLimited: false,
          forbidden: true,
          forbiddenReason: "free_official_trial_exhausted",
          allowed: false,
          tier,
          policy,
          persistencePolicy,
          trialsUsed: currentTrials,
          trialsLimit: FREE_OFFICIAL_WEEKLY_LIMIT,
          trialCycleStartedAt: effectiveTrialStartIso,
          dateKey,
        };
      }

      const nextTrials = currentTrials + 1;
      tx.set(
        userRef,
        {
          free_official_trials_used: nextTrials,
          free_official_cycle_start_at: effectiveTrialStartIso,
          official_dynamic_last_min: minuteKey,
          official_dynamic_hits_minute: currentMinHits + 1,
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true }
      );

      return {
        rateLimited: false,
        forbidden: false,
        allowed: true,
        tier,
        policy,
        persistencePolicy,
        costPercent: 0,
        usedPercent:
          typeof data.ai_usage_percent_today === "number"
            ? roundPct(data.ai_usage_percent_today)
            : 0,
        remainingPercent: roundPct(
          Math.max(
            0,
            100 -
              (typeof data.ai_usage_percent_today === "number"
                ? data.ai_usage_percent_today
                : 0)
          )
        ),
        usedToday:
          typeof data.ai_queries_used_today === "number" ? data.ai_queries_used_today : 0,
        dateKey,
        cycleStartedAt: effectiveTrialStartIso,
        trialsUsed: nextTrials,
        trialsLimit: FREE_OFFICIAL_WEEKLY_LIMIT,
        trialCycleStartedAt: effectiveTrialStartIso,
      };
    }

    // -------------------------------------------------------------------------
    // CASO B: Planes Pagos (19 Bs / 50 Bs / 100 Bs) -> cobro reducido proporcional al peso
    // -------------------------------------------------------------------------
    const baseCost = policy.officialDynamicBasePercent;
    if (typeof baseCost !== "number" || baseCost <= 0) {
      return {
        rateLimited: false,
        forbidden: true,
        forbiddenReason: "canvas_requires_paid_plan",
        allowed: false,
        tier,
        policy,
        persistencePolicy,
        dateKey,
      };
    }

    const costPercent = computeProportionalCostPercent(baseCost, weightFactor);
    const budgetUsd = policy.cycleBudgetUsd;
    const costUsd = energyPercentToUsd(costPercent, budgetUsd);

    const { currentUsedUsd, currentQueriesCount, effectiveCycleStartedAtIso } =
      resolveCycleStateFromUserData(data, policy, dateKey, now);

    const currentUsedPercent = Math.min(100, usdToEnergyPercent(currentUsedUsd, budgetUsd));

    if (currentUsedUsd + costUsd > budgetUsd + 1e-6) {
      return {
        rateLimited: false,
        forbidden: false,
        allowed: false,
        tier,
        policy,
        persistencePolicy,
        budgetUsd,
        usedUsd: currentUsedUsd,
        costUsd,
        usedPercent: roundPct(currentUsedPercent),
        remainingPercent: roundPct(Math.max(0, 100 - currentUsedPercent)),
        costPercent,
        usedToday: currentQueriesCount,
        dateKey,
        cycleStartedAt: effectiveCycleStartedAtIso,
      };
    }

    const nextUsedUsd = roundUsd(currentUsedUsd + costUsd);
    const nextUsedPercent = roundPct(Math.min(100, usdToEnergyPercent(nextUsedUsd, budgetUsd)));
    const nextQueriesCount = currentQueriesCount + 1;

    tx.set(
      userRef,
      {
        ai_usage_usd_cycle: nextUsedUsd,
        ai_cycle_budget_usd: budgetUsd,
        ai_usage_percent: nextUsedPercent,
        ai_usage_percent_today: nextUsedPercent,
        ai_queries_used_today: nextQueriesCount,
        ai_quota_date: dateKey,
        ai_cycle_started_at: effectiveCycleStartedAtIso,
        cycle_started_at: effectiveCycleStartedAtIso,
        ai_last_query_at: admin.firestore.FieldValue.serverTimestamp(),
        official_dynamic_last_min: minuteKey,
        official_dynamic_hits_minute: currentMinHits + 1,
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    return {
      rateLimited: false,
      forbidden: false,
      allowed: true,
      tier,
      policy,
      persistencePolicy,
      budgetUsd,
      usedUsd: nextUsedUsd,
      costUsd,
      costPercent,
      usedPercent: nextUsedPercent,
      remainingPercent: roundPct(Math.max(0, 100 - nextUsedPercent)),
      usedToday: nextQueriesCount,
      dateKey,
      cycleStartedAt: effectiveCycleStartedAtIso,
      trialsUsed: null,
      trialsLimit: null,
    };
  });
}

async function refundFreeOfficialTrialOnFailure(uid, trialCycleStartedAt) {
  try {
    const db = getDb();
    const userRef = db.collection("users").doc(uid);
    await db.runTransaction(async (tx) => {
      const snap = await tx.get(userRef);
      if (!snap.exists) return;
      const data = snap.data() || {};
      if (data.free_official_cycle_start_at !== trialCycleStartedAt) return;
      const used =
        typeof data.free_official_trials_used === "number"
          ? data.free_official_trials_used
          : 0;
      tx.update(userRef, {
        free_official_trials_used: Math.max(0, used - 1),
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      });
    });
  } catch (err) {
    logger.warn("Free official trial refund failed (non-fatal):", err.message);
  }
}

async function buildSignedAudioInfo(preguntaId, hasAudio) {
  if (!hasAudio) {
    return { available: false, signedUrl: null, expiresAt: null };
  }
  try {
    const expiresMs = Date.now() + AUDIO_SIGNED_URL_TTL_MS;
    const audioFile = getOfficialBucket().file(
      `${OFFICIAL_DYNAMICS_PREFIX}/${preguntaId}.mp3`
    );
    const [signedUrl] = await audioFile.getSignedUrl({
      version: "v4",
      action: "read",
      expires: expiresMs,
    });
    return {
      available: true,
      signedUrl,
      expiresAt: new Date(expiresMs).toISOString(),
    };
  } catch (err) {
    logger.warn(`Signed URL for ${preguntaId}.mp3 unavailable:`, err.message);
    return { available: false, signedUrl: null, expiresAt: null };
  }
}

/**
 * Cloud Function segura para entrega bajo demanda de dinámicas oficiales 2026:
 * - Valida Firebase Auth Bearer token + plan activo en Firestore.
 * - Plan Gratuito (0 Bs): hasta 3 pruebas semanales RAM-only; al 4to intento 403 (upsell).
 * - Planes Pagos: cobro proporcional al peso real (`weightFactor` en [0.50, 1.45]).
 * - Política de persistencia: `encrypted_offline` (50/100 Bs) vs `ram_only` (19/0 Bs).
 */
exports.getOfficialDynamic = onRequest(
  {
    region: "us-central1",
    cors: true,
    timeoutSeconds: 30,
    memory: "512MiB",
  },
  async (req, res) => {
    if (req.method !== "POST") {
      res.status(405).json({ error: "Method Not Allowed. Use POST." });
      return;
    }

    let decodedToken;
    try {
      decodedToken = await verifyAuthHeader(req);
    } catch (authError) {
      res.status(authError.statusCode || 401).json({
        error: authError.message || "Unauthorized",
      });
      return;
    }

    const uid = decodedToken.uid;
    const body = req.body || {};
    const preguntaId = normalizeOfficialPreguntaId(body.preguntaId, body.repoId);
    if (!preguntaId) {
      res.status(400).json({
        error: "Invalid or missing 'preguntaId' (expected q2026_001..q2026_804).",
      });
      return;
    }

    // 1) Obtener metadatos del índice (para conocer weightFactor exacto antes de cobrar)
    const indexMeta = await getOfficialIndexEntry(preguntaId);
    let preloadedDynamic = null;
    let weightFactor =
      indexMeta && typeof indexMeta.weightFactor === "number"
        ? indexMeta.weightFactor
        : null;

    if (weightFactor === null) {
      // Fallback seguro si el archivo ya está en GCS pero aún no en el índice
      try {
        preloadedDynamic = await loadOfficialDynamicFromStorage(preguntaId, null);
      } catch (storageErr) {
        logger.error("Fallback GCS read failed:", storageErr);
        res.status(503).json({
          error: "Unable to access official dynamic storage.",
        });
        return;
      }
      if (!preloadedDynamic) {
        res.status(404).json({
          error: `Official dynamic '${preguntaId}' is not available yet.`,
          preguntaId,
          notFound: true,
        });
        return;
      }
      weightFactor = preloadedDynamic.weightFactor;
    }

    // 2) Validar plan + pruebas semanales (0 Bs) o cuota proporcional (19/50/100 Bs)
    let reserved;
    try {
      reserved = await reserveOfficialDynamicQuotaAtomically(
        uid,
        decodedToken,
        weightFactor
      );
    } catch (dbErr) {
      logger.error("Official dynamic quota reservation failed:", dbErr);
      res.status(503).json({
        error: "Unable to verify plan quota in Cloud Firestore.",
      });
      return;
    }

    if (reserved.rateLimited) {
      res.status(429).json({
        error: "Demasiadas solicitudes en un minuto. Espera unos segundos e intenta de nuevo.",
        isRateLimited: true,
      });
      return;
    }

    if (reserved.forbidden) {
      const isTrialExhausted =
        reserved.forbiddenReason === "free_official_trial_exhausted";
      res.status(403).json({
        error: isTrialExhausted
          ? "Ya usaste tus 3 dinámicas oficiales gratuitas de esta semana. Activa el Plan Básico (19 Bs) o Completo (50 Bs) para continuar."
          : "Tu plan actual no permite abrir dinámicas visuales oficiales.",
        forbiddenReason: reserved.forbiddenReason,
        tier: reserved.tier,
        trialsUsed: reserved.trialsUsed ?? null,
        trialsLimit: reserved.trialsLimit ?? null,
        trialCycleStartedAt: reserved.trialCycleStartedAt ?? null,
      });
      return;
    }

    if (!reserved.allowed) {
      const cycleText = reserved.policy.cycleLabel || "próximo ciclo";
      res.status(429).json({
        error: `Alcanzaste el 100% de tu energía de IA (recarga ${cycleText}).`,
        isQuotaExceeded: true,
        quota: {
          usedPercent: reserved.usedPercent,
          remainingPercent: reserved.remainingPercent,
          costPercent: reserved.costPercent,
          usedToday: reserved.usedToday,
          tier: reserved.tier,
          cycleType: reserved.policy.cycleType,
          cycleHours: reserved.policy.cycleHours,
          cycleStartedAt: reserved.cycleStartedAt,
          dateKey: reserved.dateKey,
        },
      });
      return;
    }

    // 3) Cargar JSON desde caché LRU o Cloud Storage privado (con reembolso si falla)
    let dynamicData = preloadedDynamic;
    try {
      if (!dynamicData) {
        dynamicData = await loadOfficialDynamicFromStorage(preguntaId, indexMeta);
      }
      if (!dynamicData) {
        if (reserved.tier === "free") {
          await refundFreeOfficialTrialOnFailure(uid, reserved.trialCycleStartedAt);
        } else {
          await refundCycleUsdOnFailure(
            uid,
            reserved.dateKey,
            reserved.costUsd || 0,
            reserved.cycleStartedAt,
            reserved.budgetUsd || reserved.policy.cycleBudgetUsd,
            true
          );
        }
        res.status(404).json({
          error: `Official dynamic '${preguntaId}' not found in private storage.`,
          preguntaId,
          notFound: true,
        });
        return;
      }

      const audio = await buildSignedAudioInfo(preguntaId, dynamicData.hasAudio);

      res.status(200).json({
        source: "official_2026",
        preguntaId,
        version: dynamicData.version,
        sha256: dynamicData.sha256,
        persistencePolicy: reserved.persistencePolicy,
        payloadJson: dynamicData.payloadJson,
        audio,
        billing: {
          jsonBytes: dynamicData.bytes,
          frameCount: dynamicData.frames,
          weightFactor: dynamicData.weightFactor,
          estimatedTokens: Math.ceil(dynamicData.bytes / 4),
          costUsd: reserved.costUsd ?? 0,
          costPercent: reserved.costPercent,
        },
        quota: {
          usedPercent: reserved.usedPercent,
          remainingPercent: reserved.remainingPercent,
          costPercent: reserved.costPercent,
          costUsd: reserved.costUsd ?? 0,
          usedUsd: reserved.usedUsd ?? 0,
          budgetUsd: reserved.budgetUsd ?? reserved.policy.cycleBudgetUsd,
          usedToday: reserved.usedToday,
          tier: reserved.tier,
          cycleType: reserved.policy.cycleType,
          cycleHours: reserved.policy.cycleHours,
          cycleStartedAt: reserved.cycleStartedAt,
          canUseCanvas: reserved.policy.canUseCanvas,
          canUseAdvancedModel: reserved.policy.canUseAdvancedModel,
          canSaveHistory: reserved.policy.canSaveHistory,
          hasHdVoice: reserved.policy.hasHdVoice,
          dateKey: reserved.dateKey,
          freeOfficialTrialsUsed: reserved.trialsUsed,
          freeOfficialTrialsLimit: reserved.trialsLimit,
        },
      });
    } catch (err) {
      if (reserved.tier === "free") {
        await refundFreeOfficialTrialOnFailure(uid, reserved.trialCycleStartedAt);
      } else {
        await refundCycleUsdOnFailure(
          uid,
          reserved.dateKey,
          reserved.costUsd || 0,
          reserved.cycleStartedAt,
          reserved.budgetUsd || reserved.policy.cycleBudgetUsd,
          true
        );
      }
      logger.error(`getOfficialDynamic failed for ${preguntaId} (refunded):`, err);
      res.status(500).json({
        error: "Failed to load official dynamic.",
      });
    }
  }
);

// =============================================================================
// MOTOR DE VOZ HD BAJO DEMANDA: Google Cloud TTS Chirp 3 HD (Planes Completo/VIP)
// =============================================================================
const MAX_TTS_CHARS = 1200;
const MAX_NAME_TTS_CHARS = 32;
const MAX_ONBOARDING_TTS_CHARS = 320;
const CHIRP3_MALE_VOICE_NAME = "es-US-Chirp3-HD-Orus";
const CHIRP3_FEMALE_VOICE_NAME = "es-US-Chirp3-HD-Aoede";
const SHARED_AUDIO_PREFIX = "audio_hd_shared";
const ONBOARDING_AUDIO_PREFIX = "audio_hd_onboarding";
const ONBOARDING_CACHE_KEY_REGEX = /^(welcome|kai)_onboarding_[a-z0-9_]{1,48}$/;

function resolveChirpVoiceName(personaRaw) {
  const persona =
    typeof personaRaw === "string" ? personaRaw.trim().toLowerCase() : "male";
  if (persona === "female" || persona === "femenino" || persona === "profezorra") {
    return CHIRP3_FEMALE_VOICE_NAME;
  }
  return CHIRP3_MALE_VOICE_NAME;
}

function sanitizeNeutralStudentName(raw) {
  if (typeof raw !== "string") return "";
  const cleaned = raw
    .replace(/[^\p{L}\s'-]/gu, " ")
    .replace(/\s+/g, " ")
    .trim();
  if (!cleaned) return "";
  const firstToken = cleaned.split(" ").slice(0, 2).join(" ");
  return firstToken.slice(0, MAX_NAME_TTS_CHARS).trim();
}

function resolveSharedStorageAudioPath({
  mode,
  cacheKey,
  questionId,
  voiceName,
  cleanText,
}) {
  if (mode === "onboarding_shared") {
    if (typeof cacheKey === "string" && ONBOARDING_CACHE_KEY_REGEX.test(cacheKey.trim())) {
      return `${ONBOARDING_AUDIO_PREFIX}/${cacheKey.trim()}.mp3`;
    }
    return null;
  }

  const isFemale = voiceName === CHIRP3_FEMALE_VOICE_NAME;
  const officialId = normalizeOfficialPreguntaId(questionId, null);
  if (officialId) {
    // Almacena el MP3 junto al JSON oficial de la pregunta en dinamicas_oficiales_2026/
    return isFemale
      ? `${OFFICIAL_DYNAMICS_PREFIX}/${officialId}_female.mp3`
      : `${OFFICIAL_DYNAMICS_PREFIX}/${officialId}.mp3`;
  }

  const textHash = crypto
    .createHash("sha256")
    .update(`${voiceName}|${cleanText}`)
    .digest("hex")
    .slice(0, 24);
  const genderTag = isFemale ? "female" : "male";
  return `${SHARED_AUDIO_PREFIX}/${genderTag}_${textHash}.mp3`;
}

async function tryReadSharedAudioFromStorage(storagePath) {
  if (!storagePath) return null;
  try {
    const file = getOfficialBucket().file(storagePath);
    const [exists] = await file.exists();
    if (!exists) return null;
    const [buffer] = await file.download();
    if (!buffer || buffer.length === 0) return null;
    return buffer;
  } catch (err) {
    logger.warn(`Shared audio read skipped (${storagePath}):`, err.message);
    return null;
  }
}

async function trySaveSharedAudioToStorage(storagePath, audioBuffer, metadata = {}) {
  if (!storagePath || !audioBuffer || audioBuffer.length === 0) return false;
  try {
    const file = getOfficialBucket().file(storagePath);
    await file.save(audioBuffer, {
      resumable: false,
      contentType: "audio/mpeg",
      metadata: {
        cacheControl: "public, max-age=31536000",
        metadata,
      },
    });
    return true;
  } catch (err) {
    logger.warn(`Shared audio save skipped (${storagePath}):`, err.message);
    return false;
  }
}

async function reserveTtsUsdAtomically(uid, decodedToken, costUsd) {
  const db = getDb();
  const dateKey = getTodayDateKey();
  const userRef = db.collection("users").doc(uid);

  return await db.runTransaction(async (tx) => {
    const snap = await tx.get(userRef);
    const data = snap.exists ? snap.data() || {} : {};
    const tier = resolveEffectivePlanTier(data, decodedToken);
    const policy = PLAN_AI_POLICIES[tier] || PLAN_AI_POLICIES.free;

    if (!policy.hasHdVoice) {
      return {
        forbidden: true,
        forbiddenReason: "hd_voice_requires_pro_plan",
        allowed: false,
        tier,
        policy,
        dateKey,
      };
    }

    const now = new Date();
    const { currentUsedUsd, currentQueriesCount, effectiveCycleStartedAtIso } =
      resolveCycleStateFromUserData(data, policy, dateKey, now);

    const budgetUsd = policy.cycleBudgetUsd;
    const currentUsedPercent = Math.min(100, usdToEnergyPercent(currentUsedUsd, budgetUsd));
    const costPercent = usdToEnergyPercent(costUsd, budgetUsd);

    if (currentUsedUsd + costUsd > budgetUsd + 1e-6) {
      return {
        forbidden: false,
        allowed: false,
        tier,
        policy,
        budgetUsd,
        usedUsd: currentUsedUsd,
        costUsd,
        costPercent,
        usedPercent: roundPct(currentUsedPercent),
        remainingPercent: roundPct(Math.max(0, 100 - currentUsedPercent)),
        usedToday: currentQueriesCount,
        dateKey,
        cycleStartedAt: effectiveCycleStartedAtIso,
      };
    }

    const nextUsedUsd = roundUsd(currentUsedUsd + costUsd);
    const nextUsedPercent = roundPct(Math.min(100, usdToEnergyPercent(nextUsedUsd, budgetUsd)));

    tx.set(
      userRef,
      {
        ai_usage_usd_cycle: nextUsedUsd,
        ai_cycle_budget_usd: budgetUsd,
        ai_usage_percent: nextUsedPercent,
        ai_usage_percent_today: nextUsedPercent,
        ai_quota_date: dateKey,
        ai_cycle_started_at: effectiveCycleStartedAtIso,
        cycle_started_at: effectiveCycleStartedAtIso,
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    return {
      forbidden: false,
      allowed: true,
      tier,
      policy,
      budgetUsd,
      usedUsd: nextUsedUsd,
      costUsd,
      costPercent,
      usedPercent: nextUsedPercent,
      remainingPercent: roundPct(Math.max(0, 100 - nextUsedPercent)),
      usedToday: currentQueriesCount,
      dateKey,
      cycleStartedAt: effectiveCycleStartedAtIso,
    };
  });
}

/**
 * Cloud Function bajo demanda para narrar respuestas en vivo de la IA con
 * Google Cloud Text-to-Speech `Chirp 3: HD Voices` (`chirp-3.0-generate-001`).
 * - Exclusivo para Plan Completo (`vitalicio_50bs`) y Plan Tutor Premium (`tutor_vip`).
 * - Devuelve audio ligero MP3 mono (~32-48kbps, 24kHz) en base64 para caché local.
 * - Suma el costo real por caracteres al `ai_usage_usd_cycle` del usuario.
 */
exports.synthesizeChirpTts = onRequest(
  {
    region: "us-central1",
    cors: true,
    timeoutSeconds: 30,
    memory: "256MiB",
  },
  async (req, res) => {
    if (req.method !== "POST") {
      res.status(405).json({ error: "Method Not Allowed. Use POST." });
      return;
    }

    let decodedToken;
    try {
      decodedToken = await verifyAuthHeader(req);
    } catch (authError) {
      res.status(authError.statusCode || 401).json({
        error: authError.message || "Unauthorized",
      });
      return;
    }

    const uid = decodedToken.uid;
    const body = req.body || {};
    const mode =
      typeof body.mode === "string" ? body.mode.trim().toLowerCase() : "live";
    const isStudentNameMode = mode === "student_name";
    const isOnboardingSharedMode = mode === "onboarding_shared";
    const cacheKey = typeof body.cacheKey === "string" ? body.cacheKey.trim() : "";
    const questionId = body.questionId ?? body.preguntaId ?? null;

    if (isOnboardingSharedMode && !ONBOARDING_CACHE_KEY_REGEX.test(cacheKey)) {
      res.status(400).json({ error: "Invalid 'cacheKey' for onboarding_shared mode." });
      return;
    }

    const rawText = typeof body.text === "string" ? body.text.trim() : "";
    if (!rawText) {
      res.status(400).json({ error: "Missing required field: 'text'." });
      return;
    }

    const cleanText = isStudentNameMode
      ? sanitizeNeutralStudentName(rawText)
      : isOnboardingSharedMode
        ? rawText.replace(/\s+/g, " ").slice(0, MAX_ONBOARDING_TTS_CHARS)
        : rawText.replace(/\s+/g, " ").slice(0, MAX_TTS_CHARS);
    if (!cleanText) {
      res.status(400).json({ error: "Invalid or empty 'text' field." });
      return;
    }
    const charCount = cleanText.length;
    const costUsd = computeChirpTtsCostUsd(charCount);

    let reserved = null;
    if (!isStudentNameMode && !isOnboardingSharedMode) {
      // En modo `live` (Planes 50 Bs y 100 Bs), SIEMPRE se descuenta la cuota del usuario
      // como si hubiera sintetizado los caracteres, incluso cuando el MP3 ya existía en
      // Cloud Storage (caché compartida colaborativa con costo $0 real para el admin).
      try {
        reserved = await reserveTtsUsdAtomically(uid, decodedToken, costUsd);
      } catch (dbErr) {
        logger.error("synthesizeChirpTts quota reservation failed:", dbErr);
        res.status(503).json({ error: "Unable to verify HD voice quota." });
        return;
      }

      if (reserved.forbidden) {
        res.status(403).json({
          error:
            "La voz HD en vivo está disponible en el Plan Completo (50 Bs) y Plan Tutor Premium (100 Bs).",
          forbiddenReason: reserved.forbiddenReason,
          tier: reserved.tier,
        });
        return;
      }

      if (!reserved.allowed) {
        const cycleText = reserved.policy.cycleLabel || "próximo ciclo";
        res.status(429).json({
          error: `Alcanzaste el 100% de tu energía de IA (recarga ${cycleText}).`,
          isQuotaExceeded: true,
          quota: {
            usedPercent: reserved.usedPercent,
            remainingPercent: reserved.remainingPercent,
            costPercent: reserved.costPercent,
            usedUsd: reserved.usedUsd,
            budgetUsd: reserved.budgetUsd,
            tier: reserved.tier,
            dateKey: reserved.dateKey,
          },
        });
        return;
      }
    }

    // Todo el sistema usa la voz masculina HD (`Orus`). Solo el Lienzo puede pedir
    // `persona: "female"` cuando el ícono de avatar está en Femenino (mismos caracteres).
    const voiceName =
      isStudentNameMode || isOnboardingSharedMode
        ? CHIRP3_MALE_VOICE_NAME
        : resolveChirpVoiceName(body.persona);
    const speakingRate =
      isStudentNameMode || isOnboardingSharedMode
        ? 1.0
        : typeof body.speakingRate === "number" && Number.isFinite(body.speakingRate)
          ? Math.min(Math.max(body.speakingRate, 0.75), 1.35)
          : 1.02;

    const sharedStoragePath = isStudentNameMode
      ? null
      : resolveSharedStorageAudioPath({
          mode,
          cacheKey,
          questionId,
          voiceName,
          cleanText,
        });

    try {
      getDb();

      // 1) Caché compartida en Cloud Storage: si otro usuario ya generó este MP3,
      //    lo servimos directamente sin llamar a Google Cloud TTS ($0 costo real de API).
      let audioBase64 = "";
      let fromSharedCache = false;
      if (sharedStoragePath) {
        const cachedBuf = await tryReadSharedAudioFromStorage(sharedStoragePath);
        if (cachedBuf) {
          audioBase64 = cachedBuf.toString("base64");
          fromSharedCache = true;
        }
      }

      // 2) Si no existía en Storage, sintetizamos con Chirp 3 HD y lo guardamos en Storage
      //    para que todos los usuarios siguientes lo reutilicen a $0 costo de API.
      if (!audioBase64) {
        const tokenObj = await admin.credential.applicationDefault().getAccessToken();
        const accessToken = tokenObj && tokenObj.access_token ? tokenObj.access_token : null;
        if (!accessToken) {
          throw new Error("Unable to acquire GCP ADC access token for Cloud TTS.");
        }

        const ttsResp = await fetch(
          "https://texttospeech.googleapis.com/v1/text:synthesize",
          {
            method: "POST",
            headers: {
              Authorization: `Bearer ${accessToken}`,
              "x-goog-user-project": "esfm-2027",
              "Content-Type": "application/json",
            },
            body: JSON.stringify({
              input: { text: cleanText },
              voice: {
                languageCode: "es-US",
                name: voiceName,
              },
              audioConfig: {
                audioEncoding: "MP3",
                sampleRateHertz: 24000,
                speakingRate,
              },
            }),
          }
        );

        if (!ttsResp.ok) {
          const errBody = await ttsResp.text();
          throw new Error(`Cloud TTS HTTP ${ttsResp.status}: ${errBody.slice(0, 300)}`);
        }

        const ttsJson = await ttsResp.json();
        audioBase64 =
          ttsJson && typeof ttsJson.audioContent === "string"
            ? ttsJson.audioContent
            : "";
        if (!audioBase64) {
          throw new Error("Empty audioContent from Google Cloud TTS.");
        }

        if (sharedStoragePath) {
          const audioBuffer = Buffer.from(audioBase64, "base64");
          await trySaveSharedAudioToStorage(sharedStoragePath, audioBuffer, {
            voiceName,
            mode,
            charCount: String(charCount),
          });
        }
      }

      res.status(200).json({
        audioBase64,
        mimeType: "audio/mpeg",
        modelUsed: CHIRP3_HD_MODEL,
        voiceName,
        mode,
        charCount,
        fromSharedCache,
        storagePath: sharedStoragePath,
        billing: {
          charCount,
          pricePer1MCharsUsd: CHIRP3_HD_PRICE_PER_1M_CHARS_USD,
          costUsd: reserved ? reserved.costUsd : costUsd,
          costPercent: reserved ? reserved.costPercent : 0,
        },
        ...(reserved
          ? {
              quota: {
                usedPercent: reserved.usedPercent,
                remainingPercent: reserved.remainingPercent,
                costPercent: reserved.costPercent,
                costUsd: reserved.costUsd,
                usedUsd: reserved.usedUsd,
                budgetUsd: reserved.budgetUsd,
                usedToday: reserved.usedToday,
                tier: reserved.tier,
                cycleType: reserved.policy.cycleType,
                cycleHours: reserved.policy.cycleHours,
                cycleStartedAt: reserved.cycleStartedAt,
                hasHdVoice: reserved.policy.hasHdVoice,
                dateKey: reserved.dateKey,
              },
            }
          : {}),
      });
    } catch (ttsErr) {
      if (reserved) {
        await refundCycleUsdOnFailure(
          uid,
          reserved.dateKey,
          reserved.costUsd,
          reserved.cycleStartedAt,
          reserved.budgetUsd,
          false
        );
      }
      logger.error("synthesizeChirpTts error (USD refunded if reserved):", ttsErr);
      res.status(500).json({
        error: "Failed to synthesize HD voice via Cloud TTS.",
        details: ttsErr && ttsErr.message ? ttsErr.message : String(ttsErr),
      });
    }
  }
);

// =============================================================================
// 5. BONUS DE REFERIDO EN ONBOARDING (1x por usuario invitado; reutilizable para el dueño)
//    - Invitado: recibe +1 simulacro completo oficial de 2h gratis (`bonus_official_simulacros`)
//    - Referidor: recibe +1 ejemplo interactivo gratis (`bonus_interactive_examples`)
//                 y +1 en `referral_signup_count`
// =============================================================================
exports.claimOnboardingReferral = onRequest(
  {
    region: "us-central1",
    cors: true,
    timeoutSeconds: 30,
    memory: "256MiB",
  },
  async (req, res) => {
    if (req.method !== "POST") {
      res.status(405).json({ success: false, message: "Method Not Allowed. Use POST." });
      return;
    }

    let decodedToken;
    try {
      decodedToken = await verifyAuthHeader(req);
    } catch (authError) {
      res.status(authError.statusCode || 401).json({
        success: false,
        message: authError.message || "No autorizado.",
      });
      return;
    }

    const uid = decodedToken.uid;
    const body = req.body || {};
    const rawCode =
      typeof body.referralCode === "string"
        ? body.referralCode.trim().toUpperCase()
        : "";

    if (!rawCode || rawCode.length < 4) {
      res.status(400).json({
        success: false,
        message: "Ingresa un código de referido válido.",
      });
      return;
    }

    const db = getDb();
    try {
      const refCodeSnap = await db.collection("referral_codes").doc(rawCode).get();
      if (!refCodeSnap.exists) {
        res.status(404).json({
          success: false,
          message: "Código de referido no encontrado. Verifica las letras e intenta de nuevo.",
        });
        return;
      }

      const refCodeData = refCodeSnap.data() || {};
      const referrerUid = (refCodeData.uid || "").toString().trim();
      if (!referrerUid) {
        res.status(404).json({
          success: false,
          message: "El código de referido no tiene una cuenta asociada.",
        });
        return;
      }
      if (referrerUid === uid) {
        res.status(400).json({
          success: false,
          message: "No puedes usar tu propio código de referido.",
        });
        return;
      }

      const userRef = db.collection("users").doc(uid);
      const referrerRef = db.collection("users").doc(referrerUid);

      const txResult = await db.runTransaction(async (tx) => {
        const [userSnap, referrerSnap] = await Promise.all([
          tx.get(userRef),
          tx.get(referrerRef),
        ]);

        const userData = userSnap.exists ? userSnap.data() || {} : {};
        if (
          userData.onboarding_referral_claimed === true ||
          (typeof userData.onboarding_referred_by_code === "string" &&
            userData.onboarding_referred_by_code.trim().length > 0)
        ) {
          return {
            status: 400,
            payload: {
              success: false,
              message: "Ya canjeaste un código de referido anteriormente (solo 1 vez por cuenta).",
            },
          };
        }

        if (!referrerSnap.exists) {
          return {
            status: 404,
            payload: {
              success: false,
              message: "La cuenta asociada a este código ya no está disponible.",
            },
          };
        }

        const currentBonusSim =
          typeof userData.bonus_official_simulacros === "number"
            ? Math.max(0, Math.floor(userData.bonus_official_simulacros))
            : 0;
        const nextBonusSim = currentBonusSim + 1;

        const existingReferredBy =
          typeof userData.referred_by_code === "string" && userData.referred_by_code.trim()
            ? userData.referred_by_code.trim().toUpperCase()
            : rawCode;

        tx.set(
          userRef,
          {
            onboarding_referral_claimed: true,
            onboarding_referred_by_code: rawCode,
            referred_by_code: existingReferredBy,
            bonus_official_simulacros: nextBonusSim,
            updated_at: admin.firestore.FieldValue.serverTimestamp(),
          },
          { merge: true }
        );

        const referrerData = referrerSnap.data() || {};
        const currentBonusExamples =
          typeof referrerData.bonus_interactive_examples === "number"
            ? Math.max(0, Math.floor(referrerData.bonus_interactive_examples))
            : 0;
        const currentSignupCount =
          typeof referrerData.referral_signup_count === "number"
            ? Math.max(0, Math.floor(referrerData.referral_signup_count))
            : 0;

        tx.set(
          referrerRef,
          {
            bonus_interactive_examples: currentBonusExamples + 1,
            referral_signup_count: currentSignupCount + 1,
            updated_at: admin.firestore.FieldValue.serverTimestamp(),
          },
          { merge: true }
        );

        return {
          status: 200,
          payload: {
            success: true,
            message:
              "¡Código aplicado! Ganaste 1 Simulacro Oficial completo de 2 horas gratis y tu amigo recibió 1 ejemplo interactivo gratis.",
            referralCode: rawCode,
            bonusOfficialSimulacros: nextBonusSim,
          },
        };
      });

      res.status(txResult.status).json(txResult.payload);
    } catch (err) {
      logger.error("claimOnboardingReferral error:", err);
      res.status(500).json({
        success: false,
        message: "No se pudo validar el código de referido. Intenta de nuevo.",
      });
    }
  }
);

// =============================================================================
// 6. REGISTRO DE SIMULACRO COMPLETO PARA BONUS Y HITO DE 50 REFERIDOS
//    - Si el usuario usó su simulacro oficial gratis de bienvenida, descuenta 1 crédito.
//    - Si fue invitado con código de referido y completa por 1ra vez un simulacro completo,
//      suma +1 a `referral_qualified_simulacro_count` del referidor (meta: 50).
//    - Al llegar a 50/50, otorga Plan Completo (50 Bs / vitalicio_50bs) GRATIS por 30 días.
// =============================================================================
exports.recordReferralSimulacroCompletion = onRequest(
  {
    region: "us-central1",
    cors: true,
    timeoutSeconds: 30,
    memory: "256MiB",
  },
  async (req, res) => {
    if (req.method !== "POST") {
      res.status(405).json({ success: false, message: "Method Not Allowed. Use POST." });
      return;
    }

    let decodedToken;
    try {
      decodedToken = await verifyAuthHeader(req);
    } catch (authError) {
      res.status(authError.statusCode || 401).json({
        success: false,
        message: authError.message || "No autorizado.",
      });
      return;
    }

    const uid = decodedToken.uid;
    const body = req.body || {};
    const consumedBonusSimulacro = body.consumedBonusSimulacro === true;
    const isFullSimulacro = body.isFullSimulacro === true;

    const db = getDb();
    const userRef = db.collection("users").doc(uid);

    try {
      // Pre-lectura fuera de transacción para resolver referrerUid si aplica
      const preSnap = await userRef.get();
      const preData = preSnap.exists ? preSnap.data() || {} : {};
      const onboardingRefCode =
        typeof preData.onboarding_referred_by_code === "string"
          ? preData.onboarding_referred_by_code.trim().toUpperCase()
          : "";
      let referrerUid = null;
      if (
        isFullSimulacro &&
        onboardingRefCode &&
        preData.completed_full_simulacro_for_referral !== true
      ) {
        const refCodeSnap = await db
          .collection("referral_codes")
          .doc(onboardingRefCode)
          .get();
        if (refCodeSnap.exists) {
          const candidateUid = (refCodeSnap.data().uid || "").toString().trim();
          if (candidateUid && candidateUid !== uid) {
            referrerUid = candidateUid;
          }
        }
      }

      const txResult = await db.runTransaction(async (tx) => {
        const userSnap = await tx.get(userRef);
        const userData = userSnap.exists ? userSnap.data() || {} : {};
        const referrerRef = referrerUid
          ? db.collection("users").doc(referrerUid)
          : null;
        const referrerSnap = referrerRef ? await tx.get(referrerRef) : null;

        const currentBonusSim =
          typeof userData.bonus_official_simulacros === "number"
            ? Math.max(0, Math.floor(userData.bonus_official_simulacros))
            : 0;
        const nextBonusSim =
          consumedBonusSimulacro && currentBonusSim > 0
            ? currentBonusSim - 1
            : currentBonusSim;

        const userUpdate = {};
        if (nextBonusSim !== currentBonusSim) {
          userUpdate.bonus_official_simulacros = nextBonusSim;
        }

        let milestoneCredited = false;
        let referrerMilestoneReached = false;
        let referrerQualifiedCount = 0;

        if (
          isFullSimulacro &&
          referrerRef &&
          referrerSnap &&
          referrerSnap.exists &&
          userData.completed_full_simulacro_for_referral !== true
        ) {
          userUpdate.completed_full_simulacro_for_referral = true;
          milestoneCredited = true;

          const refData = referrerSnap.data() || {};
          const transition = computeMilestoneRewardTransition({
            currentQualifiedCount: refData.referral_qualified_simulacro_count || 0,
            alreadyClaimedMilestone: refData.referral_milestone_50_claimed === true,
            currentTier: refData.access_tier || refData.tier || "free",
            currentExpiresAtIso: refData.expires_at || refData.expiresAt || null,
            now: new Date(),
          });

          referrerQualifiedCount = transition.nextQualifiedCount;
          const refUpdate = {
            referral_qualified_simulacro_count: transition.nextQualifiedCount,
            updated_at: admin.firestore.FieldValue.serverTimestamp(),
          };

          if (transition.shouldGrantReward) {
            referrerMilestoneReached = true;
            const grantedTier = transition.grantedTier || "vitalicio_50bs";
            const isVip = grantedTier === "vitalicio_50bs" || grantedTier === "tutor_vip";
            const isTutorVip = grantedTier === "tutor_vip";
            refUpdate.referral_milestone_50_claimed = true;
            refUpdate.referral_milestone_50_granted_at = new Date().toISOString();
            refUpdate.tier = grantedTier;
            refUpdate.access_tier = grantedTier;
            refUpdate.subscription_status = grantedTier;
            refUpdate.is_vip = isVip;
            refUpdate.is_tutor_vip = isTutorVip;
            refUpdate.expires_at = transition.newExpiresAtIso;
            refUpdate.expiresAt = transition.newExpiresAtIso;
            refUpdate.plan_activated_at = new Date().toISOString();
            refUpdate.planActivatedAt = new Date().toISOString();
          }

          tx.set(referrerRef, refUpdate, { merge: true });
        }

        if (Object.keys(userUpdate).length > 0) {
          userUpdate.updated_at = admin.firestore.FieldValue.serverTimestamp();
          tx.set(userRef, userUpdate, { merge: true });
        }

        return {
          success: true,
          bonusOfficialSimulacros: nextBonusSim,
          milestoneCredited,
          referrerMilestoneReached,
          referrerQualifiedCount,
          milestoneTarget: REFERRAL_MILESTONE_TARGET,
        };
      });

      res.status(200).json(txResult);
    } catch (err) {
      logger.error("recordReferralSimulacroCompletion error:", err);
      res.status(500).json({
        success: false,
        message: "No se pudo registrar el avance del simulacro.",
      });
    }
  }
);
