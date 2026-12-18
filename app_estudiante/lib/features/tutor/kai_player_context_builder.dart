import '../analytics/progress_service.dart';
import '../auth/user_model.dart';
import '../onboarding/onboarding_profile_service.dart';
import 'tutor_diagnosis_engine.dart';

enum PerformanceTrendStatus {
  sinDatos,
  etapaInicial,
  mejorando,
  estancado,
  bajando,
  altoEstable,
}

class PerformanceTrendAnalysis {
  final PerformanceTrendStatus status;
  final String verdictLabel;
  final String summaryLine;
  final double? recentAverage;
  final double? previousAverage;
  final double? deltaPoints;
  final double? bestScore;
  final double? worstScore;
  final int? daysSinceLastSession;
  final List<double> recentChronologicalScores;

  const PerformanceTrendAnalysis({
    required this.status,
    required this.verdictLabel,
    required this.summaryLine,
    this.recentAverage,
    this.previousAverage,
    this.deltaPoints,
    this.bestScore,
    this.worstScore,
    this.daysSinceLastSession,
    this.recentChronologicalScores = const [],
  });
}

/// Construye un bloque compacto y estructurado con el perfil y rendimiento real
/// del estudiante para que KAI pueda:
/// - Detectar fortalezas, debilidades y tendencia real (mejorando, estancado o bajando).
/// - Dar consejos personalizados según su sede, estilo preferido y errores pendientes.
/// - Hacerle preguntas de práctica adaptadas a sus temas débiles sin confundir materias.
class KaiPlayerContextBuilder {
  /// Límite de caracteres para el bloque en modo texto plano (conversación con KAI).
  static const int maxPlainContextChars = 1550;

  /// Límite ampliado cuando el estudiante consulta explícitamente su rendimiento.
  static const int maxDetailedPerformanceChars = 2250;

  /// Límite de caracteres compacto para modo pizarra/lienzo (protege el presupuesto JSON).
  static const int maxCanvasContextChars = 480;

  /// Calcula de forma determinista la tendencia real del estudiante a partir
  /// del historial de exámenes/prácticas (`history` ordenado del más reciente al más antiguo).
  static PerformanceTrendAnalysis analyzeTrend(
    List<StoredExamRecord> history, {
    DateTime? now,
  }) {
    final valid = history.where((r) => r.totalQuestions > 0 || r.score > 0).toList();
    if (valid.isEmpty) {
      return const PerformanceTrendAnalysis(
        status: PerformanceTrendStatus.sinDatos,
        verdictLabel: 'Sin evaluaciones registradas',
        summaryLine:
            'Aún no completó simulacros ni prácticas evaluadas; necesita iniciar su primer simulacro o práctica diagnóstica.',
      );
    }

    final refNow = now ?? DateTime.now();
    int? daysSinceLast;
    final latestDate = DateTime.tryParse(valid.first.date);
    if (latestDate != null) {
      daysSinceLast = refNow.difference(latestDate).inDays.clamp(0, 9999);
    }

    // Orden cronológico (antiguo -> reciente)
    final chronological = valid.reversed.toList();
    final scores = chronological.map((r) => r.score).toList();
    final recentTail = scores.length > 6 ? scores.sublist(scores.length - 6) : scores;
    final best = scores.reduce((a, b) => a > b ? a : b);
    final worst = scores.reduce((a, b) => a < b ? a : b);

    if (scores.length < 3) {
      final avg = scores.reduce((a, b) => a + b) / scores.length;
      return PerformanceTrendAnalysis(
        status: PerformanceTrendStatus.etapaInicial,
        verdictLabel: 'Etapa inicial (${scores.length} sesión/es)',
        summaryLine:
            'Lleva ${scores.length} evaluación(es) con promedio ${avg.toStringAsFixed(1)}%. Necesita completar al menos 3 prácticas/simulacros para medir si sube o se estanca.',
        recentAverage: avg,
        bestScore: best,
        worstScore: worst,
        daysSinceLastSession: daysSinceLast,
        recentChronologicalScores: recentTail,
      );
    }

    // Compara la ventana reciente contra la ventana inmediatamente anterior
    final windowSize = scores.length >= 6 ? 3 : (scores.length ~/ 2).clamp(1, 3);
    final recentWindow = scores.sublist(scores.length - windowSize);
    final prevStart = (scores.length - windowSize * 2).clamp(0, scores.length - windowSize);
    final prevWindow = scores.sublist(prevStart, scores.length - windowSize);

    final recentAvg =
        recentWindow.reduce((a, b) => a + b) / recentWindow.length;
    final prevAvg = prevWindow.reduce((a, b) => a + b) / prevWindow.length;
    final delta = recentAvg - prevAvg;

    if (delta >= 4.0) {
      return PerformanceTrendAnalysis(
        status: PerformanceTrendStatus.mejorando,
        verdictLabel: 'Mejorando (+${delta.toStringAsFixed(1)} pts)',
        summaryLine:
            'Tendencia positiva: subió de ${prevAvg.toStringAsFixed(1)}% a ${recentAvg.toStringAsFixed(1)}% (+${delta.toStringAsFixed(1)} puntos en sus últimas $windowSize sesiones).',
        recentAverage: recentAvg,
        previousAverage: prevAvg,
        deltaPoints: delta,
        bestScore: best,
        worstScore: worst,
        daysSinceLastSession: daysSinceLast,
        recentChronologicalScores: recentTail,
      );
    }

    if (delta <= -4.0) {
      return PerformanceTrendAnalysis(
        status: PerformanceTrendStatus.bajando,
        verdictLabel: 'En descenso (${delta.toStringAsFixed(1)} pts)',
        summaryLine:
            'Tendencia a la baja: bajó de ${prevAvg.toStringAsFixed(1)}% a ${recentAvg.toStringAsFixed(1)}% (${delta.toStringAsFixed(1)} puntos). Urge repasar errores y bajar impulsividad.',
        recentAverage: recentAvg,
        previousAverage: prevAvg,
        deltaPoints: delta,
        bestScore: best,
        worstScore: worst,
        daysSinceLastSession: daysSinceLast,
        recentChronologicalScores: recentTail,
      );
    }

    if (recentAvg >= 82.0) {
      return PerformanceTrendAnalysis(
        status: PerformanceTrendStatus.altoEstable,
        verdictLabel: 'Alto nivel estable (${recentAvg.toStringAsFixed(1)}%)',
        summaryLine:
            'Rendimiento alto y consistente alrededor de ${recentAvg.toStringAsFixed(1)}% (variación ${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(1)} pts). Listo para retos cronometrados de 100 preguntas.',
        recentAverage: recentAvg,
        previousAverage: prevAvg,
        deltaPoints: delta,
        bestScore: best,
        worstScore: worst,
        daysSinceLastSession: daysSinceLast,
        recentChronologicalScores: recentTail,
      );
    }

    return PerformanceTrendAnalysis(
      status: PerformanceTrendStatus.estancado,
      verdictLabel: 'Estancado / Meseta (~${recentAvg.toStringAsFixed(1)}%)',
      summaryLine:
          'Estancamiento detectado: se mantiene en una meseta cerca de ${recentAvg.toStringAsFixed(1)}% frente a ${prevAvg.toStringAsFixed(1)}% previo (cambio ${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(1)} pts). Necesita atacar sus temas débiles y errores recurrentes para romper el techo.',
      recentAverage: recentAvg,
      previousAverage: prevAvg,
      deltaPoints: delta,
      bestScore: best,
      worstScore: worst,
      daysSinceLastSession: daysSinceLast,
      recentChronologicalScores: recentTail,
    );
  }

  /// Recopila todos los datos locales del estudiante y genera el bloque de contexto
  /// listo para inyectarse en `systemInstruction`.
  static Future<String> loadAndBuild({
    required UserModel? user,
    bool compactForCanvas = false,
    bool detailedPerformanceMode = false,
  }) async {
    OnboardingProfile? profile;
    try {
      profile = await OnboardingProfileService.loadProfile(user?.id);
    } catch (_) {}

    TutorDiagnosisReport? diagnosis;
    try {
      diagnosis = await TutorDiagnosisEngine.generateFullReport();
    } catch (_) {}

    Map<String, dynamic> analytics = const {};
    try {
      analytics = await ProgressService.getAnalyticsSummary(user: user);
    } catch (_) {}

    return buildContextBlock(
      user: user,
      profile: profile,
      diagnosis: diagnosis,
      analyticsSummary: analytics,
      compactForCanvas: compactForCanvas,
      detailedPerformanceMode: detailedPerformanceMode,
    );
  }

  /// Construye de forma pura y determinista el bloque de contexto del jugador.
  static String buildContextBlock({
    UserModel? user,
    OnboardingProfile? profile,
    TutorDiagnosisReport? diagnosis,
    Map<String, dynamic> analyticsSummary = const {},
    bool compactForCanvas = false,
    bool detailedPerformanceMode = false,
  }) {
    final studentName = (profile?.nombre.trim().isNotEmpty == true)
        ? profile!.nombre.trim()
        : ((user?.name.trim().isNotEmpty == true)
            ? user!.name.trim()
            : 'Postulante ESFM');

    final esfm = profile?.esfmUa.trim() ?? '';
    final especialidad = profile?.especialidad.trim() ?? '';
    final departamento = profile?.departamento.trim() ?? '';
    final estiloKai = _formatKaiStyle(profile?.estiloExplicacionKai ?? '');
    final materiaPrioritaria = profile?.materiaPrioritaria.trim() ?? '';

    final totalSimulacros =
        (analyticsSummary['totalSimulacros'] as num?)?.toInt() ??
            user?.completedExams ??
            diagnosis?.totalExamsAnalyzed ??
            0;
    final avgScore = (analyticsSummary['avgScore'] as num?)?.toDouble() ??
        diagnosis?.overallAccuracy ??
        user?.averageScore ??
        0.0;
    final streakDays = (analyticsSummary['streakDays'] as num?)?.toInt() ??
        user?.streakDays ??
        0;
    final longestStreak =
        (analyticsSummary['longestStreak'] as num?)?.toInt() ??
            user?.longestStreak ??
            streakDays;
    final pendingMistakes =
        (analyticsSummary['totalPendingMistakes'] as num?)?.toInt() ??
            diagnosis?.pendingErrorsCount ??
            0;

    final officialExamsCompleted = user?.officialExamsCompleted ?? 0;
    final officialBestScore = user?.officialExamBestScore ?? 0.0;

    final areaBreakdown = diagnosis?.areaBreakdown ?? const <AreaPerformance>[];
    final weakAreas = areaBreakdown.take(3).toList();
    final strongAreas = areaBreakdown.length > 1
        ? areaBreakdown.reversed.take(2).toList()
        : const <AreaPerformance>[];

    final rawMistakesByTopic = analyticsSummary['mistakesByTopic'];
    final List<MapEntry<String, int>> topFailedTopics = [];
    if (rawMistakesByTopic is Map) {
      for (final entry in rawMistakesByTopic.entries) {
        final count = (entry.value as num?)?.toInt() ?? 0;
        if (count > 0) {
          topFailedTopics.add(MapEntry(entry.key.toString(), count));
        }
      }
      topFailedTopics.sort((a, b) => b.value.compareTo(a.value));
    }

    final rawHistory = analyticsSummary['history'];
    final historyList = rawHistory is List<StoredExamRecord>
        ? rawHistory
        : const <StoredExamRecord>[];
    final trend = analyzeTrend(historyList);

    if (compactForCanvas) {
      final buf = StringBuffer();
      buf.writeln('[PERFIL DEL ESTUDIANTE]');
      buf.write('Nombre: $studentName');
      if (estiloKai.isNotEmpty) buf.write(' | Estilo: $estiloKai');
      buf.writeln('.');
      if (totalSimulacros > 0) {
        buf.writeln(
          'Avance: $totalSimulacros prácticas/simulacros, precisión ${avgScore.toStringAsFixed(1)}%, tendencia: ${trend.verdictLabel}, racha ${streakDays}d.',
        );
      } else {
        buf.writeln('Avance: Postulante nuevo (0 simulacros completados).');
      }
      if (weakAreas.isNotEmpty) {
        final weakText = weakAreas
            .map((a) => '${a.areaName} (${a.accuracyPercentage.toStringAsFixed(0)}%)')
            .join(', ');
        buf.writeln('Áreas por reforzar: $weakText.');
      }
      buf.write(
        'Adapta la claridad a este perfil sin alterar el formato JSON. Respeta 100% la materia exacta del ejercicio pedido sin mezclarla con otra carrera o materia.',
      );
      return _truncate(buf.toString().trim(), maxCanvasContextChars);
    }

    final buf = StringBuffer();
    buf.writeln('[DATOS REALES DEL ESTUDIANTE — SEGUIMIENTO PERSONALIZADO KAI]');
    buf.write('Estudiante: $studentName');
    if (especialidad.isNotEmpty) {
      buf.write(' | Carrera postulada (solo referencia vocacional): $especialidad');
    }
    if (esfm.isNotEmpty) buf.write(' | Sede ESFM/UA: $esfm');
    if (departamento.isNotEmpty) buf.write(' ($departamento)');
    buf.writeln('.');

    if (estiloKai.isNotEmpty || materiaPrioritaria.isNotEmpty) {
      final prefs = <String>[];
      if (estiloKai.isNotEmpty) prefs.add('Estilo preferido: $estiloKai');
      if (materiaPrioritaria.isNotEmpty) {
        prefs.add('Materia prioritaria: $materiaPrioritaria');
      }
      buf.writeln('${prefs.join(' | ')}.');
    }

    if (totalSimulacros > 0 || pendingMistakes > 0) {
      buf.writeln(
        'Rendimiento general: $totalSimulacros sesiones completadas | Precisión promedio: ${avgScore.toStringAsFixed(1)}% | Racha actual: $streakDays días (récord: $longestStreak d) | Errores pendientes de repaso 2x: $pendingMistakes.',
      );
      buf.writeln(
        'Tendencia real de evolución: ${trend.verdictLabel}. ${trend.summaryLine}',
      );
      if (trend.recentChronologicalScores.isNotEmpty) {
        final seq = trend.recentChronologicalScores
            .map((s) => '${s.toStringAsFixed(0)}%')
            .join(' → ');
        buf.writeln(
          'Progresión cronológica reciente: $seq'
          '${trend.bestScore != null ? ' (mejor: ${trend.bestScore!.toStringAsFixed(0)}%, mínima: ${trend.worstScore!.toStringAsFixed(0)}%)' : ''}'
          '${trend.daysSinceLastSession != null ? ' | Última sesión hace ${trend.daysSinceLastSession} día(s)' : ''}.',
        );
      }
      if (officialExamsCompleted > 0) {
        buf.writeln(
          'Top Ranking Oficial (100 preg. / 120 min): Mejor nota ${officialBestScore.toStringAsFixed(1)}% en $officialExamsCompleted simulacro(s) oficial(es).',
        );
      } else {
        buf.writeln(
          'Top Ranking Oficial (100 preg. / 120 min): Aún no rindió un Simulacro Tipo Examen Oficial completo.',
        );
      }
    } else {
      buf.writeln(
        'Estado inicial: Aún no completó simulacros ni prácticas registradas (racha: $streakDays días).',
      );
    }

    if (strongAreas.isNotEmpty) {
      final strongStr = strongAreas
          .map(
            (a) =>
                '${a.areaName} (${a.accuracyPercentage.toStringAsFixed(0)}%, ${a.correctCount}/${a.totalQuestions})',
          )
          .join('; ');
      buf.writeln('Fortalezas detectadas: $strongStr.');
    }

    if (weakAreas.isNotEmpty) {
      final weakStr = weakAreas
          .map(
            (a) =>
                '${a.areaName} (${a.accuracyPercentage.toStringAsFixed(0)}%, ${a.incorrectCount} fallos)',
          )
          .join('; ');
      buf.writeln('Debilidades / áreas por reforzar: $weakStr.');
    }

    if (topFailedTopics.isNotEmpty) {
      final topicsStr = topFailedTopics
          .take(detailedPerformanceMode ? 6 : 4)
          .map((e) => '${e.key} (${e.value} err.)')
          .join(', ');
      buf.writeln('Temas con más errores acumulados: $topicsStr.');
    }

    if (diagnosis != null) {
      if (diagnosis.recurrentErrorsCount > 0 ||
          diagnosis.oneAwayFromMasteryCount > 0) {
        buf.writeln(
          'Bolsa de errores 2x: ${diagnosis.pendingErrorsCount} pendientes (${diagnosis.recurrentErrorsCount} recurrentes, ${diagnosis.oneAwayFromMasteryCount} a 1 acierto de dominarse).',
        );
      }
      if (diagnosis.patterns.isNotEmpty) {
        final patStr = diagnosis.patterns.map((p) => p.title).join('; ');
        buf.writeln('Patrones de estudio detectados: $patStr.');
      }
      buf.writeln(
        'Meta diaria sugerida: ${diagnosis.dailyPlan.dailyQuestionGoal} preguntas (${diagnosis.dailyPlan.estimatedDailyMinutes} min/día) | Faltan ${diagnosis.dailyPlan.daysRemaining} días | Foco: ${diagnosis.dailyPlan.focusArea}.',
      );
      if (diagnosis.smartErrorPool.isNotEmpty && !detailedPerformanceMode) {
        final sampleTopics = diagnosis.smartErrorPool
            .take(3)
            .map((e) {
              final topic = e.question.temaODisciplina.isNotEmpty
                  ? e.question.temaODisciplina
                  : e.question.componente;
              final snippet = _truncate(e.question.pregunta, 65);
              return '$topic: "$snippet"';
            })
            .join(' | ');
        buf.writeln('Ejemplos de errores recientes: $sampleTopics.');
      }
    }

    if (historyList.isNotEmpty) {
      final recentStr = historyList
          .take(detailedPerformanceMode ? 6 : 3)
          .map((r) => '${r.moduleTitle} (${r.score.toStringAsFixed(0)}%)')
          .join(', ');
      buf.writeln('Últimas evaluaciones: $recentStr.');
    }

    if (detailedPerformanceMode) {
      buf.writeln(
        'INSTRUCCIONES DE DIAGNÓSTICO DE RENDIMIENTO: '
        '1) Da un veredicto directo y honesto al inicio: indica explícitamente si está **mejorando**, **estancado en una meseta**, **bajando**, en **alto nivel estable** o **recién comenzando**, citando sus cifras reales (promedio, progresión, racha y errores pendientes). '
        '2) Menciona sus fortalezas concretas y las 1–2 áreas/temas más urgentes por reforzar. '
        '3) Da un plan accionable inmediato de 2 pasos claros (ej. repasar errores o rendir un simulacro). Nunca inventes datos que no estén arriba.',
      );
      return _truncate(buf.toString().trim(), maxDetailedPerformanceChars);
    }

    buf.writeln(
      'INSTRUCCIONES DE ADAPTACIÓN DE KAI: '
      '1) Usa estos datos reales para detectar debilidades, celebrar fortalezas y dar consejos concretos. '
      '2) NUNCA confundas la "Carrera postulada" del estudiante con la materia de la pregunta actual (ej. no digas "en tu especialidad de Inglés" si el tema es Razonamiento Verbal, Matemática u otra materia). '
      '3) Si el estudiante pide preguntas de práctica, plantea 1 pregunta a la vez coherente con la materia elegida y nunca inventes notas que no aparezcan aquí.',
    );

    return _truncate(buf.toString().trim(), maxPlainContextChars);
  }

  static String _formatKaiStyle(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'directo':
        return 'Directo y al grano';
      case 'paso_a_paso':
        return 'Paso a paso con ejemplos';
      case 'visual':
        return 'Visual con esquemas y analogías';
      default:
        return '';
    }
  }

  static String _truncate(String input, int maxChars) {
    if (input.length <= maxChars) return input;
    return '${input.substring(0, maxChars - 1)}…';
  }
}
