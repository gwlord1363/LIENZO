import 'package:shared_preferences/shared_preferences.dart';
import '../auth/user_model.dart';

enum AiResetCycleType { rollingHours, dailyBolivia }

/// Política definitiva de planes, ciclos de reinicio y presupuesto real en USD
/// reflejado en la barra de Energía IA (0% a 100%).
/// Espeja exactamente `PLAN_AI_POLICIES` en `functions/ai_billing_helpers.js`:
/// - Gratuito (0 Bs): ciclo semanal (168h) -> $0.015 USD. Solo IA Básica, texto plano,
///   memoria 2 mensajes, voz del sistema ($0) y 3 pruebas semanales de dinámicas oficiales.
/// - Básico (19 Bs): ciclo cada 3 días (72h) -> $0.08 USD. Solo IA Básica, texto + lienzos,
///   memoria 6 mensajes, voz del sistema ($0) y tarifa reducida (base 2.0%) en las 804 dinámicas.
/// - Completo (50 Bs / promo 39 Bs): ciclo diario (00:00 UTC-4) -> $0.06 USD.
///   IA Básica + IA Potente, memoria 6, historial, Voz HD (Storage + Chirp 3 bajo demanda)
///   y tarifa reducida (base 1.5%) en las 804 dinámicas.
/// - Tutor Premium (100 Bs / promo 79 Bs): ciclo diario (00:00 UTC-4) -> $0.13 USD.
///   IA Básica + IA Potente, memoria 6, historial, Voz HD (Storage + Chirp 3 bajo demanda)
///   y tarifa reducida (base 0.8%) en las 804 dinámicas.
class AiPlanQuotaPolicy {
  static const int freeWeeklyCanvasDemoLimit = 3;
  static const String _demoCountKey = 'free_canvas_demo_count_v1';
  static const String _demoCycleStartKey = 'free_canvas_demo_cycle_start_v1';

  final AccessTier tier;
  final String claimPlan;
  final String planNameWithPrice;
  final AiResetCycleType cycleType;
  final int cycleHours;
  final double cycleBudgetUsd;
  final String cycleBadgeLabel; // 'semanal' | 'cada 3 días' | 'hoy'
  final String cycleLongDescription;
  final bool canUseCanvas;
  final bool canUseAdvancedModel;
  final bool canSaveHistory;
  final bool hasHdVoice;
  final int maxMemoryTurns;
  final double? officialDynamicBasePercent;

  // Estimados de reserva en USD (espejo de `estimatedReserveUsd` en servidor)
  final double estimatedPlainBasicUsd;
  final double? estimatedPlainAdvancedUsd;
  final double? estimatedCanvasBasicUsd;
  final double? estimatedCanvasAdvancedUsd;

  const AiPlanQuotaPolicy({
    required this.tier,
    required this.claimPlan,
    required this.planNameWithPrice,
    required this.cycleType,
    required this.cycleHours,
    required this.cycleBudgetUsd,
    required this.cycleBadgeLabel,
    required this.cycleLongDescription,
    required this.canUseCanvas,
    required this.canUseAdvancedModel,
    required this.canSaveHistory,
    required this.hasHdVoice,
    this.maxMemoryTurns = 3,
    this.officialDynamicBasePercent,
    required this.estimatedPlainBasicUsd,
    this.estimatedPlainAdvancedUsd,
    this.estimatedCanvasBasicUsd,
    this.estimatedCanvasAdvancedUsd,
  });

  static AiPlanQuotaPolicy forTier(AccessTier tier) {
    switch (tier) {
      case AccessTier.free:
        return const AiPlanQuotaPolicy(
          tier: AccessTier.free,
          claimPlan: 'free',
          planNameWithPrice: 'Plan Gratuito (0 Bs)',
          cycleType: AiResetCycleType.rollingHours,
          cycleHours: 168,
          cycleBudgetUsd: 0.015,
          cycleBadgeLabel: 'semanal',
          cycleLongDescription: 'cada 7 días (168h desde tu primer envío)',
          canUseCanvas: false,
          canUseAdvancedModel: false,
          canSaveHistory: false,
          hasHdVoice: false,
          maxMemoryTurns: 1,
          officialDynamicBasePercent: null,
          estimatedPlainBasicUsd: 0.0015,
        );
      case AccessTier.mensual20Bs:
        return const AiPlanQuotaPolicy(
          tier: AccessTier.mensual20Bs,
          claimPlan: 'basico',
          planNameWithPrice: 'Plan Básico (19 Bs / mes)',
          cycleType: AiResetCycleType.rollingHours,
          cycleHours: 72,
          cycleBudgetUsd: 0.08,
          cycleBadgeLabel: 'cada 3 días',
          cycleLongDescription: 'cada 3 días (72h desde tu primer envío)',
          canUseCanvas: true,
          canUseAdvancedModel: false,
          canSaveHistory: false,
          hasHdVoice: false,
          maxMemoryTurns: 3,
          officialDynamicBasePercent: 2.0,
          estimatedPlainBasicUsd: 0.0015,
          estimatedCanvasBasicUsd: 0.0045,
        );
      case AccessTier.vitalicio50Bs:
        return const AiPlanQuotaPolicy(
          tier: AccessTier.vitalicio50Bs,
          claimPlan: 'completo',
          planNameWithPrice: 'Plan Completo (50 Bs / mes)',
          cycleType: AiResetCycleType.dailyBolivia,
          cycleHours: 24,
          cycleBudgetUsd: 0.06,
          cycleBadgeLabel: 'hoy',
          cycleLongDescription: 'diario (00:00 hora Bolivia UTC-4)',
          canUseCanvas: true,
          canUseAdvancedModel: true,
          canSaveHistory: true,
          hasHdVoice: true,
          maxMemoryTurns: 3,
          officialDynamicBasePercent: 1.5,
          estimatedPlainBasicUsd: 0.0015,
          estimatedPlainAdvancedUsd: 0.0065,
          estimatedCanvasBasicUsd: 0.0045,
          estimatedCanvasAdvancedUsd: 0.0220,
        );
      case AccessTier.tutorVip:
        return const AiPlanQuotaPolicy(
          tier: AccessTier.tutorVip,
          claimPlan: 'vip',
          planNameWithPrice: 'Plan Tutor Premium (100 Bs / mes)',
          cycleType: AiResetCycleType.dailyBolivia,
          cycleHours: 24,
          cycleBudgetUsd: 0.13,
          cycleBadgeLabel: 'hoy',
          cycleLongDescription: 'diario (00:00 hora Bolivia UTC-4)',
          canUseCanvas: true,
          canUseAdvancedModel: true,
          canSaveHistory: true,
          hasHdVoice: true,
          maxMemoryTurns: 3,
          officialDynamicBasePercent: 0.8,
          estimatedPlainBasicUsd: 0.0015,
          estimatedPlainAdvancedUsd: 0.0065,
          estimatedCanvasBasicUsd: 0.0045,
          estimatedCanvasAdvancedUsd: 0.0220,
        );
    }
  }

  String get planName => planNameWithPrice;
  bool get canUseChatHistory => canSaveHistory;
  bool get canUseChatShortcuts => tier != AccessTier.free;
  int get maxMemoryMessages => maxMemoryTurns * 2;

  String get voiceModeLabel => 'Voz del dispositivo (incluida, 0% energía)';

  String get adaptiveTrackingLabel {
    switch (tier) {
      case AccessTier.free:
        return 'Seguimiento básico de progreso';
      case AccessTier.mensual20Bs:
        return 'Seguimiento de racha y consejos con KAI';
      case AccessTier.vitalicio50Bs:
        return 'IA adaptable: fortalezas, debilidades y preguntas a medida';
      case AccessTier.tutorVip:
        return 'Mentor IA total: análisis continuo, retos y ruta diaria';
    }
  }

  double _usdToPct(double? usd) {
    if (usd == null || usd <= 0 || cycleBudgetUsd <= 0) return 0.0;
    return ((usd / cycleBudgetUsd) * 100.0).clamp(0.0, 100.0);
  }

  /// Devuelve el porcentaje estimado de reserva antes de recibir la reconciliación
  /// exacta del servidor (`usageMetadata`). Retorna `0` si la acción está bloqueada.
  double costPercentFor({required bool isCanvas, required bool isAdvanced}) {
    if (isCanvas) {
      if (!canUseCanvas) return 0.0;
      if (isAdvanced && canUseAdvancedModel) {
        return _usdToPct(estimatedCanvasAdvancedUsd ?? estimatedCanvasBasicUsd);
      }
      return _usdToPct(estimatedCanvasBasicUsd);
    }
    if (isAdvanced && canUseAdvancedModel) {
      return _usdToPct(estimatedPlainAdvancedUsd ?? estimatedPlainBasicUsd);
    }
    return _usdToPct(estimatedPlainBasicUsd);
  }

  String get cycleShortUnit {
    switch (tier) {
      case AccessTier.free:
        return '/sem';
      case AccessTier.mensual20Bs:
        return '/3 días';
      case AccessTier.vitalicio50Bs:
      case AccessTier.tutorVip:
        return '/día';
    }
  }

  /// Lee cuántas demos pregrabadas de Lienzo (máx 3/semana) ha usado un usuario gratuito.
  static Future<int> getFreeWeeklyCanvasDemosUsed() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final startMs = prefs.getInt(_demoCycleStartKey) ?? 0;
      if (startMs <= 0) return 0;
      final elapsedHours = DateTime.now()
          .difference(DateTime.fromMillisecondsSinceEpoch(startMs))
          .inHours;
      if (elapsedHours >= 168) {
        await prefs.setInt(_demoCountKey, 0);
        await prefs.remove(_demoCycleStartKey);
        return 0;
      }
      return prefs.getInt(_demoCountKey) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// Intenta consumir 1 de las 3 pruebas semanales pregrabadas de Lienzo (0% energía, $0).
  /// Devuelve `true` si se permitió; `false` a partir de la 4.ª prueba (mostrar candado Plan 19 Bs).
  static Future<bool> tryConsumeFreeWeeklyCanvasDemo() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final startMs = prefs.getInt(_demoCycleStartKey) ?? 0;
      int used = prefs.getInt(_demoCountKey) ?? 0;

      if (startMs <= 0 ||
          DateTime.now()
                  .difference(DateTime.fromMillisecondsSinceEpoch(startMs))
                  .inHours >=
              168) {
        used = 0;
        await prefs.setInt(_demoCycleStartKey, nowMs);
      }

      if (used >= freeWeeklyCanvasDemoLimit) {
        return false;
      }
      await prefs.setInt(_demoCountKey, used + 1);
      return true;
    } catch (_) {
      return true;
    }
  }
}
