import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lienzo_ia/lienzo_ia.dart' show parseMarkdownBoldSpans;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/services/feedback_service.dart';
import '../../core/theme/app_colors.dart';
import '../auth/auth_provider.dart';
import '../auth/phone_verification_dialog.dart';
import '../quiz/quiz_models.dart';
import 'ai_plan_quota_policy.dart';
import 'esfm_tutor_canvas_screen.dart';
import 'gemini_tutor_service.dart';
import 'kai_player_context_builder.dart';
import 'tutor_companion_controller.dart';
import 'tutor_diagnosis_engine.dart';
import 'tutor_mascot_widget.dart';
import 'tutor_voice_service.dart';

class _ChatBubbleItem {
  final bool isUser;
  final String text;
  final bool fromAi;
  final String? badge;

  const _ChatBubbleItem({
    required this.isUser,
    required this.text,
    this.fromAi = false,
    this.badge,
  });
}

/// Hoja interactiva del Tutor IA (Gemini) con Profe Búho / Profe Búha.
/// - Genera mini-solucionarios paso a paso cuando el postulante falla una pregunta.
/// - Responde dudas libres usando el progreso real del postulante.
/// - Respeta estrictamente el límite diario de preguntas IA y el Plan Tutor Premium.
class TutorAiChatSheet extends StatefulWidget {
  final QuestionModel? question;
  final String? selectedOption;
  final bool autoExplainWrongAnswer;

  const TutorAiChatSheet({
    super.key,
    this.question,
    this.selectedOption,
    this.autoExplainWrongAnswer = false,
  });

  /// Abre el Tutor IA fusionado con **Lienzo IA** (`EsfmTutorCanvasScreen`) para todos los planes:
  /// - Gratuito: 5 textos/día (20% c/u), sin Lienzo IA (sí Demos locales 0%).
  /// - Entrada (19 Bs): textos + Lienzo básico.
  /// - Plan 50 Bs / 100 Bs: textos + Lienzo básico y modelos IA Potentes.
  static Future<void> show(
    BuildContext context, {
    QuestionModel? question,
    String? selectedOption,
    bool autoExplainWrongAnswer = false,
    bool revealAnswer = true,
  }) async {
    await EsfmTutorCanvasScreen.open(
      context,
      question: question,
      selectedOption: selectedOption,
      autoExplainWrongAnswer: autoExplainWrongAnswer,
      revealAnswer: revealAnswer,
    );
  }

  @override
  State<TutorAiChatSheet> createState() => _TutorAiChatSheetState();
}

class _TutorAiChatSheetState extends State<TutorAiChatSheet> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<_ChatBubbleItem> _messages = [];
  AiDailyQuota? _quota;
  TutorDiagnosisReport? _diagnosis;
  bool _isThinking = false;
  TutorMascotState _mascotState = TutorMascotState.saludando;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    TutorVoiceService.stop();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final auth = context.read<AuthProvider>();
    final quota = AiDailyQuota(
      usedToday: auth.aiQueriesUsedToday,
      dailyLimit: auth.dailyAiLimit,
      dateKey: '',
    );
    final diagnosis = await TutorDiagnosisEngine.generateFullReport();
    if (!mounted) return;

    final persona = context.read<TutorCompanionController>().persona;
    setState(() {
      _quota = quota;
      _diagnosis = diagnosis;
    });

    if (widget.autoExplainWrongAnswer &&
        widget.question != null &&
        widget.selectedOption != null) {
      await _runWrongAnswerExplanation();
    } else {
      final intro = widget.question != null
          ? '¡Hola! Soy ${persona.displayName}. Veo que estás revisando una pregunta de ${widget.question!.componente}. ¿Quieres que te arme un mini-solucionario paso a paso o te explique un truco para recordarla?'
          : '¡Hola! Soy ${persona.displayName}. Tengo a la mano tu diagnóstico ESFM (precisión ${diagnosis.overallAccuracy.toStringAsFixed(0)}%, meta de ${diagnosis.dailyPlan.dailyQuestionGoal} preguntas hoy). ¿En qué te ayudo ahora?';
      setState(() {
        _messages.add(_ChatBubbleItem(
          isUser: false,
          text: intro,
          badge: persona.displayName,
        ));
      });
    }
  }

  Future<void> _runWrongAnswerExplanation() async {
    final q = widget.question;
    final selected = widget.selectedOption;
    if (q == null || selected == null) return;

    final auth = context.read<AuthProvider>();
    final persona = context.read<TutorCompanionController>().persona;

    setState(() {
      _isThinking = true;
      _mascotState = TutorMascotState.pensando;
      _messages.add(_ChatBubbleItem(
        isUser: true,
        text:
            'Marqué la opción $selected en "${q.componente}". ¿Me explicas por qué la correcta es ${q.respuestaCorrecta}?',
      ));
    });
    _scrollToBottom();

    final resp = await GeminiTutorService.explainWrongAnswer(
      question: q,
      selectedOption: selected,
      persona: persona,
      studentName: auth.user?.name ?? 'Postulante ESFM',
      weakestArea: _diagnosis?.weakestArea?.areaName,
      overallAccuracy: _diagnosis?.overallAccuracy,
    );

    if (!mounted) return;
    setState(() {
      _isThinking = false;
      _quota = resp.quota;
      _mascotState =
          resp.fromAi ? TutorMascotState.feliz : TutorMascotState.pensando;
      _messages.add(_ChatBubbleItem(
        isUser: false,
        text: resp.text,
        fromAi: resp.fromAi,
        badge: resp.fromAi ? 'Tutor Personal • ${persona.displayName}' : 'Modo Offline',
      ));
    });
    _scrollToBottom();

    // En planes Gratuito y Básico se permite auto-narración con TTS nativo ($0).
    // En planes Completo y Tutor Premium la voz HD (Chirp 3) es estrictamente bajo demanda
    // al pulsar "Escuchar HD" para proteger el presupuesto en USD.
    final voicePolicy = AiPlanQuotaPolicy.forTier(auth.accessTier);
    if (TutorVoiceService.isVoiceEnabled && !voicePolicy.hasHdVoice) {
      TutorVoiceService.speak(resp.text);
    }
  }

  /// Responde chips de diagnóstico 100% locales sin consumir tokens IA ni cuota diaria.
  String? _tryBuildLocalDiagnosticAnswer(String text) {
    if (widget.question != null || _diagnosis == null) return null;
    final d = _diagnosis!;
    final lower = text.toLowerCase();
    if (lower.contains('en qué área debo enfocarme') ||
        lower.contains('en que area debo enfocarme')) {
      final weak = d.weakestArea;
      if (weak != null) {
        return 'Según tu diagnóstico real, tu prioridad hoy es **${weak.areaName}** (precisión actual: ${weak.accuracyPercentage.toStringAsFixed(0)}%). '
            'Tienes ${d.pendingErrorsCount} errores pendientes por repasar y tu meta recomendada es de ${d.dailyPlan.dailyQuestionGoal} preguntas hoy.';
      }
      return 'Tu precisión global es de ${d.overallAccuracy.toStringAsFixed(0)}%. Enfócate hoy en ${d.dailyPlan.focusArea} con una meta de ${d.dailyPlan.dailyQuestionGoal} preguntas.';
    }
    if (lower.contains('mini-plan de estudio de 30 minutos')) {
      final focus = d.weakestArea?.areaName ?? d.dailyPlan.focusArea;
      return 'Mini-plan de 30 minutos:\n'
          '1) 10 min: Repasa tus errores pendientes (${d.pendingErrorsCount} guardados).\n'
          '2) 15 min: Practica ${(d.dailyPlan.dailyQuestionGoal / 2).ceil().clamp(8, 20)} preguntas de $focus leyendo el sustento oficial.\n'
          '3) 5 min: Cierra con flashcards rápidas de los conceptos que más fallaste.';
    }
    return null;
  }

  Future<void> _sendPrompt(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || _isThinking) return;

    _inputController.clear();
    FeedbackService.optionTap();

    final auth = context.read<AuthProvider>();
    final persona = context.read<TutorCompanionController>().persona;

    // Resolver consultas de diagnóstico puramente locales con 0 tokens IA
    final localAnswer = _tryBuildLocalDiagnosticAnswer(text);
    if (localAnswer != null) {
      setState(() {
        _mascotState = TutorMascotState.asintiendo;
        _messages.add(_ChatBubbleItem(isUser: true, text: text));
        _messages.add(_ChatBubbleItem(
          isUser: false,
          text: localAnswer,
          fromAi: false,
          badge: 'Diagnóstico Local • Sin gastar cuota',
        ));
      });
      _scrollToBottom();
      if (TutorVoiceService.isVoiceEnabled) {
        TutorVoiceService.speak(localAnswer);
      }
      return;
    }

    // Validación anti-abuso de cuota gratuita de IA antes de enviar petición
    final abuseCheck = await auth.validateAiAccessBeforeRequest();
    if (!mounted) return;
    if (!abuseCheck.allowed) {
      if (abuseCheck.requiresPhoneVerification) {
        final verified = await PhoneVerificationDialog.show(
          context,
          deviceId: abuseCheck.deviceId,
        );
        if (!mounted) return;
        if (!verified) {
          setState(() {
            _mascotState = TutorMascotState.dudando;
            _messages.add(_ChatBubbleItem(
              isUser: false,
              text: abuseCheck.message ??
                  'Verifica tu número de celular para elegir esta como tu cuenta oficial y continuar usando la IA gratuita.',
              fromAi: false,
              badge: 'Verificación requerida',
            ));
          });
          _scrollToBottom();
          return;
        }
      } else {
        setState(() {
          _mascotState = TutorMascotState.dudando;
          _messages.add(_ChatBubbleItem(
            isUser: false,
            text: abuseCheck.message ??
                'Esta cuenta secundaria tiene la cuota gratuita de IA restringida en este dispositivo.',
            fromAi: false,
            badge: 'Cuenta restringida',
          ));
        });
        _scrollToBottom();
        return;
      }
    }

    setState(() {
      _isThinking = true;
      _mascotState = TutorMascotState.pensando;
      _messages.add(_ChatBubbleItem(isUser: true, text: text));
    });
    _scrollToBottom();

    final playerContext = await KaiPlayerContextBuilder.loadAndBuild(
      user: auth.user,
    );

    final resp = await GeminiTutorService.askTutor(
      userMessage: text,
      persona: persona,
      studentName: auth.user?.name ?? 'Postulante ESFM',
      activeQuestion: widget.question,
      selectedOption: widget.selectedOption,
      diagnosis: _diagnosis,
      playerContextBlock: playerContext,
    );

    if (!mounted) return;
    setState(() {
      _isThinking = false;
      _quota = resp.quota;
      _mascotState = resp.isQuotaExceeded
          ? TutorMascotState.dudando
          : (resp.fromAi ? TutorMascotState.asintiendo : TutorMascotState.neutral);
      _messages.add(_ChatBubbleItem(
        isUser: false,
        text: resp.text,
        fromAi: resp.fromAi,
        badge: resp.fromAi
            ? 'Tutor Personal • ${persona.displayName}'
            : (resp.isQuotaExceeded ? 'Límite diario alcanzado' : 'Guía Offline'),
      ));
    });
    _scrollToBottom();

    // En planes Gratuito y Básico se permite auto-narración con TTS nativo ($0).
    // En planes Completo y Tutor Premium la voz HD (Chirp 3) es estrictamente bajo demanda
    // al pulsar "Escuchar HD" para proteger el presupuesto en USD.
    final voicePolicy = AiPlanQuotaPolicy.forTier(auth.accessTier);
    if (TutorVoiceService.isVoiceEnabled && !voicePolicy.hasHdVoice) {
      TutorVoiceService.speak(resp.text);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final companion = context.watch<TutorCompanionController>();
    final persona = companion.persona;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final quickChips = widget.question != null
        ? [
            'Explícamelo más fácil paso a paso',
            'Dame un truco para recordarlo en el examen',
            '¿Por qué las otras opciones son incorrectas?',
          ]
        : [
            '¿Cuáles son mis debilidades y fortalezas?',
            'Hazme una pregunta de mi área más débil',
            'Dame consejos según mi rendimiento',
          ];

    return Container(
      margin: EdgeInsets.only(bottom: bottomInset),
      height: MediaQuery.of(context).size.height * 0.84,
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.32),
            blurRadius: 28,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header oscuro con Búho/Búha + Cuota diaria Gemini
          Container(
            padding: const EdgeInsets.fromLTRB(18, 12, 12, 14),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF17203A), Color(0xFF2B1E5C)],
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
            ),
            child: Column(
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    TutorMascotWidget(
                      state: _mascotState,
                      persona: persona,
                      size: 56,
                      showSpeechBubble: false,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  '${persona.displayName} • Tutor',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.coinGold.withOpacity(0.22),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Consultas ${_quota?.usedToday ?? 0}/${_quota?.dailyLimit ?? GeminiTutorService.defaultDailyQuestionLimit} hoy',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.coinGold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Requiere internet • ${persona.voiceLabel} del dispositivo',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white.withOpacity(0.72),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Activar o silenciar voz',
                      icon: Icon(
                        TutorVoiceService.isVoiceEnabled
                            ? LucideIcons.volume2
                            : LucideIcons.volumeX,
                        color: Colors.white70,
                        size: 19,
                      ),
                      onPressed: () async {
                        await TutorVoiceService.toggleVoice();
                        if (mounted) setState(() {});
                      },
                    ),
                    IconButton(
                      icon: const Icon(
                        LucideIcons.x,
                        color: Colors.white70,
                        size: 20,
                      ),
                      onPressed: () {
                        TutorVoiceService.stop();
                        Navigator.of(context).pop();
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Historial de mensajes / solucionarios
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              itemCount: _messages.length + (_isThinking ? 1 : 0),
              itemBuilder: (ctx, idx) {
                if (_isThinking && idx == _messages.length) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.surfaceElevatedDark
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.coinGold,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '${persona.displayName} está preparando tu explicación...',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? Colors.white70
                                  : AppColors.riveBgNavy,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final item = _messages[idx];
                return Align(
                  alignment:
                      item.isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.84,
                    ),
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: item.isUser
                          ? AppColors.primary
                          : (isDark
                              ? AppColors.surfaceElevatedDark
                              : const Color(0xFFF8FAFC)),
                      borderRadius: BorderRadius.circular(20),
                      border: item.isUser
                          ? null
                          : Border.all(
                              color: item.fromAi
                                  ? AppColors.coinGold.withOpacity(0.45)
                                  : (isDark
                                      ? AppColors.borderDark
                                      : AppColors.borderLight),
                            ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!item.isUser && item.badge != null) ...[
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                item.fromAi
                                    ? LucideIcons.sparkles
                                    : LucideIcons.bookOpen,
                                size: 12,
                                color: item.fromAi
                                    ? AppColors.coinGold
                                    : AppColors.primary,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                item.badge!,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: item.fromAi
                                      ? AppColors.coinGold
                                      : AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 8),
                              InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () {
                                  final tier =
                                      context.read<AuthProvider>().accessTier;
                                  TutorVoiceService.speakLiveAiOnDemand(
                                    text: item.text,
                                    tier: tier,
                                    readingId: 'chat_${item.hashCode}',
                                  );
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        LucideIcons.volume2,
                                        size: 13,
                                        color: AppColors.success,
                                      ),
                                      const SizedBox(width: 4),
                                      const Text(
                                        'Escuchar',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.success,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                        ],
                        Text.rich(
                          TextSpan(
                            children: parseMarkdownBoldSpans(
                              item.text,
                              TextStyle(
                                fontSize: 13.5,
                                height: 1.48,
                                color: item.isUser
                                    ? Colors.white
                                    : (isDark
                                        ? AppColors.textPrimaryDark
                                        : AppColors.textPrimaryLight),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Chips de sugerencia rápida
          SizedBox(
            height: 40,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: quickChips.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (ctx, idx) => ActionChip(
                onPressed: _isThinking ? null : () => _sendPrompt(quickChips[idx]),
                label: Text(
                  quickChips[idx],
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : AppColors.riveBgNavy,
                  ),
                ),
                backgroundColor: isDark
                    ? AppColors.surfaceElevatedDark
                    : const Color(0xFFEEF2FF),
                side: BorderSide(color: AppColors.primary.withOpacity(0.3)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),

          // Campo de entrada de preguntas
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputController,
                    maxLength: 350,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _sendPrompt,
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: 'Pregúntale a ${persona.displayName}...',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 48,
                  width: 48,
                  child: ElevatedButton(
                    onPressed: _isThinking
                        ? null
                        : () => _sendPrompt(_inputController.text),
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      backgroundColor: AppColors.coinGold,
                      foregroundColor: AppColors.riveBgNavy,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Icon(LucideIcons.send, size: 19),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
