import 'dart:math' as math;
import 'package:shared_preferences/shared_preferences.dart';
import '../analytics/progress_service.dart';
import '../quiz/quiz_models.dart';
import 'tutor_mascot_widget.dart';

/// Rendimiento calculado dinámicamente para un área / componente / disciplina.
class AreaPerformance {
  final String areaName;
  final int totalQuestions;
  final int correctCount;
  final int incorrectCount;
  final double accuracyPercentage;

  const AreaPerformance({
    required this.areaName,
    required this.totalQuestions,
    required this.correctCount,
    required this.incorrectCount,
    required this.accuracyPercentage,
  });

  bool get needsReinforcement => accuracyPercentage < 65.0;
}

/// Tipo de patrón de error detectado por las heurísticas offline.
enum ErrorPatternType {
  impulsividad,
  erroresRecurrentes,
  preguntasEnBlanco,
  fatigaFinal,
}

/// Hallazgo de patrón de comportamiento en simulacros.
class ErrorPatternInsight {
  final ErrorPatternType type;
  final String title;
  final String description;
  final String recommendation;
  final bool isWarning;

  const ErrorPatternInsight({
    required this.type,
    required this.title,
    required this.description,
    required this.recommendation,
    this.isWarning = true,
  });
}

/// Elemento del banco de repaso inteligente (Spaced Repetition ligero 2x).
/// Una pregunta solo abandona esta bolsa al acertarse 2 veces seguidas.
class SmartErrorEntry {
  final QuestionModel question;
  final int failCount;
  final int consecutiveCorrect;
  final DateTime? lastFailedAt;

  const SmartErrorEntry({
    required this.question,
    required this.failCount,
    required this.consecutiveCorrect,
    this.lastFailedAt,
  });

  /// Cuántos aciertos seguidos faltan para dominar y egresar esta pregunta
  int get remainingToMaster => (2 - consecutiveCorrect).clamp(0, 2);

  /// Es recurrente si el postulante la falló 2 o más veces históricamente
  bool get isRecurrent => failCount >= 2;
}

/// Ruta diaria de estudio calculada dinámicamente hacia la fecha del examen ESFM.
class DailyStudyPlan {
  final DateTime targetExamDate;
  final int daysRemaining;
  final int dailyQuestionGoal;
  final int dailyErrorReviewGoal;
  final int dailyWeakAreaGoal;
  final int estimatedDailyMinutes;
  final String intensityLabel;
  final String focusArea;

  const DailyStudyPlan({
    required this.targetExamDate,
    required this.daysRemaining,
    required this.dailyQuestionGoal,
    required this.dailyErrorReviewGoal,
    required this.dailyWeakAreaGoal,
    required this.estimatedDailyMinutes,
    required this.intensityLabel,
    required this.focusArea,
  });
}

/// Reporte integral generado 100% offline por [TutorDiagnosisEngine].
class TutorDiagnosisReport {
  final double overallAccuracy;
  final int totalExamsAnalyzed;
  final double averageSecondsPerQuestion;
  final List<AreaPerformance> areaBreakdown;
  final AreaPerformance? weakestArea;
  final AreaPerformance? strongestArea;
  final List<ErrorPatternInsight> patterns;
  final List<SmartErrorEntry> smartErrorPool;
  final DailyStudyPlan dailyPlan;
  final TutorMascotState recommendedMascotState;
  final String owlHeadline;
  final String owlCoachingMessage;

  const TutorDiagnosisReport({
    required this.overallAccuracy,
    required this.totalExamsAnalyzed,
    required this.averageSecondsPerQuestion,
    required this.areaBreakdown,
    required this.weakestArea,
    required this.strongestArea,
    required this.patterns,
    required this.smartErrorPool,
    required this.dailyPlan,
    required this.recommendedMascotState,
    required this.owlHeadline,
    required this.owlCoachingMessage,
  });

  int get pendingErrorsCount => smartErrorPool.length;
  int get oneAwayFromMasteryCount =>
      smartErrorPool.where((e) => e.consecutiveCorrect == 1).length;
  int get recurrentErrorsCount =>
      smartErrorPool.where((e) => e.isRecurrent).length;
}

/// Motor de Diagnóstico Inteligente 100% Offline (sin APIs externas).
/// Procesa resultados de simulacros e historial local mediante heurísticas
/// deterministas, respetando el catálogo dinámico sin categorías quemadas.
class TutorDiagnosisEngine {
  static const String _examDatePrefsKey = 'tutor_vip_target_exam_date_v1';
  static const String _selectedSpecialtyKey = 'tutor_vip_selected_specialty_v1';

  /// Umbral de impulsividad: responder en menos de 8 segundos por ítem con errores
  static const double impulsivityThresholdSeconds = 8.0;

  /// Meta total de ítems sugeridos a cubrir antes del examen oficial
  static const int recommendedTotalBankTarget = 800;

  /// Fecha objetivo por defecto del examen oficial ESFM (60 días si no se configuró)
  static DateTime defaultTargetExamDate([DateTime? now]) {
    final base = now ?? DateTime.now();
    return DateTime(base.year, base.month, base.day).add(const Duration(days: 60));
  }

  /// Carga la fecha configurada del examen oficial desde almacenamiento local
  static Future<DateTime> getTargetExamDate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_examDatePrefsKey);
      if (raw != null && raw.isNotEmpty) {
        final parsed = DateTime.tryParse(raw);
        if (parsed != null) return parsed;
      }
    } catch (_) {}
    return defaultTargetExamDate();
  }

  /// Guarda una nueva fecha objetivo del examen oficial ESFM
  static Future<void> saveTargetExamDate(DateTime date) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_examDatePrefsKey, date.toIso8601String());
  }

  /// Guarda/recupera la especialidad seleccionada por el estudiante (ID dinámico del catálogo)
  static Future<String?> getSelectedSpecialtyId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_selectedSpecialtyKey);
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveSelectedSpecialtyId(String specialtyId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_selectedSpecialtyKey, specialtyId);
  }

  /// 1. Análisis dinámico por Módulo / Área / Disciplina (cero áreas hardcodeadas)
  static List<AreaPerformance> analyzeByArea({
    QuizResultSummary? latestResult,
    Map<int, Map<String, dynamic>> failedQuestionsMap = const {},
    List<StoredExamRecord> examHistory = const [],
  }) {
    final Map<String, _AreaAccumulator> acc = {};

    // A. Analizar respuestas detalladas del último simulacro (fuente más precisa)
    if (latestResult != null && latestResult.answers.isNotEmpty) {
      for (final answer in latestResult.answers) {
        final rawArea = answer.question.temaODisciplina.trim().isNotEmpty
            ? answer.question.temaODisciplina.trim()
            : (answer.question.componente.trim().isNotEmpty
                ? answer.question.componente.trim()
                : latestResult.moduleTitle.trim());
        final area = rawArea.isNotEmpty ? rawArea : 'Evaluación General';

        final bucket = acc.putIfAbsent(area, () => _AreaAccumulator());
        bucket.total++;
        if (answer.isCorrect) {
          bucket.correct++;
        } else {
          bucket.incorrect++;
        }
      }
    }

    // B. Complementar con historial de exámenes por título de módulo si no hay último resultado
    if (acc.isEmpty && examHistory.isNotEmpty) {
      for (final record in examHistory) {
        final area = record.moduleTitle.trim().isNotEmpty
            ? record.moduleTitle.trim()
            : 'Simulacro General';
        final bucket = acc.putIfAbsent(area, () => _AreaAccumulator());
        bucket.total += record.totalQuestions;
        bucket.correct += record.correctCount;
        bucket.incorrect += record.incorrectCount;
      }
    }

    // C. Incorporar peso de errores activos persistidos por tema/componente
    if (acc.isEmpty && failedQuestionsMap.isNotEmpty) {
      for (final entry in failedQuestionsMap.values) {
        final qMap = entry['question'];
        if (qMap is Map<String, dynamic>) {
          final q = QuestionModel.fromJson(qMap);
          final area = q.temaODisciplina.trim().isNotEmpty
              ? q.temaODisciplina.trim()
              : (q.componente.trim().isNotEmpty ? q.componente.trim() : 'General');
          final bucket = acc.putIfAbsent(area, () => _AreaAccumulator());
          final fails = (entry['failCount'] as num?)?.toInt() ?? 1;
          final streak = (entry['consecutiveCorrect'] as num?)?.toInt() ?? 0;
          bucket.total += fails + streak;
          bucket.correct += streak;
          bucket.incorrect += fails;
        }
      }
    }

    final list = acc.entries.map((e) {
      final total = e.value.total;
      final pct = total > 0 ? (e.value.correct / total) * 100.0 : 0.0;
      return AreaPerformance(
        areaName: e.key,
        totalQuestions: total,
        correctCount: e.value.correct,
        incorrectCount: e.value.incorrect,
        accuracyPercentage: double.parse(pct.toStringAsFixed(1)),
      );
    }).toList();

    // Ordenar de menor a mayor porcentaje para exponer el punto más débil primero
    list.sort((a, b) {
      final cmp = a.accuracyPercentage.compareTo(b.accuracyPercentage);
      if (cmp != 0) return cmp;
      return b.incorrectCount.compareTo(a.incorrectCount);
    });
    return list;
  }

  /// 2. Detección heurística de patrones de error (impulsividad, recurrencia, fatiga)
  static List<ErrorPatternInsight> detectErrorPatterns({
    QuizResultSummary? latestResult,
    List<SmartErrorEntry> smartErrorPool = const [],
  }) {
    final List<ErrorPatternInsight> insights = [];

    if (latestResult != null && latestResult.totalQuestions > 0) {
      final answered = latestResult.answers.where((a) => a.isAnswered).toList();
      final avgSec = computeAverageSecondsPerQuestion(latestResult);

      // Heurística 2.1: Impulsividad al responder
      if (answered.isNotEmpty &&
          avgSec > 0 &&
          avgSec < impulsivityThresholdSeconds &&
          latestResult.incorrectCount > 0) {
        insights.add(
          ErrorPatternInsight(
            type: ErrorPatternType.impulsividad,
            title: 'Impulsividad detectada (${avgSec.toStringAsFixed(1)}s/preg)',
            description:
                'Respondiste demasiado rápido en promedio y cometiste ${latestResult.incorrectCount} errores evitables.',
            recommendation:
                'Tómate al menos 15–25 segundos por pregunta para descartar distractores antes de marcar.',
          ),
        );
      }

      // Heurística 2.2: Preguntas dejadas en blanco
      final unansweredRatio =
          latestResult.unansweredCount / latestResult.totalQuestions;
      if (latestResult.unansweredCount >= 2 && unansweredRatio >= 0.15) {
        insights.add(
          ErrorPatternInsight(
            type: ErrorPatternType.preguntasEnBlanco,
            title: '${latestResult.unansweredCount} preguntas sin responder',
            description:
                'Dejaste ${(unansweredRatio * 100).toStringAsFixed(0)}% del simulacro en blanco.',
            recommendation:
                'En el examen ESFM no hay penalización por error: responde siempre usando descarte lógico.',
          ),
        );
      }

      // Heurística 2.3: Caída de concentración / fatiga en la segunda mitad
      if (latestResult.answers.length >= 10) {
        final half = latestResult.answers.length ~/ 2;
        final firstHalf = latestResult.answers.sublist(0, half);
        final secondHalf = latestResult.answers.sublist(half);
        final firstAcc =
            firstHalf.where((a) => a.isCorrect).length / firstHalf.length;
        final secondAcc =
            secondHalf.where((a) => a.isCorrect).length / secondHalf.length;

        if ((firstAcc - secondAcc) >= 0.20) {
          insights.add(
            const ErrorPatternInsight(
              type: ErrorPatternType.fatigaFinal,
              title: 'Desgaste en la segunda mitad',
              description:
                  'Tu precisión bajó más de 20% hacia el final de la prueba.',
              recommendation:
                  'Entrena bloques de 20 preguntas y haz micro-pausas de 15 segundos para oxigenar tu atención.',
            ),
          );
        }
      }
    }

    // Heurística 2.4: Errores recurrentes históricos (failCount >= 2)
    final recurrent = smartErrorPool.where((e) => e.isRecurrent).toList();
    if (recurrent.isNotEmpty) {
      insights.add(
        ErrorPatternInsight(
          type: ErrorPatternType.erroresRecurrentes,
          title: '${recurrent.length} errores recurrentes detectados',
          description:
              'Hay preguntas que fallaste 2 o más veces y siguen restando puntos clave.',
          recommendation:
              'Activa el Mini-Simulacro de Errores: cada ítem saldrá solo al acertarlo 2 veces seguidas.',
        ),
      );
    }

    return insights;
  }

  /// Calcula el tiempo promedio (segundos) por pregunta respondida
  static double computeAverageSecondsPerQuestion(QuizResultSummary? result) {
    if (result == null) return 0.0;
    final answered = result.answers.where((a) => a.isAnswered).toList();
    if (answered.isEmpty) return 0.0;

    final perQuestionSum = answered.fold<int>(
      0,
      (sum, a) => sum + a.timeSpentSeconds,
    );
    if (perQuestionSum > 0) {
      return perQuestionSum / answered.length;
    }
    if (result.totalTimeSeconds > 0) {
      return result.totalTimeSeconds / answered.length;
    }
    return 0.0;
  }

  /// 3. Repaso Inteligente (Spaced Repetition ligero 2x):
  /// Construye y prioriza la bolsa de errores pendientes. Una pregunta solo sale
  /// cuando `consecutiveCorrect >= 2`.
  static List<SmartErrorEntry> buildSmartErrorPool(
    Map<int, Map<String, dynamic>> failedQuestionsMap,
  ) {
    final List<SmartErrorEntry> pool = [];

    for (final entry in failedQuestionsMap.values) {
      final qJson = entry['question'];
      if (qJson is! Map<String, dynamic>) continue;

      final consecutive = (entry['consecutiveCorrect'] as num?)?.toInt() ?? 0;
      // Regla estricta: si ya alcanzó 2 aciertos seguidos, queda dominada y fuera del pool
      if (consecutive >= 2) continue;

      final failCount = (entry['failCount'] as num?)?.toInt() ?? 1;
      final failedAtRaw = entry['failedAt']?.toString();

      pool.add(
        SmartErrorEntry(
          question: QuestionModel.fromJson(qJson),
          failCount: failCount,
          consecutiveCorrect: consecutive,
          lastFailedAt:
              failedAtRaw != null ? DateTime.tryParse(failedAtRaw) : null,
        ),
      );
    }

    // Prioridad: 1) más fallos recurrentes, 2) 0/2 antes que 1/2, 3) más recientes
    pool.sort((a, b) {
      final failCmp = b.failCount.compareTo(a.failCount);
      if (failCmp != 0) return failCmp;
      final streakCmp = a.consecutiveCorrect.compareTo(b.consecutiveCorrect);
      if (streakCmp != 0) return streakCmp;
      final aTime = a.lastFailedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bTime = b.lastFailedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bTime.compareTo(aTime);
    });

    return pool;
  }

  /// Aplica la regla de repetición espaciada 2x sobre un registro de error en memoria.
  /// Retorna `null` cuando la pregunta alcanza 2 aciertos seguidos y sale de la bolsa.
  static Map<String, dynamic>? applySpacedRepetitionRule({
    required Map<String, dynamic>? existingEntry,
    required QuestionModel question,
    required bool isCorrect,
    DateTime? now,
  }) {
    final timestamp = (now ?? DateTime.now()).toIso8601String();

    if (!isCorrect) {
      final prevFails = (existingEntry?['failCount'] as num?)?.toInt() ?? 0;
      return {
        'question': question.toJson(),
        'failedAt': timestamp,
        'failCount': prevFails + 1,
        'consecutiveCorrect': 0,
      };
    }

    // Si acertó y no estaba en la bolsa de errores, no hace falta agregarla
    if (existingEntry == null) return null;

    final prevStreak =
        (existingEntry['consecutiveCorrect'] as num?)?.toInt() ?? 0;
    final nextStreak = prevStreak + 1;

    // Sale de la bolsa únicamente al acertar 2 veces seguidas
    if (nextStreak >= 2) {
      return null;
    }

    return {
      ...existingEntry,
      'question': question.toJson(),
      'consecutiveCorrect': nextStreak,
      'lastCorrectAt': timestamp,
    };
  }

  /// 4. Ruta de Estudio Diaria: calcula meta diaria según días restantes al examen ESFM
  static DailyStudyPlan calculateDailyStudyPlan({
    required DateTime targetExamDate,
    DateTime? now,
    int completedQuestionsEstimate = 0,
    int pendingErrorsCount = 0,
    String? weakestAreaName,
  }) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final examDay =
        DateTime(targetExamDate.year, targetExamDate.month, targetExamDate.day);
    final rawDays = examDay.difference(today).inDays;
    final daysRemaining = rawDays < 1 ? 1 : rawDays;

    final remainingBank = math.max(
      120,
      recommendedTotalBankTarget - completedQuestionsEstimate,
    );

    // Meta diaria proporcional a los días restantes + peso de errores activos
    final baseGoal = ((remainingBank + (pendingErrorsCount * 2)) / daysRemaining)
        .ceil();
    final dailyQuestionGoal = baseGoal.clamp(15, 80);

    final dailyErrorReviewGoal = pendingErrorsCount > 0
        ? math.min(pendingErrorsCount, (dailyQuestionGoal * 0.35).ceil().clamp(5, 25))
        : 0;
    final dailyWeakAreaGoal = math.max(5, dailyQuestionGoal - dailyErrorReviewGoal);
    final estimatedMinutes = (dailyQuestionGoal * 1.1).ceil().clamp(15, 95);

    final String intensity;
    if (daysRemaining <= 14) {
      intensity = 'Sprint Final ESFM';
    } else if (daysRemaining <= 35) {
      intensity = 'Ritmo Intensivo';
    } else {
      intensity = 'Construcción Sólida';
    }

    return DailyStudyPlan(
      targetExamDate: examDay,
      daysRemaining: daysRemaining,
      dailyQuestionGoal: dailyQuestionGoal,
      dailyErrorReviewGoal: dailyErrorReviewGoal,
      dailyWeakAreaGoal: dailyWeakAreaGoal,
      estimatedDailyMinutes: estimatedMinutes,
      intensityLabel: intensity,
      focusArea: (weakestAreaName != null && weakestAreaName.trim().isNotEmpty)
          ? weakestAreaName
          : 'Repaso Integral del Catálogo',
    );
  }

  /// Genera el diagnóstico completo combinando último simulacro + historial local
  static TutorDiagnosisReport evaluate({
    QuizResultSummary? latestResult,
    List<StoredExamRecord> examHistory = const [],
    Map<int, Map<String, dynamic>> failedQuestionsMap = const {},
    required DateTime targetExamDate,
    DateTime? now,
  }) {
    final areaBreakdown = analyzeByArea(
      latestResult: latestResult,
      failedQuestionsMap: failedQuestionsMap,
      examHistory: examHistory,
    );

    final weakestArea = areaBreakdown.isNotEmpty ? areaBreakdown.first : null;
    final strongestArea = areaBreakdown.length > 1
        ? areaBreakdown.last
        : (areaBreakdown.isNotEmpty ? areaBreakdown.first : null);

    final smartPool = buildSmartErrorPool(failedQuestionsMap);
    final patterns = detectErrorPatterns(
      latestResult: latestResult,
      smartErrorPool: smartPool,
    );

    final double overallAccuracy;
    if (latestResult != null) {
      overallAccuracy = latestResult.scorePercentage;
    } else if (examHistory.isNotEmpty) {
      final sum = examHistory.fold<double>(0.0, (acc, r) => acc + r.score);
      overallAccuracy = double.parse((sum / examHistory.length).toStringAsFixed(1));
    } else {
      overallAccuracy = 0.0;
    }

    final completedEstimate = examHistory.fold<int>(
      latestResult?.totalQuestions ?? 0,
      (sum, e) => sum + e.totalQuestions,
    );

    final dailyPlan = calculateDailyStudyPlan(
      targetExamDate: targetExamDate,
      now: now,
      completedQuestionsEstimate: completedEstimate,
      pendingErrorsCount: smartPool.length,
      weakestAreaName: weakestArea?.areaName,
    );

    final avgSec = computeAverageSecondsPerQuestion(latestResult);

    // Determinar estado emocional y mensaje motivador del Búho Tutor
    final TutorMascotState mascotState;
    final String headline;
    final String coaching;

    final hasImpulsivity =
        patterns.any((p) => p.type == ErrorPatternType.impulsividad);

    if (latestResult == null && examHistory.isEmpty) {
      mascotState = TutorMascotState.neutral;
      headline = 'Soy KAI, tu asistente de estudio';
      coaching =
          'Faltan ${dailyPlan.daysRemaining} días para tu examen. Tu meta de hoy es ${dailyPlan.dailyQuestionGoal} preguntas. ¡Completa tu primer simulacro para trazar tu radiografía exacta!';
    } else if (overallAccuracy >= 82.0 && !hasImpulsivity) {
      mascotState = TutorMascotState.celebrando;
      headline = '¡Brillante rendimiento de ${overallAccuracy.toStringAsFixed(0)}%!';
      coaching = smartPool.isNotEmpty
          ? '¡Vas directo a tu plaza! Solo pule tus ${smartPool.length} errores pendientes en el Repaso 2x y mantén tu meta de ${dailyPlan.dailyQuestionGoal} preguntas diarias.'
          : '¡Dominio sobresaliente! Sigue con ${dailyPlan.dailyQuestionGoal} preguntas al día durante los próximos ${dailyPlan.daysRemaining} días para blindar tu ingreso.';
    } else if (overallAccuracy >= 60.0) {
      mascotState = hasImpulsivity
          ? TutorMascotState.pensando
          : TutorMascotState.feliz;
      headline = hasImpulsivity
          ? 'Buen avance, pero baja un poco la velocidad'
          : '¡Vas por muy buen camino (${overallAccuracy.toStringAsFixed(0)}%)!';
      coaching = weakestArea != null
          ? 'Detecté que "${weakestArea.areaName}" (${weakestArea.accuracyPercentage.toStringAsFixed(0)}%) es tu mayor oportunidad de subir puntaje. Hoy ataquemos ${dailyPlan.dailyWeakAreaGoal} preguntas ahí.'
          : 'Tu progreso es constante. Completa hoy ${dailyPlan.dailyQuestionGoal} preguntas (${dailyPlan.estimatedDailyMinutes} min) para asegurar tu nota.';
    } else {
      mascotState = TutorMascotState.pensando;
      headline = 'Detecté exactamente dónde puedes subir rápido';
      coaching = weakestArea != null
          ? 'No te desanimes, ¡aquí es donde más crecemos! Reforcemos "${weakestArea.areaName}" (${weakestArea.accuracyPercentage.toStringAsFixed(0)}%) y dominemos tus ${smartPool.length} errores con la regla de 2 aciertos seguidos.'
          : 'Hagamos un entrenamiento enfocado de ${dailyPlan.dailyQuestionGoal} preguntas hoy con calma y leyendo cada sustento pedagógico.';
    }

    return TutorDiagnosisReport(
      overallAccuracy: overallAccuracy,
      totalExamsAnalyzed: examHistory.length + (latestResult != null && examHistory.isEmpty ? 1 : 0),
      averageSecondsPerQuestion: avgSec,
      areaBreakdown: areaBreakdown,
      weakestArea: weakestArea,
      strongestArea: strongestArea,
      patterns: patterns,
      smartErrorPool: smartPool,
      dailyPlan: dailyPlan,
      recommendedMascotState: mascotState,
      owlHeadline: headline,
      owlCoachingMessage: coaching,
    );
  }

  /// Carga datos reales desde [ProgressService] y devuelve el reporte completo
  static Future<TutorDiagnosisReport> generateFullReport({
    QuizResultSummary? latestResult,
  }) async {
    final history = await ProgressService.getExamHistory();
    final failedMap = await ProgressService.getFailedQuestionsMap();
    final examDate = await getTargetExamDate();

    return evaluate(
      latestResult: latestResult,
      examHistory: history,
      failedQuestionsMap: failedMap,
      targetExamDate: examDate,
    );
  }
}

class _AreaAccumulator {
  int total = 0;
  int correct = 0;
  int incorrect = 0;
}
