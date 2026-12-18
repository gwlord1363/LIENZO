import 'dart:async';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:lienzo_ia/lienzo_ia.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/catalog/catalog_model.dart';
import '../../core/services/feedback_service.dart';
import '../../core/theme/app_colors.dart';
import '../analytics/progress_service.dart';
import '../auth/auth_provider.dart';
import '../auth/phone_verification_dialog.dart';
import '../auth/user_model.dart';
import '../economy/coin_shop_sheet.dart';
import '../onboarding/onboarding_profile_service.dart';
import '../quiz/quiz_models.dart';
import 'ai_plan_quota_policy.dart';
import 'kai_chat_shortcuts_service.dart';
import 'kai_conversational_onboarding_screen.dart';
import 'kai_player_context_builder.dart';
import 'official_dynamic_service.dart';
import 'official_dynamic_vault_service.dart';
import 'tutor_diagnosis_engine.dart';
import 'tutor_voice_service.dart';

/// Pantalla fusionada del Tutor ESFM + Motor de Lienzo IA (`lienzo_ia`).
/// - Conecta `ChatTutorScreen` de forma segura a la Cloud Function `geminiRouter` (Vertex AI, 0 API Keys en cliente).
/// - Aplica el sistema de cuota diaria por porcentaje según el plan del usuario (Gratuito, 19 Bs, 50 Bs, 100 Bs).
/// - Permite a todos los planes conversar con Robo-Bot:
///   • Gratuito: 5 textos/día (20% c/u), sin Lienzo IA (sí Demos locales 0%).
///   • Entrada (19 Bs): ~28 textos (3.5%) / ~12 lienzos básicos (8%).
///   • Plan 50 Bs: 50 textos (2%) / 40 lienzos básicos (2.5%) / ~30 lienzos potentes (3.3%).
///   • Plan 100 Bs: 100 textos (1%) / ~71 lienzos básicos (1.4%) / ~60 lienzos potentes (1.65%).
class EsfmTutorCanvasScreen extends StatefulWidget {
  final QuestionModel? question;
  final String? selectedOption;
  final bool autoExplainWrongAnswer;
  final bool revealAnswer;
  final AiProxyTransport? transportOverride;

  const EsfmTutorCanvasScreen({
    super.key,
    this.question,
    this.selectedOption,
    this.autoExplainWrongAnswer = false,
    this.revealAnswer = true,
    this.transportOverride,
  });

  static Future<void> open(
    BuildContext context, {
    QuestionModel? question,
    String? selectedOption,
    bool autoExplainWrongAnswer = false,
    bool revealAnswer = true,
    bool skipOnboarding = false,
  }) async {
    FeedbackService.riddle();
    final isTestEnv = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('TestWidgetsFlutterBinding');

    Widget buildTarget() => EsfmTutorCanvasScreen(
          question: question,
          selectedOption: selectedOption,
          autoExplainWrongAnswer: autoExplainWrongAnswer,
          revealAnswer: revealAnswer,
        );

    if (!skipOnboarding && !isTestEnv) {
      String? uid;
      String studentName = 'Postulante';
      try {
        final auth = context.read<AuthProvider>();
        uid = auth.user?.id;
        studentName = auth.user?.name ?? 'Postulante';
      } catch (_) {}

      final alreadySeen =
          await OnboardingProfileService.hasCompletedKaiOnboarding(uid);
      if (!alreadySeen && context.mounted) {
        final profile = await OnboardingProfileService.loadProfile(uid);
        if (profile != null && profile.nombre.trim().isNotEmpty) {
          studentName = profile.nombre;
        }
        if (!context.mounted) return;
        await Navigator.of(context).push(
          PageRouteBuilder<void>(
            transitionDuration: const Duration(milliseconds: 280),
            pageBuilder: (routeCtx, __, ___) =>
                KaiConversationalOnboardingScreen(
              userId: uid,
              studentName: studentName,
              onCompleted: () {
                Navigator.of(routeCtx).pushReplacement(
                  MaterialPageRoute(builder: (_) => buildTarget()),
                );
              },
            ),
            transitionsBuilder: (_, animation, __, child) {
              return FadeTransition(
                opacity: CurvedAnimation(
                  parent: animation,
                  curve: const Cubic(0.22, 1, 0.36, 1),
                ),
                child: child,
              );
            },
          ),
        );
        return;
      }
    }

    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => buildTarget()),
    );
  }

  static EsfmSpecialty? _matchSpecialtyText(String raw) {
    if (raw.isEmpty) return null;
    if (raw.contains('física') ||
        raw.contains('fisica') ||
        raw.contains('cinemát') ||
        raw.contains('cinemat') ||
        raw.contains('dinámica') ||
        raw.contains('dinamica') ||
        raw.contains('newton') ||
        raw.contains('joule') ||
        raw.contains('ohm') ||
        raw.contains('mru') ||
        raw.contains('gravedad') ||
        raw.contains('aceleración') ||
        raw.contains('aceleracion') ||
        raw.contains('circuito')) {
      return EsfmSpecialty.fisica;
    }
    if (raw.contains('quím') ||
        raw.contains('quim') ||
        raw.contains('estequiometr') ||
        raw.contains('molaridad') ||
        raw.contains('dilución') ||
        raw.contains('dilucion') ||
        raw.contains('tabla periódica') ||
        raw.contains('tabla periodica') ||
        raw.contains('enlace iónico') ||
        raw.contains('enlace covalente') ||
        raw.contains('ácido') ||
        raw.contains('acido')) {
      return EsfmSpecialty.quimica;
    }
    if (raw.contains('matem') ||
        raw.contains('álgebra') ||
        raw.contains('algebra') ||
        raw.contains('geometr') ||
        raw.contains('aritmét') ||
        raw.contains('aritmet') ||
        raw.contains('trigonometr') ||
        raw.contains('ecuación') ||
        raw.contains('ecuacion') ||
        raw.contains('razonamiento lógico') ||
        raw.contains('razonamiento logico')) {
      return EsfmSpecialty.matematica;
    }
    if (raw.contains('biolog') ||
        raw.contains('geograf') ||
        raw.contains('ciencias naturales') ||
        raw.contains('célula') ||
        raw.contains('celula') ||
        raw.contains('genética') ||
        raw.contains('genetica') ||
        raw.contains('fotosíntesis') ||
        raw.contains('fotosintesis') ||
        raw.contains('ecosistema') ||
        raw.contains('cuencas')) {
      return EsfmSpecialty.biologia;
    }
    if (raw.contains('lengua') ||
        raw.contains('literat') ||
        raw.contains('comprensión lectora') ||
        raw.contains('comprension lectora') ||
        raw.contains('razonamiento verbal') ||
        raw.contains('comunicación') ||
        raw.contains('comunicacion') ||
        raw.contains('ortograf') ||
        raw.contains('sintax')) {
      return EsfmSpecialty.lenguaje;
    }
    if (raw.contains('histor') ||
        raw.contains('sociales') ||
        raw.contains('realidad nacional') ||
        raw.contains('cívica') ||
        raw.contains('civica') ||
        raw.contains('pedagog') ||
        raw.contains('ley 070') ||
        raw.contains('avelino') ||
        raw.contains('mescp') ||
        raw.contains('sistema educativo') ||
        raw.contains('normativa') ||
        raw.contains('filosof') ||
        raw.contains('psicolog') ||
        raw.contains('educat') ||
        raw.contains('curríc') ||
        raw.contains('curric')) {
      return EsfmSpecialty.historia;
    }
    return null;
  }

  /// Detecta automáticamente la materia especializada desde la pregunta activa:
  /// 1) Prioriza `temaODisciplina` (ej. "FÍSICA", "QUÍMICA", "BIOLOGÍA", "GEOGRAFÍA").
  /// 2) Luego inspecciona `componente` (ej. "RAZONAMIENTO LÓGICO", "COMPRENSIÓN LECTORA").
  /// 3) Como respaldo analiza el enunciado `pregunta`.
  static EsfmSpecialty mapQuestionToSpecialty(QuestionModel? q) {
    if (q == null) return EsfmSpecialty.general;
    return _matchSpecialtyText(q.temaODisciplina.toLowerCase()) ??
        _matchSpecialtyText(q.componente.toLowerCase()) ??
        _matchSpecialtyText(q.pregunta.toLowerCase()) ??
        EsfmSpecialty.general;
  }

  static ChatQuestionContext? buildQuestionContext(
    QuestionModel? question,
    String? selectedOption, {
    bool revealAnswer = true,
  }) {
    if (question == null) return null;
    return ChatQuestionContext(
      questionId: question.id.toString(),
      component: question.componente,
      topic: question.temaODisciplina,
      statement: question.pregunta,
      options: question.opciones,
      selectedOption: selectedOption,
      correctOption: question.respuestaCorrecta,
      rationale: question.sustento,
      revealAnswer: revealAnswer,
    );
  }

  static String? buildQuestionPrompt(
    QuestionModel? question,
    String? selectedOption,
  ) {
    if (question == null) return null;
    final spec = mapQuestionToSpecialty(question);
    final normSelected = selectedOption?.trim().toUpperCase();
    final normCorrect = question.respuestaCorrecta.trim().toUpperCase();
    if (normSelected != null &&
        normSelected.isNotEmpty &&
        normSelected != normCorrect) {
      final chosenText = question.opciones[normSelected]?.trim();
      final correctText = question.opciones[normCorrect]?.trim();
      if (chosenText != null &&
          chosenText.isNotEmpty &&
          correctText != null &&
          correctText.isNotEmpty) {
        return 'Elegí «$chosenText» en esta pregunta de ${spec.shortLabel}. Explícame paso a paso por qué el resultado correcto es «$correctText».';
      }
      return 'Fallé esta pregunta de ${spec.shortLabel}. Explícame paso a paso cuál es el resultado correcto y por qué.';
    }
    return 'Explícame paso a paso esta pregunta de ${spec.shortLabel}.';
  }

  /// Determina si una solicitud de lienzo debe servirse desde la dinámica
  /// oficial pregenerada (`q2026_XXX`) o enviarse a Gemini en vivo.
  ///
  /// Reglas estrictas para evitar que KAI repita siempre el mismo gráfico:
  /// 1. Debe ser modo lienzo (`request.isCanvas`).
  /// 2. La pregunta debe seguir adjunta en el chat (`request.activeQuestionId`
  ///    no nulo y coincidente con la pregunta oficial).
  /// 3. La dinámica oficial solo se sirve UNA vez por conversación (si el
  ///    usuario sigue preguntando después, va a Gemini en vivo).
  /// 4. Si el usuario pide "otro ejemplo", "un ejercicio complicado", un
  ///    problema nuevo/diferente o no se refiere a *esta* pregunta, va a
  ///    Gemini en vivo.
  static bool shouldUseOfficialDynamic({
    required AiProxyRequest request,
    required QuestionModel? widgetQuestion,
    required Set<String> servedOfficialIds,
  }) {
    if (!request.isCanvas) return false;
    final activeId = request.activeQuestionId?.trim();
    if (activeId == null || activeId.isEmpty) return false;

    final officialId = OfficialDynamicService.normalizePreguntaId(activeId);
    if (officialId == null) return false;

    if (widgetQuestion != null) {
      final widgetOfficialId =
          OfficialDynamicService.normalizePreguntaId(widgetQuestion.id);
      if (widgetOfficialId != null && widgetOfficialId != officialId) {
        return false;
      }
    }

    // Nunca repetir la misma dinámica oficial en el mismo hilo de chat.
    if (servedOfficialIds.contains(officialId)) return false;

    final p = request.prompt.toLowerCase().trim();
    if (p.isEmpty) return false;

    // Si el usuario pide explícitamente otro ejemplo, un nuevo ejercicio o
    // cualquier variación/tema distinto, siempre debe generar Gemini en vivo.
    final asksForDifferentOrNew = RegExp(
      r'\b(otro|otra|otros|otras|nuevo|nueva|nuevos|nuevas|inventa|inv[eé]ntame|similar|parecido|parecida|distinto|distinta|diferente|cambia\s+los\s+datos|con\s+otros|complicado|complicada|m[aá]s\s+dif[ií]cil|m[aá]s\s+f[aá]cil|aparte|dame\s+un|hazme\s+un|crea\s+un|dib[uú]jame\s+un|dibujame\s+un|mu[eé]strame\s+un|expl[ií]came\s+un)\b',
    ).hasMatch(p);
    if (asksForDifferentOrNew) return false;

    // Solo usar la dinámica oficial si el prompt realmente se refiere a esta
    // pregunta activa (prompt inicial automático, chips rápidos o referencia directa).
    final refersToActiveQuestion = RegExp(
      r'\b(esta\s+pregunta|este\s+ejercicio|este\s+problema|esta\s+cuesti[oó]n|la\s+pregunta|el\s+problema|expl[ií]camelo|expl[ií]came\s+esto|expl[ií]came\s+paso\s+a\s+paso|resu[eé]lvelo|resuelve\s+esto|ver\s+en\s+pizarra|pizarra\s+visual|mi\s+respuesta\s+fue\s+incorrecta|resultado\s+correcto|opci[oó]n\s+[a-e]|la\s+correcta\s+es)\b',
    ).hasMatch(p);

    return refersToActiveQuestion;
  }

  /// Combina la instrucción base del tutor con el bloque de datos reales del estudiante
  /// para que KAI conozca fortalezas, debilidades, errores y racha en cada consulta.
  static String enrichSystemInstructionWithPlayerContext({
    required String baseInstruction,
    required String playerContext,
  }) {
    final cleanBase = baseInstruction.trim();
    final cleanPlayer = playerContext.trim();
    if (cleanPlayer.isEmpty) return cleanBase;
    if (cleanBase.isEmpty) return cleanPlayer;
    return '$cleanBase\n\n$cleanPlayer';
  }

  @override
  State<EsfmTutorCanvasScreen> createState() => _EsfmTutorCanvasScreenState();
}

class _EsfmTutorCanvasScreenState extends State<EsfmTutorCanvasScreen> {
  static const String _routerUrl = String.fromEnvironment(
    'GEMINI_FUNCTION_URL',
    defaultValue:
        'https://us-central1-esfm-2027.cloudfunctions.net/geminiRouter',
  );

  late final ValueNotifier<double> _usedPercentNotifier;
  double? _lastSyncedAuthPercent;
  // Almacenamiento estrictamente volátil en RAM para planes 19 Bs y 0 Bs (`ram_only`).
  // Solo vive mientras esta pantalla permanece abierta y se descarta al salir (`dispose()`).
  String? _volatileRamPreguntaId;
  Map<String, dynamic>? _volatileRamDynamic;
  // Evita devolver la misma dinámica oficial repetidamente en mensajes posteriores.
  final Set<String> _servedOfficialDynamicIds = <String>{};
  List<AcademicModule> _availableCatalogModules = const [];

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    _lastSyncedAuthPercent = auth.aiUsagePercentToday;
    _usedPercentNotifier = ValueNotifier<double>(auth.aiUsagePercentToday);
    // Si el plan expiró o bajó a 19 Bs / 0 Bs, purgar cualquier bóveda offline previa.
    if (!OfficialDynamicVaultService.isEligibleForOfflineVault(auth.accessTier)) {
      unawaited(OfficialDynamicVaultService.purgeAll());
    }
    _configureHybridVoiceDelegate(auth.accessTier);
    unawaited(_loadCatalogModules());
  }

  Future<List<AcademicModule>> _loadCatalogModules() async {
    if (_availableCatalogModules.isNotEmpty) return _availableCatalogModules;
    final isTestEnv = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('TestWidgetsFlutterBinding');
    if (isTestEnv) {
      // En tests de widgets (FakeAsync), evitar bloquear el turno si el asset
      // todavía no fue precargado desde SharedPreferences o caché.
      return _availableCatalogModules;
    }
    final loaded = await KaiChatShortcutsService.loadAvailableModules();
    if (mounted) {
      _availableCatalogModules = loaded;
    }
    return loaded;
  }

  Future<AiRichMessage?> _handleDirectShortcutIntent(String userPrompt) async {
    if (!mounted) return null;
    if (!KaiChatShortcutsService.looksLikeDirectNavigation(userPrompt)) {
      return null;
    }
    final auth = context.read<AuthProvider>();
    final modules = await _loadCatalogModules();
    if (!mounted) return null;
    return KaiChatShortcutsService.tryBuildDirectNavigationReply(
      userPrompt: userPrompt,
      modules: modules,
      isPaidPlan: KaiChatShortcutsService.isPaidTier(auth.accessTier),
      messageId: 'shortcut_${DateTime.now().microsecondsSinceEpoch}',
    );
  }

  Future<AiRichMessage> _enrichAssistantMessage(
    String userPrompt,
    AiRichMessage reply,
  ) async {
    if (!mounted) return reply;
    if (!KaiChatShortcutsService.needsReplyEnrichment(userPrompt, reply)) {
      return reply;
    }
    final auth = context.read<AuthProvider>();
    final modules = await _loadCatalogModules();
    if (!mounted) return reply;

    String? weakestArea;
    int pendingErrors = 0;
    if (AiChatService.isPerformanceQuery(userPrompt)) {
      try {
        final diag = await TutorDiagnosisEngine.generateFullReport();
        weakestArea = diag.weakestArea?.areaName;
        pendingErrors = diag.pendingErrorsCount;
      } catch (_) {}
      if (pendingErrors == 0) {
        try {
          final failed = await ProgressService.getFailedQuestions();
          pendingErrors = failed.length;
        } catch (_) {}
      }
    }

    return KaiChatShortcutsService.enrichAssistantReply(
      userPrompt: userPrompt,
      reply: reply,
      modules: modules,
      isPaidPlan: KaiChatShortcutsService.isPaidTier(auth.accessTier),
      weakestAreaName: weakestArea,
      pendingErrorsCount: pendingErrors,
    );
  }

  void _handleActionShortcutTap(ChatActionShortcut action) {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    unawaited(
      KaiChatShortcutsService.executeShortcut(
        context,
        action: action,
        accessTier: auth.accessTier,
        onRequiresPaidPlan: () => _showQuotaOrUpgradeSheet('chat_shortcuts'),
      ),
    );
  }

  void _configureHybridVoiceDelegate(AccessTier tier) {
    // Voz de IA en la nube (Chirp 3 HD) desactivada temporalmente;
    // KAI utiliza el motor de voz masculina natural offline mejorado ($0).
    if (!TutorVoiceService.enableCloudAiVoice) {
      CanvasNarrationService.instance.hdSpeakDelegate = null;
      CanvasNarrationService.instance.hdStopDelegate = null;
      return;
    }

    final policy = AiPlanQuotaPolicy.forTier(tier);
    if (!policy.hasHdVoice) {
      CanvasNarrationService.instance.hdSpeakDelegate = null;
      CanvasNarrationService.instance.hdStopDelegate = null;
      return;
    }

    CanvasNarrationService.instance.hdStopDelegate = TutorVoiceService.stop;
    CanvasNarrationService.instance.hdSpeakDelegate = ({
      required String text,
      required String ownerId,
      required double speed,
      required String voiceGender,
    }) async {
      final activeTier = mounted
          ? context.read<AuthProvider>().accessTier
          : tier;
      if (!AiPlanQuotaPolicy.forTier(activeTier).hasHdVoice) {
        return false;
      }

      // 1) Si es una pregunta/presentación pregenerada de las 804 oficiales, usar caché compartida
      //    en Cloud Storage (`dinamicas_oficiales_2026/{preguntaId}.mp3`): el primer usuario
      //    premium (50/100 Bs) lo genera y guarda en Storage; los siguientes lo reutilizan a $0 API
      //    descontando normalmente de su plan.
      final qId = widget.question?.id.toString();
      if (qId != null &&
          qId.isNotEmpty &&
          !ownerId.startsWith('msg_') &&
          !ownerId.startsWith('chat_')) {
        final playedHd = await TutorVoiceService.playQuestionHdAudioOrFallback(
          questionId: qId,
          tier: activeTier,
          fallbackText: text,
          speedMultiplier: speed,
          voiceGenderOverride: voiceGender,
          onQuotaUpdated: (pct) => _syncAuthQuotaSafely(pct),
          force: true,
        );
        if (playedHd) return true;
      }

      // 2) Para mensajes en vivo pulsados bajo demanda ("Escuchar"), usar Chirp 3 HD con caché
      //    compartida en Cloud Storage + caché local. Solo en el Lienzo se respeta el género del
      //    avatar (`'female'` o `'male'`) gastando exactamente la misma cantidad de caracteres.
      if (ownerId.startsWith('msg_') ||
          ownerId.startsWith('chat_') ||
          ownerId.startsWith('rich_msg_')) {
        await TutorVoiceService.speakLiveAiOnDemand(
          text: text,
          tier: activeTier,
          readingId: ownerId,
          questionId: qId,
          speedMultiplier: speed,
          voiceGenderOverride: voiceGender,
          onQuotaUpdated: (pct) => _syncAuthQuotaSafely(pct),
        );
        return true;
      }

      // Fallback a TTS nativo entusiasta ($0) para escenas generadas dinámicamente sin audio pregrabado
      return false;
    };
  }

  @override
  void dispose() {
    CanvasNarrationService.instance.hdSpeakDelegate = null;
    CanvasNarrationService.instance.hdStopDelegate = null;
    _volatileRamPreguntaId = null;
    _volatileRamDynamic = null;
    _usedPercentNotifier.dispose();
    super.dispose();
  }

  void _syncAuthQuotaSafely(double remotePct) {
    if (_lastSyncedAuthPercent != null &&
        (remotePct - _lastSyncedAuthPercent!).abs() < 0.01) {
      return;
    }
    _lastSyncedAuthPercent = remotePct;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if ((_usedPercentNotifier.value - remotePct).abs() > 0.01) {
        _usedPercentNotifier.value = remotePct.clamp(0.0, 100.0);
      }
    });
  }

  Future<AiProxyResponse> _callGeminiRouterProxy(AiProxyRequest request) async {
    if (widget.transportOverride != null) {
      return widget.transportOverride!(request);
    }
    if (Firebase.apps.isEmpty || FirebaseAuth.instance.currentUser == null) {
      throw Exception(
        'Inicia sesión con Google o tu correo para conversar con KAI en línea. También puedes abrir "Demos interactivas" sin conexión.',
      );
    }

    final currentUser = FirebaseAuth.instance.currentUser!;

    // Validación anti-abuso de cuota gratuita de IA por dispositivo
    if (mounted) {
      final authProvider = context.read<AuthProvider>();
      final abuseCheck = await authProvider.validateAiAccessBeforeRequest();
      if (!abuseCheck.allowed) {
        if (abuseCheck.requiresPhoneVerification && mounted) {
          final verified = await PhoneVerificationDialog.show(
            context,
            deviceId: abuseCheck.deviceId,
          );
          if (!verified) {
            throw Exception(
              abuseCheck.message ??
                  'Verifica tu número de celular para elegir esta como tu cuenta oficial y seguir usando la IA gratuita.',
            );
          }
        } else {
          throw Exception(
            abuseCheck.message ??
                'Esta cuenta secundaria tiene la cuota gratuita de IA restringida en este dispositivo.',
          );
        }
      }
    }

    final idToken = await currentUser.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      throw Exception('Tu sesión expiró. Vuelve a iniciar sesión.');
    }

    // -------------------------------------------------------------------------
    // ARQUITECTURA HÍBRIDA 2026:
    // Solo usa dinámica oficial (`q2026_001..q2026_804`) cuando el usuario pide
    // explicar ESTA pregunta activa (y aún no se mostró en este hilo).
    // Si pide otro ejemplo, un ejercicio nuevo o desancló la pregunta -> Gemini en vivo.
    // -------------------------------------------------------------------------
    final useOfficial = EsfmTutorCanvasScreen.shouldUseOfficialDynamic(
      request: request,
      widgetQuestion: widget.question,
      servedOfficialIds: _servedOfficialDynamicIds,
    );
    final officialPreguntaId = useOfficial
        ? OfficialDynamicService.normalizePreguntaId(request.activeQuestionId)
        : null;

    if (officialPreguntaId != null) {
      final verifiedResultText = widget.question != null
          ? widget.question!.opciones[widget.question!.respuestaCorrecta.trim().toUpperCase()]
          : null;
      final tier = mounted ? context.read<AuthProvider>().accessTier : AccessTier.free;
      final eligibleOffline =
          OfficialDynamicVaultService.isEligibleForOfflineVault(tier);

      if (eligibleOffline) {
        final cached = await OfficialDynamicVaultService.readEncrypted(
          uid: currentUser.uid,
          preguntaId: officialPreguntaId,
        );
        if (cached != null) {
          _servedOfficialDynamicIds.add(officialPreguntaId);
          if (mounted && tier == AccessTier.free) {
            setState(() {});
          }
          final sanitized =
              OfficialDynamicService.sanitizePayloadOptionLetters(
            cached,
            verifiedResultText: verifiedResultText,
          );
          return AiProxyResponse(
            text: json.encode(sanitized),
            modelUsed: 'official-2026-offline-vault',
          );
        }
      } else if (_volatileRamPreguntaId == officialPreguntaId &&
          _volatileRamDynamic != null) {
        _servedOfficialDynamicIds.add(officialPreguntaId);
        if (mounted && tier == AccessTier.free) {
          setState(() {});
        }
        final sanitized = OfficialDynamicService.sanitizePayloadOptionLetters(
          _volatileRamDynamic!,
          verifiedResultText: verifiedResultText,
        );
        return AiProxyResponse(
          text: json.encode(sanitized),
          modelUsed: 'official-2026-ram-session',
        );
      }

      final officialRes = await OfficialDynamicService.fetchOfficialDynamic(
        preguntaId: officialPreguntaId,
        idToken: idToken,
      );

      if (officialRes.isOk && officialRes.payloadJson != null) {
        if (officialRes.usedPercent != null) {
          _usedPercentNotifier.value =
              officialRes.usedPercent!.clamp(0.0, 100.0);
        }

        final sanitizedPayload =
            OfficialDynamicService.sanitizePayloadOptionLetters(
          officialRes.payloadJson!,
          verifiedResultText: verifiedResultText,
        );
        _servedOfficialDynamicIds.add(officialPreguntaId);
        if (mounted && tier == AccessTier.free) {
          setState(() {});
        }

        if (eligibleOffline && officialRes.shouldSaveEncryptedOffline) {
          await OfficialDynamicVaultService.writeEncrypted(
            uid: currentUser.uid,
            preguntaId: officialPreguntaId,
            payloadJson: sanitizedPayload,
            sha256: officialRes.sha256,
          );
        } else {
          // Planes 19 Bs y 0 Bs: estrictamente en RAM volátil (se descarta en dispose()).
          _volatileRamPreguntaId = officialPreguntaId;
          _volatileRamDynamic = sanitizedPayload;
        }

        return AiProxyResponse(
          text: json.encode(sanitizedPayload),
          modelUsed: 'official-2026-cloud',
          usage: officialRes.estimatedTokens != null
              ? AiTokenUsage(
                  promptTokens: 0,
                  outputTokens: officialRes.estimatedTokens!,
                  totalTokens: officialRes.estimatedTokens!,
                  model: 'official-2026-cloud',
                )
              : null,
        );
      }

      if (officialRes.status == OfficialDynamicStatus.trialExhausted) {
        if (mounted) _showQuotaOrUpgradeSheet('canvas');
        throw Exception(
          officialRes.errorMessage ??
              'Ya usaste tus 3 dinámicas oficiales gratuitas de esta semana. Amplía tu plan para continuar.',
        );
      }

      if (officialRes.status == OfficialDynamicStatus.quotaExceeded) {
        _usedPercentNotifier.value = 100.0;
        if (mounted) _showQuotaOrUpgradeSheet('quota_exceeded');
        throw Exception(
          officialRes.errorMessage ??
              'Alcanzaste el 100% de tu energía de IA en este ciclo.',
        );
      }

      if (officialRes.status == OfficialDynamicStatus.rateLimited ||
          officialRes.status == OfficialDynamicStatus.forbidden) {
        throw Exception(
          officialRes.errorMessage ??
              'No se pudo abrir esta dinámica oficial en este momento.',
        );
      }
      // En caso de `notFound` (404) u otro fallo transitorio, hace fallback a Gemini en vivo.
    }

    final contents = <Map<String, dynamic>>[
      for (final turn in request.memoryWindow)
        {
          'role': turn.role == 'model' ? 'model' : 'user',
          'parts': [
            {'text': turn.text},
          ],
        },
      {
        'role': 'user',
        'parts': [
          {'text': request.prompt},
        ],
      },
    ];

    final activeAuth = mounted ? context.read<AuthProvider>() : null;
    final activeUser = activeAuth?.user;
    final isPaidPlan = activeAuth != null &&
        KaiChatShortcutsService.isPaidTier(activeAuth.accessTier);
    final isPerfQuery =
        !request.isCanvas && AiChatService.isPerformanceQuery(request.prompt);

    final playerContext = await KaiPlayerContextBuilder.loadAndBuild(
      user: activeUser,
      compactForCanvas: request.isCanvas,
      detailedPerformanceMode: isPerfQuery,
    );
    var combinedContext = playerContext;
    if (!request.isCanvas) {
      final modules = await _loadCatalogModules();
      final shortcutsHint = KaiChatShortcutsService.buildSystemShortcutsHint(
        modules: modules,
        isPaidPlan: isPaidPlan,
      );
      combinedContext = '$playerContext\n\n$shortcutsHint';
    }
    final enrichedSystemInstruction =
        EsfmTutorCanvasScreen.enrichSystemInstructionWithPlayerContext(
      baseInstruction: request.systemInstruction,
      playerContext: combinedContext,
    );

    final payload = <String, dynamic>{
      'mode': request.isCanvas ? 'canvas' : 'plain',
      'qualityTier': request.qualityTier,
      'expectJson': request.expectJson,
      if (request.specialty != null && request.specialty!.isNotEmpty)
        'specialty': request.specialty,
      'systemInstruction': enrichedSystemInstruction,
      'contents': contents,
      'generationConfig': {
        'temperature': request.temperature,
        'maxOutputTokens': request.maxOutputTokens,
      },
    };

    final response = await http
        .post(
          Uri.parse(_routerUrl),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $idToken',
          },
          body: json.encode(payload),
        )
        .timeout(const Duration(seconds: 55));

    Map<String, dynamic> decoded = const {};
    try {
      final raw = json.decode(response.body);
      if (raw is Map<String, dynamic>) decoded = raw;
    } catch (_) {}

    if (response.statusCode == 200) {
      final quota = decoded['quota'];
      if (quota is Map && quota['usedPercent'] is num) {
        final nextPct = (quota['usedPercent'] as num).toDouble().clamp(0.0, 100.0);
        _usedPercentNotifier.value = nextPct;
      }

      AiTokenUsage? usage;
      final usageMeta = decoded['usageMetadata'];
      if (usageMeta is Map) {
        final promptTokens = (usageMeta['promptTokenCount'] as num?)?.toInt() ?? 0;
        final outputTokens =
            (usageMeta['candidatesTokenCount'] as num?)?.toInt() ?? 0;
        final totalTokens = (usageMeta['totalTokenCount'] as num?)?.toInt() ??
            (promptTokens + outputTokens);
        usage = AiTokenUsage(
          promptTokens: promptTokens,
          outputTokens: outputTokens,
          totalTokens: totalTokens,
          model: decoded['modelUsed']?.toString(),
        );
      }

      final text = decoded['text']?.toString().trim() ?? '';
      if (text.isEmpty) {
        throw Exception('La IA devolvió una respuesta vacía. Intenta de nuevo.');
      }

      return AiProxyResponse(
        text: text,
        modelUsed: decoded['modelUsed']?.toString(),
        usage: usage,
      );
    }

    if (response.statusCode == 403) {
      final reason = decoded['forbiddenReason']?.toString() ?? 'canvas';
      if (mounted) {
        _showQuotaOrUpgradeSheet(
          reason == 'advanced_model_requires_pro_plan'
              ? 'advanced_model'
              : 'canvas',
        );
      }
      throw Exception(
        decoded['error']?.toString() ??
            'Tu plan actual no incluye esta función de IA.',
      );
    }

    if (response.statusCode == 429) {
      _usedPercentNotifier.value = 100.0;
      if (mounted) {
        _showQuotaOrUpgradeSheet('quota_exceeded');
      }
      throw Exception(
        decoded['error']?.toString() ??
            'Alcanzaste el 100% de tu energía diaria de IA. Se renovará mañana.',
      );
    }

    throw Exception(
      decoded['error']?.toString() ??
          'Error de conexión con KAI (HTTP ${response.statusCode}).',
    );
  }

  Future<void> _showQuotaOrUpgradeSheet(String reason) async {
    if (reason == 'plans') {
      CoinShopSheet.show(context);
      return;
    }

    final auth = context.read<AuthProvider>();
    final policy = AiPlanQuotaPolicy.forTier(auth.accessTier);
    final usedPct = _usedPercentNotifier.value;
    final remPct = (100.0 - usedPct).clamp(0.0, 100.0);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final freeDemosUsed = auth.accessTier == AccessTier.free
        ? await AiPlanQuotaPolicy.getFreeWeeklyCanvasDemosUsed()
        : 0;
    if (!mounted) return;

    String title = 'Tu energía con KAI (${policy.cycleBadgeLabel})';
    String subtitle =
        'Se recarga ${policy.cycleLongDescription}. Te queda ${remPct.toStringAsFixed(0)}% disponible para seguir estudiando sin interrupciones.';

    if (reason == 'canvas') {
      title = 'Aprende viendo cada paso en pizarra';
      subtitle =
          'En el Plan Gratuito tienes 3 ejemplos visuales gratis cada semana (usaste $freeDemosUsed/3). Con el Plan Básico (19 Bs) puedes abrir la pizarra interactiva en cualquier pregunta y estudiar sin anuncios.';
    } else if (reason == 'chat_shortcuts') {
      title = 'Accesos directos desde el chat';
      subtitle =
          'Con un clic, KAI te redirige directo a simulacros, repaso de errores o cualquier módulo que le pidas dentro del chat. Disponible desde el Plan Básico (19 Bs).';
    } else if (reason == 'advanced_model') {
      title = 'Explicaciones más profundas con KAI';
      subtitle =
          'El modo Profundo te da explicaciones más detalladas, seguimiento inteligente de tus datos y consejos adaptados a tu nivel para dominar los temas difíciles. Incluido en Plan Completo (50 Bs) y Tutor Premium (100 Bs).';
    } else if (reason == 'chat_history') {
      title = 'Guarda tus clases por materia';
      subtitle =
          'Con Plan Completo (50 Bs) y Tutor Premium (100 Bs), KAI recuerda tus conversaciones separadas por materia para que repases cuando quieras sin empezar de cero.';
    } else if (reason == 'quota_exceeded') {
      title = '¡Buen ritmo! Usaste tu energía de este ciclo';
      subtitle =
          'Tu energía se recarga ${policy.cycleLongDescription}. Si quieres seguir estudiando hoy mismo con recargas diarias y mayor capacidad, puedes mejorar tu plan.';
    }

    String fmtPct(double v) => v % 1 == 0
        ? '${v.toStringAsFixed(0)}%'
        : '${v.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '')}%';

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final screenH = MediaQuery.sizeOf(ctx).height;
        final maxSheetHeight = (screenH * 0.86).clamp(320.0, 740.0);
        final cardBg = isDark
            ? const Color(0xFF141E33)
            : const Color(0xFFF6F9FE);
        final cardBorder = isDark
            ? Colors.white.withValues(alpha: 0.08)
            : const Color(0xFFE2E8F0);
        final mutedText =
            isDark ? Colors.white60 : const Color(0xFF64748B);

        return Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 560,
              maxHeight: maxSheetHeight,
            ),
            child: Container(
              key: const ValueKey('kai_quota_upgrade_sheet'),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : Colors.white,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Encabezado fijo (handle + título + plan actual)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: Colors.grey.withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(9),
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.primary.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: Icon(
                                  reason == 'chat_shortcuts'
                                      ? LucideIcons.compass
                                      : LucideIcons.zap,
                                  color: AppColors.primary,
                                  size: 19,
                                ),
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Text(
                                  title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 16,
                                    height: 1.25,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color:
                                    AppColors.primary.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _AutoSlidingMarqueeText(
                                    text:
                                        'Tu plan actual: ${policy.planNameWithPrice}',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Cuerpo desplazable optimizado para celulares (cero desbordes)
                    Flexible(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              subtitle,
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.4,
                                color: isDark
                                    ? Colors.white70
                                    : const Color(0xFF4B5563),
                              ),
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: remPct / 100.0,
                                minHeight: 7,
                                backgroundColor:
                                    Colors.grey.withValues(alpha: 0.2),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  remPct < 15
                                      ? AppColors.error
                                      : AppColors.success,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            _buildCostRow(
                              'Chat rápido con KAI',
                              'Incluido',
                              true,
                              isDark: isDark,
                              cardBg: cardBg,
                              cardBorder: cardBorder,
                            ),
                            _buildCostRow(
                              'Ejercicios visuales oficiales',
                              policy.officialDynamicBasePercent != null
                                  ? 'Incluido'
                                  : '$freeDemosUsed/3 gratis',
                              true,
                              detail: policy.officialDynamicBasePercent != null
                                  ? 'Aprox. ${fmtPct(policy.officialDynamicBasePercent!)} de energía por clase'
                                  : '3 pruebas semanales gratuitas incluidas',
                              isDark: isDark,
                              cardBg: cardBg,
                              cardBorder: cardBorder,
                            ),
                            _buildCostRow(
                              'Pizarra visual interactiva',
                              policy.canUseCanvas ? 'Activada' : 'Plan Básico+',
                              policy.canUseCanvas,
                              detail: policy.canUseCanvas
                                  ? null
                                  : 'Disponible desde Plan Básico (19 Bs)',
                              isDark: isDark,
                              cardBg: cardBg,
                              cardBorder: cardBorder,
                            ),
                            _buildCostRow(
                              'Accesos directos en chat',
                              policy.canUseChatShortcuts
                                  ? 'Activados'
                                  : 'Planes de pago',
                              policy.canUseChatShortcuts,
                              detail: policy.canUseChatShortcuts
                                  ? 'Ir a simulacros y módulos con 1 clic'
                                  : 'Redirección directa a simulacros y módulos',
                              isDark: isDark,
                              cardBg: cardBg,
                              cardBorder: cardBorder,
                            ),
                            _buildCostRow(
                              'Análisis profundo con KAI',
                              policy.canUseAdvancedModel
                                  ? 'Activado'
                                  : 'Completo / VIP',
                              policy.canUseAdvancedModel,
                              detail: policy.canUseAdvancedModel
                                  ? null
                                  : 'Incluido en Plan Completo y Tutor Premium',
                              isDark: isDark,
                              cardBg: cardBg,
                              cardBorder: cardBorder,
                            ),
                            _buildCostRow(
                              'Seguimiento y KAI adaptable',
                              policy.canUseAdvancedModel
                                  ? 'Avanzado'
                                  : 'Básico',
                              true,
                              detail: policy.canUseAdvancedModel
                                  ? 'Fortalezas, debilidades y retos a medida'
                                  : 'Seguimiento básico de tu progreso',
                              isDark: isDark,
                              cardBg: cardBg,
                              cardBorder: cardBorder,
                            ),
                            _buildCostRow(
                              'Historial guardado por materia',
                              policy.canUseChatHistory
                                  ? 'Incluido'
                                  : 'Completo / VIP',
                              policy.canUseChatHistory,
                              detail: policy.canUseChatHistory
                                  ? 'Tus conversaciones se guardan automáticamente'
                                  : 'Incluido en Plan Completo y Tutor Premium',
                              isDark: isDark,
                              cardBg: cardBg,
                              cardBorder: cardBorder,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Los saludos, guías rápidas y repasos guardados no consumen tu energía.',
                              style: TextStyle(
                                fontSize: 11.5,
                                height: 1.35,
                                color: mutedText,
                              ),
                            ),
                            if (auth.accessTier != AccessTier.tutorVip) ...[
                              const SizedBox(height: 12),
                              Divider(height: 1, color: cardBorder),
                              const SizedBox(height: 10),
                              Text(
                                'Si quieres estudiar más rápido con KAI:',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              if (auth.accessTier == AccessTier.free)
                                _buildMobilePlanTile(
                                  planName: 'Plan Básico',
                                  priceBadge: '19 Bs / mes',
                                  benefitsLine:
                                      'Recarga c/3 días · Pizarra visual · Accesos directos',
                                  isDark: isDark,
                                  cardBg: cardBg,
                                  cardBorder: cardBorder,
                                ),
                              if (auth.accessTier == AccessTier.free ||
                                  auth.accessTier == AccessTier.mensual20Bs)
                                _buildMobilePlanTile(
                                  planName: 'Plan Completo',
                                  priceBadge: '50 Bs / mes',
                                  benefitsLine:
                                      'Recarga diaria · KAI adaptable + Profundo · Historial',
                                  isDark: isDark,
                                  cardBg: cardBg,
                                  cardBorder: cardBorder,
                                ),
                              _buildMobilePlanTile(
                                planName: 'Plan Tutor Premium',
                                priceBadge: '100 Bs / mes',
                                benefitsLine:
                                    'Recarga diaria · Máxima energía + Mentor IA total',
                                isDark: isDark,
                                cardBg: cardBg,
                                cardBorder: cardBorder,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    // Barra inferior fija (siempre accesible con el pulgar)
                    Container(
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
                      decoration: BoxDecoration(
                        border: Border(top: BorderSide(color: cardBorder)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text(
                                'Entendido',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          if (auth.accessTier != AccessTier.tutorVip) ...[
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  Navigator.of(ctx).pop();
                                  CoinShopSheet.show(context);
                                },
                                icon:
                                    const Icon(LucideIcons.sparkles, size: 15),
                                label: Text(
                                  reason == 'quota_exceeded'
                                      ? 'Ver planes'
                                      : 'Ver beneficios',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCostRow(
    String label,
    String statusBadge,
    bool enabled, {
    String? detail,
    required bool isDark,
    required Color cardBg,
    required Color cardBorder,
  }) {
    final badgeColor = enabled ? AppColors.primary : Colors.grey;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                enabled ? LucideIcons.circleCheck : LucideIcons.lock,
                size: 15,
                color: enabled ? AppColors.success : Colors.grey,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: enabled
                        ? (isDark ? Colors.white : const Color(0xFF0F172A))
                        : Colors.grey,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: isDark ? 0.18 : 0.10),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  statusBadge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
          if (detail != null && detail.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 23),
              child: _AutoSlidingMarqueeText(
                text: detail,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: enabled
                      ? (isDark ? Colors.white70 : const Color(0xFF475569))
                      : Colors.grey,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMobilePlanTile({
    required String planName,
    required String priceBadge,
    required String benefitsLine,
    required bool isDark,
    required Color cardBg,
    required Color cardBorder,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons.circleCheck,
                size: 15,
                color: AppColors.success,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  planName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: isDark ? 0.20 : 0.10),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  priceBadge,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.only(left: 23),
            child: _AutoSlidingMarqueeText(
              text: benefitsLine,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? const Color(0xFF7CE8FF)
                    : AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final policy = AiPlanQuotaPolicy.forTier(auth.accessTier);

    _syncAuthQuotaSafely(auth.aiUsagePercentToday);

    final questionContext = EsfmTutorCanvasScreen.buildQuestionContext(
      widget.question,
      widget.selectedOption,
      revealAnswer: widget.revealAnswer,
    );
    final initialPrompt = widget.autoExplainWrongAnswer
        ? EsfmTutorCanvasScreen.buildQuestionPrompt(
            widget.question,
            widget.selectedOption,
          )
        : null;
    final initialSpecialty =
        EsfmTutorCanvasScreen.mapQuestionToSpecialty(widget.question);

    final officialId = widget.question != null
        ? OfficialDynamicService.normalizePreguntaId(widget.question!.id)
        : null;
    final hasFreshOfficialQuestion =
        officialId != null && !_servedOfficialDynamicIds.contains(officialId);
    final canUseCanvasForScreen = policy.canUseCanvas ||
        (auth.accessTier == AccessTier.free && hasFreshOfficialQuestion);

    return ChatTutorScreen(
      title: 'KAI · Kamui IA',
      allowApiConfigDialog: false,
      showBackButton: true,
      initialSpecialty: initialSpecialty,
      activeQuestionContext: questionContext,
      autoSelectedSpecialty: widget.question != null,
      initialPrompt: initialPrompt,
      autoSendInitialPrompt:
          widget.autoExplainWrongAnswer && initialPrompt != null,
      startWithCanvasMode:
          policy.canUseCanvas && widget.autoExplainWrongAnswer,
      canUseCanvas: canUseCanvasForScreen,
      canUseAdvancedModel: policy.canUseAdvancedModel,
      canSaveChatHistory: policy.canUseChatHistory,
      canUseChatShortcuts: policy.canUseChatShortcuts,
      showPerformanceQuickAction: true,
      onDirectShortcutIntent: _handleDirectShortcutIntent,
      onEnrichAssistantMessage: _enrichAssistantMessage,
      onActionShortcutTap: _handleActionShortcutTap,
      maxMemoryTurns: policy.maxMemoryTurns,
      showUpgradeButton: auth.accessTier != AccessTier.tutorVip,
      onOpenPlans: () => CoinShopSheet.show(context),
      planLabel: policy.planNameWithPrice,
      cycleBadgeLabel: policy.cycleBadgeLabel,
      onTryConsumeFreeCanvasDemo: auth.accessTier == AccessTier.free
          ? AiPlanQuotaPolicy.tryConsumeFreeWeeklyCanvasDemo
          : null,
      usedPercentListenable: _usedPercentNotifier,
      costPercentResolver: (isCanvas, isAdvanced) => policy.costPercentFor(
        isCanvas: isCanvas,
        isAdvanced: isAdvanced,
      ),
      onUpgradeRequested: _showQuotaOrUpgradeSheet,
      initialConfig: AiConfig(
        provider: AiProvider.proxy,
        model: 'gemini-3.5-flash-lite',
        qualityTier: 'basic',
        customTransport: _callGeminiRouterProxy,
      ),
    );
  }
}

/// Texto de una sola línea optimizado para pantallas móviles estrechas:
/// permite desplazamiento horizontal táctil y se desliza suavemente en vaivén
/// cuando el contenido supera el ancho disponible, evitando cortes y saturación.
class _AutoSlidingMarqueeText extends StatefulWidget {
  final String text;
  final TextStyle? style;

  const _AutoSlidingMarqueeText({
    required this.text,
    this.style,
  });

  @override
  State<_AutoSlidingMarqueeText> createState() =>
      _AutoSlidingMarqueeTextState();
}

class _AutoSlidingMarqueeTextState extends State<_AutoSlidingMarqueeText> {
  final ScrollController _controller = ScrollController();
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    final isTestEnv = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('TestWidgetsFlutterBinding');
    if (!isTestEnv) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _runMarqueeLoop());
    }
  }

  Future<void> _runMarqueeLoop() async {
    while (!_disposed && mounted) {
      await Future<void>.delayed(const Duration(milliseconds: 1600));
      if (_disposed || !mounted || !_controller.hasClients) return;
      final maxExtent = _controller.position.maxScrollExtent;
      if (maxExtent <= 4) return;
      final durationMs = ((maxExtent / 28.0) * 1000).round().clamp(1400, 6500);
      try {
        await _controller.animateTo(
          maxExtent,
          duration: Duration(milliseconds: durationMs),
          curve: Curves.easeInOut,
        );
      } catch (_) {
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 1400));
      if (_disposed || !mounted || !_controller.hasClients) return;
      try {
        await _controller.animateTo(
          0.0,
          duration: Duration(milliseconds: (durationMs * 0.65).round()),
          curve: Curves.easeInOut,
        );
      } catch (_) {
        return;
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      controller: _controller,
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Text(
        widget.text,
        maxLines: 1,
        softWrap: false,
        style: widget.style,
      ),
    );
  }
}
