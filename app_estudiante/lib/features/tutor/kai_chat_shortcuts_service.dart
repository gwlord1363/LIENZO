import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lienzo_ia/lienzo_ia.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/catalog/catalog_model.dart';
import '../../core/catalog/catalog_service.dart';
import '../../core/services/feedback_service.dart';
import '../../core/theme/app_colors.dart';
import '../analytics/analytics_dashboard_screen.dart';
import '../analytics/progress_service.dart';
import '../auth/auth_provider.dart';
import '../auth/user_model.dart';
import '../home/real_exam_tips_screen.dart';
import '../leaderboard/leaderboard_screen.dart';
import '../onboarding/official_admission_targets_service.dart';
import '../onboarding/onboarding_profile_service.dart';
import '../practice/practice_center_screen.dart';
import '../quiz/exam_screen.dart';
import '../quiz/official_exam_briefing_screen.dart';
import '../quiz/practice_screen.dart';
import '../quiz/quiz_models.dart';
import '../quiz/quiz_provider.dart';
import '../study/repository_pdf_viewer_screen.dart';
import '../study/study_flashcards_screen.dart';
import '../study/study_hub_screen.dart';
import '../study/study_readings_screen.dart';

/// Servicio dinámico de accesos directos desde el chat de KAI hacia simulacros,
/// bancos/módulos del catálogo (`catalog_manifest.json`) y herramientas de estudio.
///
/// Reglas obligatorias:
/// 1. Cero categorías/materias hardcodeadas: todos los módulos académicos se
///    descubren dinámicamente desde [CatalogService.loadCatalog].
/// 2. Los accesos directos interactivos con un clic están habilitados
///    EXCLUSIVAMENTE para planes de pago (`AccessTier != AccessTier.free`).
class KaiChatShortcutsService {
  static const String actionSimulacroOficial = 'simulacro_oficial';
  static const String actionSimulacrosHub = 'simulacros_hub';
  static const String actionPracticeHub = 'practice_hub';
  static const String actionMistakesReview = 'mistakes_review';
  static const String actionStudyHub = 'study_hub';
  static const String actionPdfOfficial = 'pdf_official';
  static const String actionFlashcards = 'flashcards';
  static const String actionReadings = 'readings';
  static const String actionAnalytics = 'analytics';
  static const String actionExamTips = 'exam_tips';
  static const String actionRanking = 'ranking';
  static const String moduleActionPrefix = 'module:';

  static final RegExp _actionTagRegex = RegExp(
    r'\[\[\s*ACCION\s*:\s*([a-zA-Z0-9_:\-]+)\s*\]\]',
    caseSensitive: false,
  );

  static final RegExp _navigationVerbRegex = RegExp(
    r'\b(ir\s+a|ir\s+al|ll[eé]vame|llevame|redir[ií]geme|redirigeme|quiero\s+(ingresar|entrar|ir|hacer|rendir|dar|practicar|abrir|ver|empezar)|ingresar\s+a|ingresar\s+al|entrar\s+a|entrar\s+al|abrir\s+(el|la|un|una)?|acceso\s+directo|m[oó]dulo\s+de|modulo\s+de|ll[eé]vame\s+al|dir[ií]geme|p[aá]same\s+al|mandame\s+a|m[aá]ndame\s+a)\b',
    caseSensitive: false,
  );

  static final RegExp _academicExplainVerbRegex = RegExp(
    r'\b(expl[ií]came|explicame|resuelve|resu[eé]lveme|qu[eé]\s+es|que\s+es|cu[aá]l\s+es|cual\s+es|c[oó]mo\s+se\s+(hace|calcula|resuelve)|formula|f[oó]rmula|ejemplos?\s+de|dame\s+una\s+pregunta|hazme\s+una\s+pregunta|diferencia\s+entre|por\s+qu[eé])\b',
    caseSensitive: false,
  );

  static bool isPaidTier(AccessTier tier) => tier != AccessTier.free;

  static String _norm(String raw) {
    return raw
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ñ', 'n')
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Indica de forma síncrona (sin I/O) si el mensaje parece una solicitud
  /// directa de navegación a un simulacro o módulo.
  static bool looksLikeDirectNavigation(String userPrompt) {
    final trimmed = userPrompt.trim();
    if (trimmed.isEmpty || trimmed.length > 140) return false;
    if (_academicExplainVerbRegex.hasMatch(trimmed)) return false;
    return _navigationVerbRegex.hasMatch(trimmed);
  }

  /// Indica de forma síncrona si una respuesta de KAI necesita enriquecimiento
  /// con botones de acceso directo (etiqueta `[[ACCION:...]]`, consulta de
  /// rendimiento o intención explícita de simulacro/navegación).
  static bool needsReplyEnrichment(String userPrompt, AiRichMessage reply) {
    if (AiChatService.isPerformanceQuery(userPrompt)) return true;
    if (_navigationVerbRegex.hasMatch(userPrompt)) return true;
    if (_norm(userPrompt).contains('simulacro')) return true;
    if (reply.plainText != null && _actionTagRegex.hasMatch(reply.plainText!)) {
      return true;
    }
    for (final b in reply.blocks) {
      if (b.text != null && _actionTagRegex.hasMatch(b.text!)) return true;
    }
    return false;
  }

  /// Carga y deduplica dinámicamente todos los módulos disponibles del catálogo.
  static Future<List<AcademicModule>> loadAvailableModules() async {
    try {
      final manifest = await CatalogService.loadCatalog();
      final selectedInstId = await CatalogService.getSelectedInstitutionId();
      Institution? inst;
      for (final i in manifest.instituciones) {
        if (i.id == selectedInstId) {
          inst = i;
          break;
        }
      }
      inst ??=
          manifest.instituciones.isNotEmpty ? manifest.instituciones.first : null;
      if (inst == null) return const [];

      final modules = <AcademicModule>[];
      final seenEnc = <String>{};
      void addIfNew(AcademicModule mod) {
        if (!mod.isAvailable || mod.archivoCifrado.isEmpty) return;
        if (seenEnc.add(mod.archivoCifrado)) {
          modules.add(mod);
        }
      }

      for (final esp in inst.especialidades) {
        for (final sub in esp.subcategorias) {
          for (final mod in sub.modulos) {
            addIfNew(mod);
          }
        }
      }
      for (final mod in inst.modulos) {
        addIfNew(mod);
      }
      return modules;
    } catch (_) {
      return const [];
    }
  }

  /// Bloque compacto para que KAI conozca las rutas y módulos dinámicos disponibles
  /// y pueda sugerir botones con `[[ACCION:id]]` cuando corresponda.
  static String buildSystemShortcutsHint({
    required List<AcademicModule> modules,
    required bool isPaidPlan,
  }) {
    if (!isPaidPlan) {
      return '[ACCESOS DIRECTOS]: Los botones de acceso directo desde el chat a simulacros y módulos son exclusivos de planes de pago. Si el estudiante pide abrir un módulo o simulacro, indícale en qué pestaña está y comenta amablemente que los accesos directos con un clic se activan con un plan de pago.';
    }

    final modEntries = modules
        .take(12)
        .map((m) => '$moduleActionPrefix${m.id} (${m.titulo})')
        .join(', ');

    return '[ACCESOS DIRECTOS DE CHAT — PLAN DE PAGO ACTIVO]: '
        'Puedes ofrecer botones interactivos al final de tu respuesta escribiendo [[ACCION:id]] (máx. 2 etiquetas, la app las convierte en botones reales con un clic). '
        'IDs disponibles: $actionSimulacroOficial (Simulacro real cronometrado), $actionSimulacrosHub (Lista de simulacros y gestiones), $actionPracticeHub (Centro de práctica), $actionMistakesReview (Repaso de errores), $actionStudyHub (Centro de estudio), $actionPdfOfficial (PDF oficial), $actionFlashcards (Flashcards), $actionReadings (Lecturas), $actionAnalytics (Estadísticas), $actionRanking (Ranking)'
        '${modEntries.isNotEmpty ? ', y módulos dinámicos: $modEntries' : ''}.';
  }

  /// Encuentra el mejor módulo dinámico que coincide con una consulta o nombre de área.
  static AcademicModule? matchDynamicModule(
    String query,
    List<AcademicModule> modules,
  ) {
    final q = _norm(query);
    if (q.isEmpty || modules.isEmpty) return null;

    // Stopwords genéricas de navegación que no aportan al nombre del módulo
    const stopwords = {
      'quiero',
      'ingresar',
      'entrar',
      'ir',
      'al',
      'a',
      'la',
      'el',
      'los',
      'las',
      'un',
      'una',
      'de',
      'del',
      'en',
      'por',
      'favor',
      'modulo',
      'modulos',
      'materia',
      'seccion',
      'pantalla',
      'llevame',
      'redirigeme',
      'abrir',
      'abre',
      'dame',
      'acceso',
      'directo',
      'boton',
      'para',
      'practicar',
      'estudiar',
      'hacer',
      'ver',
      'mi',
      'me',
      'puedes',
      'podrias',
      'como',
      'donde',
      'esta',
    };

    final tokens = q
        .split(' ')
        .where((t) => t.length >= 2 && !stopwords.contains(t))
        .toList();
    if (tokens.isEmpty) return null;

    // Si la consulta solo dice "simulacro" o "examen" sin año ni materia,
    // dejar que la acción dedicada `actionSimulacroOficial` responda sin duplicados.
    if (tokens.length == 1 &&
        (tokens.first == 'simulacro' ||
            tokens.first == 'simulacros' ||
            tokens.first == 'examen' ||
            tokens.first == 'examenes')) {
      return null;
    }

    // Si menciona un año explícito (ej. 2022, 2023, 2024, 2025, 2026), priorizar ese examen/simulacro
    final yearMatch = RegExp(r'\b(202\d)\b').firstMatch(q);
    final requestedYear = yearMatch?.group(1);

    AcademicModule? best;
    int bestScore = 0;

    for (final mod in modules) {
      final hayTitle = _norm(mod.titulo);
      final hayDesc = _norm('${mod.descripcion} ${mod.tipoSubcategoria ?? ''}');
      int score = 0;

      if (requestedYear != null) {
        final modYearText = '${mod.gestion ?? ''} ${mod.titulo} ${mod.archivoCifrado}';
        if (modYearText.contains(requestedYear)) {
          score += 90;
        }
      }

      if (tokens.length >= 2) {
        final phrase = tokens.join(' ');
        if (hayTitle == phrase) score += 120;
        if (hayTitle.contains(phrase)) score += 80;
      }

      int matchedTokens = 0;
      for (final token in tokens) {
        if (token.length < 3 && token != 'ph') continue;
        if (hayTitle.contains(token)) {
          score += 34;
          matchedTokens++;
        } else if (hayDesc.contains(token)) {
          score += 14;
          matchedTokens++;
        }
      }

      // Exigir coincidencia real significativa para evitar falsos positivos
      if (matchedTokens == 0 && requestedYear == null) continue;
      if (score > bestScore) {
        bestScore = score;
        best = mod;
      }
    }

    return bestScore >= 34 ? best : null;
  }

  /// Resuelve una lista de accesos directos sugeridos a partir de texto del usuario.
  static List<ChatActionShortcut> resolveShortcutsFromQuery({
    required String query,
    required List<AcademicModule> modules,
    bool includeGenericSimulacroIfMatched = true,
  }) {
    final q = _norm(query);
    if (q.isEmpty) return const [];

    final shortcuts = <ChatActionShortcut>[];
    final seenIds = <String>{};

    void addShortcut(ChatActionShortcut s) {
      if (seenIds.add(s.id)) shortcuts.add(s);
    }

    // 1. Coincidencia exacta con módulo dinámico (incluyendo exámenes 2022–2026 y bancos)
    final matchedMod = matchDynamicModule(query, modules);
    if (matchedMod != null) {
      addShortcut(shortcutForModule(matchedMod));
    }

    // 2. Intenciones directas de simulacro / práctica / herramientas del sistema
    final mentionsSimulacro = q.contains('simulacro') ||
        q.contains('examen real') ||
        q.contains('examen oficial') ||
        q.contains('prueba cronometrada') ||
        q.contains('dar un examen') ||
        q.contains('rendir examen') ||
        q.contains('hacer un examen');
    if (includeGenericSimulacroIfMatched && mentionsSimulacro) {
      final hasYear = RegExp(r'\b202\d\b').hasMatch(q);
      if (!hasYear || matchedMod == null) {
        addShortcut(
          const ChatActionShortcut(
            id: actionSimulacroOficial,
            label: 'Iniciar Simulacro Real',
            subtitle: 'Cronometrado · calificación al finalizar',
            iconKey: 'timer',
            requiresPaidPlan: true,
          ),
        );
      }
      if (q.contains('simulacros') || q.contains('gestiones')) {
        addShortcut(
          const ChatActionShortcut(
            id: actionSimulacrosHub,
            label: 'Ver todos los Simulacros',
            subtitle: 'Simulacro 2026 y exámenes históricos',
            iconKey: 'target',
            requiresPaidPlan: true,
          ),
        );
      }
    }

    if (q.contains('repasar errores') ||
        q.contains('mis errores') ||
        q.contains('repaso de errores') ||
        q.contains('preguntas falladas')) {
      addShortcut(
        const ChatActionShortcut(
          id: actionMistakesReview,
          label: 'Ir a Repaso de Errores',
          subtitle: 'Practica tus preguntas pendientes 2x',
          iconKey: 'rotate_ccw',
          requiresPaidPlan: true,
        ),
      );
    }

    if (q.contains('flashcard') || q.contains('tarjetas de memoria')) {
      addShortcut(
        const ChatActionShortcut(
          id: actionFlashcards,
          label: 'Abrir Flashcards',
          subtitle: 'Repaso ágil con tarjetas de memoria',
          iconKey: 'layers',
          requiresPaidPlan: true,
        ),
      );
    }

    if (q.contains('pdf') || q.contains('repositorio oficial')) {
      addShortcut(
        const ChatActionShortcut(
          id: actionPdfOfficial,
          label: 'Abrir Repositorio PDF Oficial',
          subtitle: 'Documento completo disponible sin internet',
          iconKey: 'file_text',
          requiresPaidPlan: true,
        ),
      );
    }

    if (q.contains('lecturas') || q.contains('articulos academicos')) {
      addShortcut(
        const ChatActionShortcut(
          id: actionReadings,
          label: 'Ir a Lecturas Académicas',
          subtitle: 'Textos completos de comprensión lectora',
          iconKey: 'book_open',
          requiresPaidPlan: true,
        ),
      );
    }

    if (q.contains('centro de estudio') || q.contains('modulo de estudio')) {
      addShortcut(
        const ChatActionShortcut(
          id: actionStudyHub,
          label: 'Ir al Centro de Estudio',
          subtitle: 'Lecturas, flashcards y bancos explicados',
          iconKey: 'book_open',
          requiresPaidPlan: true,
        ),
      );
    }

    if (q.contains('centro de practica') ||
        q.contains('modulo de practica') ||
        q.contains('practica guiada')) {
      addShortcut(
        const ChatActionShortcut(
          id: actionPracticeHub,
          label: 'Ir al Centro de Práctica',
          subtitle: 'Práctica guiada y simulacros',
          iconKey: 'target',
          requiresPaidPlan: true,
        ),
      );
    }

    if (q.contains('estadisticas') || q.contains('panel de rendimiento')) {
      addShortcut(
        const ChatActionShortcut(
          id: actionAnalytics,
          label: 'Ver Panel de Rendimiento',
          subtitle: 'Gráficas de precisión, racha y progreso',
          iconKey: 'bar_chart',
          requiresPaidPlan: true,
        ),
      );
    }

    if (q.contains('ranking') || q.contains('postulantes')) {
      addShortcut(
        const ChatActionShortcut(
          id: actionRanking,
          label: 'Ir al Ranking Oficial',
          subtitle: 'Posiciones y postulantes por ESFM',
          iconKey: 'trophy',
          requiresPaidPlan: true,
        ),
      );
    }

    if (q.contains('consejos del examen') || q.contains('tips del examen')) {
      addShortcut(
        const ChatActionShortcut(
          id: actionExamTips,
          label: 'Ver Consejos de Examen',
          subtitle: 'Estrategias prácticas para el día de prueba',
          iconKey: 'lightbulb',
          requiresPaidPlan: true,
        ),
      );
    }

    return shortcuts.take(3).toList();
  }

  static ChatActionShortcut shortcutForModule(AcademicModule mod) {
    final isSim = mod.archivoCifrado.contains('simulacro') ||
        mod.archivoCifrado.contains('exam_') ||
        mod.tipoSubcategoria == 'solucionarios_historicos';
    final metaParts = <String>[];
    if (mod.totalPreguntas > 0) metaParts.add('${mod.totalPreguntas} preguntas');
    if (mod.duracionSugeridaMin > 0) {
      metaParts.add('${mod.duracionSugeridaMin} min');
    }
    metaParts.add(isSim ? 'Simulacro' : 'Módulo de práctica');

    return ChatActionShortcut(
      id: '$moduleActionPrefix${mod.id}',
      label: isSim ? 'Ir a ${mod.titulo}' : 'Entrar a ${mod.titulo}',
      subtitle: metaParts.join(' · '),
      iconKey: isSim ? 'timer' : 'book_open',
      requiresPaidPlan: true,
    );
  }

  /// Si el mensaje es una solicitud directa de navegación ("quiero ingresar al
  /// módulo X", "llévame a un simulacro", "dame acceso directo a flashcards"),
  /// construye una respuesta inmediata de KAI con el botón de acceso directo
  /// (o aviso de plan de pago si el usuario es gratuito).
  static AiRichMessage? tryBuildDirectNavigationReply({
    required String userPrompt,
    required List<AcademicModule> modules,
    required bool isPaidPlan,
    required String messageId,
  }) {
    final trimmed = userPrompt.trim();
    if (trimmed.isEmpty || trimmed.length > 140) return null;
    if (_academicExplainVerbRegex.hasMatch(trimmed)) return null;
    if (!_navigationVerbRegex.hasMatch(trimmed)) return null;

    final shortcuts = resolveShortcutsFromQuery(
      query: trimmed,
      modules: modules,
    );
    if (shortcuts.isEmpty) return null;

    final primary = shortcuts.first;
    final replyText = isPaidPlan
        ? '¡Listo! Aquí tienes el acceso directo para ingresar con un clic a **${primary.label.replaceFirst(RegExp(r'^(Ir a |Entrar a |Iniciar |Abrir |Ver )'), '')}**:'
        : 'Los **accesos directos con un clic** desde el chat hacia simulacros y módulos están disponibles únicamente en los **planes de pago** (Plan Básico, Plan Completo o Tutor Premium). Puedes ingresar manualmente desde las pestañas **Práctica** o **Estudio**, o desbloquear los accesos directos aquí:';

    return AiRichMessage.plainAssistant(
      replyText,
      id: messageId,
      resolvedSpecialtyLabel: 'Acceso directo',
      actions: shortcuts,
    );
  }

  /// Limpia etiquetas `[[ACCION:...]]` del texto de KAI y adjunta los botones
  /// de acceso directo correspondientes (también para consultas de rendimiento).
  static AiRichMessage enrichAssistantReply({
    required String userPrompt,
    required AiRichMessage reply,
    required List<AcademicModule> modules,
    required bool isPaidPlan,
    String? weakestAreaName,
    int pendingErrorsCount = 0,
  }) {
    final extractedIds = <String>[];

    String stripTags(String text) {
      return text.replaceAllMapped(_actionTagRegex, (m) {
        final id = m.group(1)?.trim();
        if (id != null && id.isNotEmpty) extractedIds.add(id);
        return '';
      }).replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
    }

    final cleanedBlocks = reply.blocks.map((b) {
      if (b.text != null && _actionTagRegex.hasMatch(b.text!)) {
        return RichBlock(
          type: b.type,
          text: stripTags(b.text!),
          title: b.title,
          formula: b.formula,
          subtitle: b.subtitle,
          items: b.items,
          scene: b.scene,
        );
      }
      return b;
    }).toList();

    final cleanedPlain = reply.plainText != null
        ? stripTags(reply.plainText!)
        : reply.plainText;

    final shortcuts = <ChatActionShortcut>[...reply.actions];
    final seen = shortcuts.map((s) => s.id).toSet();

    void addIfValid(ChatActionShortcut? s) {
      if (s == null) return;
      if (seen.add(s.id)) shortcuts.add(s);
    }

    // 1. Etiquetas emitidas por el modelo [[ACCION:...]]
    for (final rawId in extractedIds) {
      addIfValid(resolveShortcutById(rawId, modules));
    }

    // 2. Si el estudiante consultó su rendimiento, ofrecer acciones prácticas reales
    if (AiChatService.isPerformanceQuery(userPrompt)) {
      if (pendingErrorsCount > 0) {
        addIfValid(
          ChatActionShortcut(
            id: actionMistakesReview,
            label: 'Repasar mis errores ($pendingErrorsCount)',
            subtitle: 'Ataca tus fallos pendientes para subir tu promedio',
            iconKey: 'rotate_ccw',
            requiresPaidPlan: true,
          ),
        );
      }
      if (weakestAreaName != null && weakestAreaName.trim().isNotEmpty) {
        final weakMod = matchDynamicModule(weakestAreaName, modules);
        if (weakMod != null) {
          addIfValid(shortcutForModule(weakMod));
        }
      }
      addIfValid(
        const ChatActionShortcut(
          id: actionSimulacroOficial,
          label: 'Ir a Simulacro Real',
          subtitle: 'Mide tu avance real con cronómetro',
          iconKey: 'timer',
          requiresPaidPlan: true,
        ),
      );
      addIfValid(
        const ChatActionShortcut(
          id: actionAnalytics,
          label: 'Ver estadísticas completas',
          subtitle: 'Historial detallado, racha y áreas',
          iconKey: 'bar_chart',
          requiresPaidPlan: true,
        ),
      );
    } else if (_navigationVerbRegex.hasMatch(userPrompt) ||
        _norm(userPrompt).contains('simulacro')) {
      for (final s in resolveShortcutsFromQuery(
        query: userPrompt,
        modules: modules,
      )) {
        addIfValid(s);
      }
    }

    return reply.copyWith(
      plainText: cleanedPlain,
      blocks: cleanedBlocks,
      actions: shortcuts.take(3).toList(),
    );
  }

  /// Convierte un ID de acción en un [ChatActionShortcut] verificando el catálogo dinámico.
  static ChatActionShortcut? resolveShortcutById(
    String rawId,
    List<AcademicModule> modules,
  ) {
    final id = rawId.trim();
    if (id.isEmpty) return null;

    if (id.startsWith(moduleActionPrefix)) {
      final modId = id.substring(moduleActionPrefix.length).trim();
      for (final m in modules) {
        if (m.id == modId) return shortcutForModule(m);
      }
      return null;
    }

    switch (id.toLowerCase()) {
      case actionSimulacroOficial:
        return const ChatActionShortcut(
          id: actionSimulacroOficial,
          label: 'Iniciar Simulacro Real',
          subtitle: 'Cronometrado · calificación al finalizar',
          iconKey: 'timer',
          requiresPaidPlan: true,
        );
      case actionSimulacrosHub:
        return const ChatActionShortcut(
          id: actionSimulacrosHub,
          label: 'Ver todos los Simulacros',
          subtitle: 'Simulacro 2026 y exámenes históricos',
          iconKey: 'target',
          requiresPaidPlan: true,
        );
      case actionPracticeHub:
        return const ChatActionShortcut(
          id: actionPracticeHub,
          label: 'Ir al Centro de Práctica',
          subtitle: 'Práctica guiada y simulacros',
          iconKey: 'target',
          requiresPaidPlan: true,
        );
      case actionMistakesReview:
        return const ChatActionShortcut(
          id: actionMistakesReview,
          label: 'Ir a Repaso de Errores',
          subtitle: 'Refuerza tus preguntas pendientes',
          iconKey: 'rotate_ccw',
          requiresPaidPlan: true,
        );
      case actionStudyHub:
        return const ChatActionShortcut(
          id: actionStudyHub,
          label: 'Ir al Centro de Estudio',
          subtitle: 'Lecturas, flashcards y material oficial',
          iconKey: 'book_open',
          requiresPaidPlan: true,
        );
      case actionPdfOfficial:
        return const ChatActionShortcut(
          id: actionPdfOfficial,
          label: 'Abrir Repositorio PDF Oficial',
          subtitle: 'Disponible sin internet',
          iconKey: 'file_text',
          requiresPaidPlan: true,
        );
      case actionFlashcards:
        return const ChatActionShortcut(
          id: actionFlashcards,
          label: 'Abrir Flashcards',
          subtitle: 'Repaso ágil por tarjetas',
          iconKey: 'layers',
          requiresPaidPlan: true,
        );
      case actionReadings:
        return const ChatActionShortcut(
          id: actionReadings,
          label: 'Ir a Lecturas Académicas',
          subtitle: 'Artículos de comprensión lectora',
          iconKey: 'book_open',
          requiresPaidPlan: true,
        );
      case actionAnalytics:
        return const ChatActionShortcut(
          id: actionAnalytics,
          label: 'Ver estadísticas completas',
          subtitle: 'Precisión, racha y progreso por área',
          iconKey: 'bar_chart',
          requiresPaidPlan: true,
        );
      case actionExamTips:
        return const ChatActionShortcut(
          id: actionExamTips,
          label: 'Ver Consejos de Examen',
          subtitle: 'Guía práctica para el día del examen',
          iconKey: 'lightbulb',
          requiresPaidPlan: true,
        );
      case actionRanking:
        return const ChatActionShortcut(
          id: actionRanking,
          label: 'Ir al Ranking Oficial',
          subtitle: 'Tabla de posiciones y postulantes',
          iconKey: 'trophy',
          requiresPaidPlan: true,
        );
      default:
        // Fallback: comprobar si pasaron un ID de módulo sin prefijo
        for (final m in modules) {
          if (m.id == id) return shortcutForModule(m);
        }
        return null;
    }
  }

  /// Ejecuta la redirección real con un clic desde el chat.
  /// Bloquea estrictamente a usuarios gratuitos y dispara [onRequiresPaidPlan].
  static Future<void> executeShortcut(
    BuildContext context, {
    required ChatActionShortcut action,
    required AccessTier accessTier,
    required VoidCallback onRequiresPaidPlan,
  }) async {
    FeedbackService.optionTap();

    // Regla estricta: accesos directos desde el chat SOLO para planes de pago
    if (action.requiresPaidPlan && !isPaidTier(accessTier)) {
      onRequiresPaidPlan();
      return;
    }

    final modules = await loadAvailableModules();
    if (!context.mounted) return;

    if (action.id.startsWith(moduleActionPrefix)) {
      final modId = action.id.substring(moduleActionPrefix.length).trim();
      AcademicModule? target;
      for (final m in modules) {
        if (m.id == modId) {
          target = m;
          break;
        }
      }
      if (target != null) {
        await _launchModule(context, target);
        return;
      }
    }

    switch (action.id) {
      case actionSimulacroOficial:
        AcademicModule? officialSim;
        for (final m in modules) {
          if (m.archivoCifrado.contains('simulacro')) {
            officialSim = m;
            break;
          }
        }
        await _launchOfficialSimulacro(context, officialSim);
        return;
      case actionSimulacrosHub:
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const _ShortcutWrapperScreen(
              title: 'Simulacros',
              child: PracticeCenterScreen(initialModeIndex: 1),
            ),
          ),
        );
        return;
      case actionPracticeHub:
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const _ShortcutWrapperScreen(
              title: 'Centro de Práctica',
              child: PracticeCenterScreen(initialModeIndex: 0),
            ),
          ),
        );
        return;
      case actionMistakesReview:
        final failed = await ProgressService.getFailedQuestions();
        if (!context.mounted) return;
        if (failed.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.success,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              content: const Text(
                '¡Genial! No tienes errores pendientes. Te llevamos a Simulacros.',
                style: TextStyle(color: Colors.white),
              ),
            ),
          );
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const _ShortcutWrapperScreen(
                title: 'Simulacros',
                child: PracticeCenterScreen(initialModeIndex: 1),
              ),
            ),
          );
          return;
        }
        final quiz = context.read<QuizProvider>();
        quiz.startCustomQuestionsSession(
          customQuestions: failed,
          mode: QuizMode.practice,
        );
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                PracticeScreen(title: 'Repaso de Errores (${failed.length})'),
          ),
        );
        return;
      case actionStudyHub:
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const _ShortcutWrapperScreen(
              title: 'Centro de Estudio',
              child: StudyHubScreen(),
            ),
          ),
        );
        return;
      case actionPdfOfficial:
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const RepositoryPdfViewerScreen(),
          ),
        );
        return;
      case actionFlashcards:
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const StudyFlashcardsScreen(),
          ),
        );
        return;
      case actionReadings:
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const StudyReadingsScreen(),
          ),
        );
        return;
      case actionAnalytics:
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const AnalyticsDashboardScreen(),
          ),
        );
        return;
      case actionExamTips:
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const RealExamTipsScreen(),
          ),
        );
        return;
      case actionRanking:
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const _ShortcutWrapperScreen(
              title: 'Ranking Oficial',
              child: LeaderboardScreen(initialTab: 1),
            ),
          ),
        );
        return;
      default:
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const _ShortcutWrapperScreen(
              title: 'Centro de Práctica',
              child: PracticeCenterScreen(initialModeIndex: 1),
            ),
          ),
        );
    }
  }

  static Future<void> _launchOfficialSimulacro(
    BuildContext context,
    AcademicModule? mod,
  ) async {
    final auth = context.read<AuthProvider>();
    final profile = await OnboardingProfileService.loadProfile(auth.user?.id);
    if (!context.mounted) return;
    final target = await OfficialAdmissionTargetsService.findTargetForUser(
      esfmName: profile?.esfmUa,
      specialtyName: profile?.especialidad,
    );
    if (!context.mounted) return;

    final fileName = mod?.archivoCifrado ?? 'esfm_simulacro_2026.enc';
    final title = mod?.titulo ?? 'Simulacro Oficial';
    final duration = mod?.duracionSugeridaMin ?? 120;
    final totalQ = mod?.totalPreguntas ?? 100;

    final confirmed = await OfficialExamBriefingScreen.confirmStart(
      context,
      studentName: profile?.nombre.isNotEmpty == true
          ? profile!.nombre
          : (auth.user?.name ?? 'Postulante'),
      examTitle: title,
      questionCount: totalQ,
      durationMinutes: duration,
      officialTarget: target,
    );
    if (!confirmed || !context.mounted) return;

    final quiz = context.read<QuizProvider>();
    await quiz.startSession(
      encFileName: fileName,
      moduleTitle: title,
      mode: QuizMode.examSimulation,
      maxQuestions: totalQ,
      customDurationMinutes: duration,
    );
    if (context.mounted && quiz.questions.isNotEmpty) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ExamScreen(title: title)),
      );
    }
  }

  static Future<void> _launchModule(
    BuildContext context,
    AcademicModule mod,
  ) async {
    final isSimulacro = mod.archivoCifrado.contains('simulacro') ||
        mod.archivoCifrado.contains('exam_') ||
        mod.tipoSubcategoria == 'solucionarios_historicos';

    if (isSimulacro) {
      await _launchOfficialSimulacro(context, mod);
      return;
    }

    final quiz = context.read<QuizProvider>();
    await quiz.startSession(
      encFileName: mod.archivoCifrado,
      moduleTitle: mod.titulo,
      mode: QuizMode.practice,
      maxQuestions: mod.totalPreguntas > 0 ? mod.totalPreguntas : 30,
      customDurationMinutes: mod.duracionSugeridaMin,
    );
    if (context.mounted && quiz.questions.isNotEmpty) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => PracticeScreen(title: mod.titulo)),
      );
    }
  }
}

class _ShortcutWrapperScreen extends StatelessWidget {
  final String title;
  final Widget child;

  const _ShortcutWrapperScreen({
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      appBar: AppBar(
        backgroundColor: AppColors.surface(isDark),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Volver al chat',
          icon: Icon(
            LucideIcons.arrowLeft,
            size: 20,
            color: AppColors.textPrimary(isDark),
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          title,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary(isDark),
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.hairline(isDark)),
        ),
      ),
      body: child,
    );
  }
}
