import 'dart:async';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:uuid/uuid.dart';
import '../../../canvas_engine/models/ai_response_model.dart';
import '../../../canvas_engine/services/canvas_narration_service.dart';
import '../../../canvas_engine/services/canvas_playback_settings.dart';
import '../../../canvas_engine/services/canvas_sfx_service.dart';
import '../../../canvas_engine/services/user_avatar_preference_service.dart';
import '../../../canvas_engine/widgets/ai_rich_message_view.dart';
import '../../../core/services/ai_chat_service.dart';
import '../../../core/services/canvas_intent_detector.dart';
import '../../../core/services/chat_history_service.dart';

/// Chat Tutor conversacional ultraligero estilo Gemini con **Lienzo IA** bajo
/// demanda:
/// - **Texto plano por defecto** (bajo consumo de tokens y respuesta instantánea).
/// - **Lienzo / Tarjetas Dinámicas** activables por botón o palabras clave,
///   compartiendo el mismo límite de escenas/videos.
/// - **Memoria de las últimas 3 respuestas** por chat y persistencia local de
///   conversaciones guardadas.
/// - **Renderizado fluido en `ListView.builder`** optimizado para equipos de gama baja.
class ChatTutorScreen extends StatefulWidget {
  /// Configuración inicial de IA (si se omite, se lee de `.env` o usa Modo Demo).
  final AiConfig? initialConfig;

  /// Especialidad ESFM inicial al abrir el tutor.
  final EsfmSpecialty initialSpecialty;

  /// Pregunta o tema inicial opcional (útil al abrir desde un simulacro).
  final String? initialPrompt;

  /// Si es `true` y [initialPrompt] no está vacío, se envía automáticamente al abrir.
  final bool autoSendInitialPrompt;

  /// Si es `true`, activa el modo Lienzo / Dinámica desde el inicio.
  final bool startWithCanvasMode;

  /// Muestra un botón de regreso en el AppBar. Si es `null`, se detecta
  /// automáticamente con `Navigator.canPop(context)`.
  final bool? showBackButton;

  /// Permite abrir el diálogo manual de API Key (pon `false` en producción
  /// para que los estudiantes no modifiquen la clave).
  final bool allowApiConfigDialog;

  /// Título mostrado en la barra superior.
  final String title;

  /// Si `false`, el usuario (ej. Plan Gratuito) solo puede usar Texto Plano y Demos locales.
  final bool canUseCanvas;

  /// Si `true`, el usuario (Planes 50 Bs / 100 Bs) puede alternar a modelos IA Potentes.
  final bool canUseAdvancedModel;

  /// Si `true`, guarda y restaura el historial persistente de chats por materia
  /// (habilitado en Planes 50 Bs y 100 Bs).
  final bool canSaveChatHistory;

  /// Cantidad máxima de intercambios previos (user+model) que se envían como memoria.
  /// - Plan Gratuito: 1 intercambio previo (= 2 mensajes anteriores).
  /// - Planes de pago: 3 intercambios previos (= 6 mensajes anteriores).
  final int maxMemoryTurns;

  /// Contexto estructurado de la pregunta activa (cuando se abre desde simulacro/práctica).
  final ChatQuestionContext? activeQuestionContext;

  /// Indica si la especialidad fue seleccionada automáticamente por la pregunta activa.
  final bool autoSelectedSpecialty;

  /// Muestra un botón compacto "Ampliar" en la barra superior para ver los planes
  /// en cualquier momento sin esperar a quedarse sin energía/tokens.
  final bool showUpgradeButton;

  /// Callback opcional al tocar el botón compacto de ampliar plan.
  final VoidCallback? onOpenPlans;

  /// Nombre visible del plan actual (ej. "Plan Gratuito (0 Bs)", "Plan Entrada (19 Bs / mes)").
  final String? planLabel;

  /// Etiqueta corta del ciclo de recarga mostrada en el badge de energía ('semanal', 'cada 3 días', 'hoy').
  final String cycleBadgeLabel;

  /// Callback para consumir 1 de las 3 demos pregrabadas semanales de Lienzo en plan Gratuito (0% energía).
  final Future<bool> Function()? onTryConsumeFreeCanvasDemo;

  /// Porcentaje del ciclo ya consumido (0.0 a 100.0). Si se provee, muestra la barra de energía IA.
  final ValueListenable<double>? usedPercentListenable;

  /// Devuelve el costo en porcentaje para la combinación actual (`isCanvas`, `isAdvanced`).
  final double Function(bool isCanvas, bool isAdvanced)? costPercentResolver;

  /// Callback disparado cuando el usuario intenta usar una función bloqueada o se queda sin energía.
  final void Function(String reason)? onUpgradeRequested;

  /// Si `true` (planes de pago), los accesos directos del chat a simulacros y
  /// módulos dinámicos están habilitados con un clic.
  final bool canUseChatShortcuts;

  /// Muestra la opción rápida "Mi rendimiento" dentro del chat.
  final bool showPerformanceQuickAction;

  /// Permite resolver instantáneamente solicitudes directas de navegación
  /// ("quiero ingresar al módulo X", "llévame a simulacros") con un mensaje
  /// de KAI y botones de acceso directo (o aviso de plan de pago).
  final Future<AiRichMessage?> Function(String userPrompt)?
      onDirectShortcutIntent;

  /// Permite enriquecer cualquier respuesta de KAI (limpiar tags de acción y
  /// adjuntar botones de acceso directo dinámicos a simulacros/módulos).
  final Future<AiRichMessage> Function(
    String userPrompt,
    AiRichMessage aiReply,
  )? onEnrichAssistantMessage;

  /// Callback al tocar un botón de acceso directo dentro de una burbuja de KAI.
  final void Function(ChatActionShortcut action)? onActionShortcutTap;

  const ChatTutorScreen({
    super.key,
    this.initialConfig,
    this.initialSpecialty = EsfmSpecialty.general,
    this.initialPrompt,
    this.autoSendInitialPrompt = true,
    this.startWithCanvasMode = false,
    this.showBackButton,
    this.allowApiConfigDialog = true,
    this.title = 'KAI · Kamui IA',
    this.canUseCanvas = true,
    this.canUseAdvancedModel = false,
    this.canSaveChatHistory = true,
    this.maxMemoryTurns = AiChatService.maxMemoryTurns,
    this.activeQuestionContext,
    this.autoSelectedSpecialty = false,
    this.showUpgradeButton = false,
    this.onOpenPlans,
    this.planLabel,
    this.cycleBadgeLabel = 'hoy',
    this.onTryConsumeFreeCanvasDemo,
    this.usedPercentListenable,
    this.costPercentResolver,
    this.onUpgradeRequested,
    this.canUseChatShortcuts = false,
    this.showPerformanceQuickAction = true,
    this.onDirectShortcutIntent,
    this.onEnrichAssistantMessage,
    this.onActionShortcutTap,
  });

  static const String performanceCheckChipLabel = 'Mi rendimiento';
  static const String performanceCheckPrompt =
      'Consulta mi rendimiento actual con todos mis datos y dime si estoy mejorando, estancado o bajando, qué áreas debo reforzar y qué me recomiendas hacer ahora.';

  static const String aiDisclaimerText =
      'La IA puede cometer errores. Verifica la información importante.';

  /// Devuelve `true` cuando el mensaje en [index] es una respuesta completada de
  /// la IA cuyo índice acumulado dentro de la conversación es múltiplo de 8
  /// (8, 16, 24, ...), ignorando mensajes del usuario y respuestas aún en curso.
  static bool shouldShowAiDisclaimerAt({
    required List<AiRichMessage> messages,
    required int index,
    bool isGenerating = false,
  }) {
    if (index < 0 || index >= messages.length) return false;
    if (messages[index].isUser) return false;
    if (isGenerating && index == messages.length - 1) return false;

    int assistantCount = 0;
    for (int i = 0; i <= index; i++) {
      if (!messages[i].isUser) {
        assistantCount++;
      }
    }
    return assistantCount > 0 && assistantCount % 8 == 0;
  }

  @override
  State<ChatTutorScreen> createState() => _ChatTutorScreenState();
}

class _ChatTutorScreenState extends State<ChatTutorScreen> {
  final AiChatService _aiService = AiChatService();
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final Uuid _uuid = const Uuid();

  final List<AiRichMessage> _messages = [];
  List<ChatSession> _savedSessions = [];
  late String _currentSessionId;
  late DateTime _currentSessionCreatedAt;

  late AiConfig _aiConfig;
  EsfmSpecialty _selectedSpecialty = EsfmSpecialty.general;
  EsfmSpecialty? _historyFilterSpecialty;
  ChatQuestionContext? _activeQuestion;
  bool _isAutoConfiguredSpecialty = false;
  String? _activeModel;
  bool _isTyping = false;
  bool _canvasModeManual = false;
  bool _autoCanvasDetected = false;
  bool _useAdvancedModel = false;
  bool _showSpecialtyBar = false;
  bool _showComposerOptions = false;

  static const List<({String title, String subtitle, String prompt})>
      _liveDemoCatalog = [
    (
      title: 'Química • Laboratorio (5 escenas)',
      subtitle: 'Matraz, moléculas, barras, balanza y fórmulas exactas',
      prompt: 'Química: dilución en laboratorio (5 escenas)',
    ),
    (
      title: 'Historia de Bolivia (5 escenas)',
      subtitle: 'Línea de tiempo viva con personajes e íconos históricos',
      prompt: 'Historia de Bolivia: hitos clave (5 escenas)',
    ),
    (
      title: 'Lógica • La fila de Juan',
      subtitle: 'Personajes variados, numeración y llaves animadas',
      prompt: 'Razonamiento lógico: la fila de Juan',
    ),
    (
      title: 'Geometría • Medidas y cotas',
      subtitle: 'Cuadrado con círculo inscrito y triángulo 90°',
      prompt: 'Geometría: cuadrado con círculo inscrito y triángulo 90°',
    ),
    (
      title: 'Conjuntos • Diagrama de Venn',
      subtitle: 'Intersecciones precisas y resumen visual',
      prompt: 'Conjuntos: Diagrama de Venn ESFM',
    ),
    (
      title: 'Cinemática • Móviles al encuentro',
      subtitle: 'Pista graduada, vehículos y vectores de velocidad',
      prompt: 'Cinemática: dos móviles al encuentro',
    ),
    (
      title: 'Pedagogía • Ley 070 MESCP',
      subtitle: 'Mapa jerárquico y 4 momentos metodológicos',
      prompt: 'Pedagogía: Ley 070 Avelino Siñani',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _aiConfig = widget.initialConfig ?? AiConfig.fromEnv();
    _selectedSpecialty = widget.initialSpecialty;
    _activeQuestion = widget.activeQuestionContext;
    _isAutoConfiguredSpecialty =
        widget.autoSelectedSpecialty || widget.activeQuestionContext != null;
    _canvasModeManual = widget.canUseCanvas && widget.startWithCanvasMode;
    // Por defecto siempre arranca en IA Básica (el usuario puede alternar a IA Potente si su plan lo permite).
    _useAdvancedModel = false;
    _currentSessionId = _uuid.v4();
    _currentSessionCreatedAt = DateTime.now();
    _inputController.addListener(_onInputChanged);
    _bootstrapChat();
  }

  Future<void> _bootstrapChat() async {
    UserAvatarPreferenceService.instance.load();
    if (widget.canSaveChatHistory) {
      await _loadSavedSessions();
      if (!mounted) return;
      // Solo restaura automáticamente un hilo previo de la materia si NO estamos
      // abriendo una pregunta concreta (evita mezclar el contexto/memoria de otra pregunta).
      if (_activeQuestion == null &&
          _selectedSpecialty != EsfmSpecialty.general &&
          _messages.isEmpty) {
        final existing = ChatHistoryService.instance
            .latestSessionForSpecialty(_selectedSpecialty.name);
        if (existing != null) {
          setState(() {
            _currentSessionId = existing.id;
            _currentSessionCreatedAt = existing.createdAt;
            _messages
              ..clear()
              ..addAll(existing.messages);
          });
          _scrollToBottom();
        }
      }
    }

    if (!mounted) return;
    final prompt = widget.initialPrompt?.trim();
    if (prompt != null && prompt.isNotEmpty) {
      if (widget.autoSendInitialPrompt) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _sendPrompt(prompt, widget.startWithCanvasMode ? true : null);
          }
        });
      } else if (_activeQuestion == null) {
        _inputController.text = prompt;
      }
    }
  }

  @override
  void didUpdateWidget(covariant ChatTutorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialConfig != null &&
        (oldWidget.initialConfig?.qualityTier !=
                widget.initialConfig?.qualityTier ||
            oldWidget.initialConfig?.model != widget.initialConfig?.model ||
            oldWidget.initialConfig?.provider !=
                widget.initialConfig?.provider)) {
      _aiConfig = widget.initialConfig!;
    }
    if (!widget.canUseCanvas && _canvasModeManual) {
      _canvasModeManual = false;
      _autoCanvasDetected = false;
    }
    if (!widget.canUseAdvancedModel && _useAdvancedModel) {
      _useAdvancedModel = false;
    }
    if (!oldWidget.canSaveChatHistory && widget.canSaveChatHistory) {
      _loadSavedSessions();
    }
  }

  void _onInputChanged() {
    final text = _inputController.text;
    final detected = widget.canUseCanvas &&
        CanvasIntentDetector.requestsVisualCanvas(text);
    final shouldCollapseSpecialty = _showSpecialtyBar && text.trim().isNotEmpty;
    final shouldCollapseOptions = _showComposerOptions && text.trim().isNotEmpty;
    if (detected != _autoCanvasDetected ||
        shouldCollapseSpecialty ||
        shouldCollapseOptions) {
      setState(() {
        _autoCanvasDetected = detected;
        if (shouldCollapseSpecialty) _showSpecialtyBar = false;
        if (shouldCollapseOptions) _showComposerOptions = false;
      });
    }
  }

  Future<void> _loadSavedSessions() async {
    if (!widget.canSaveChatHistory) return;
    final sessions = await ChatHistoryService.instance.loadSessions();
    if (!mounted) return;
    setState(() => _savedSessions = sessions);
  }

  Future<void> _persistCurrentSession() async {
    if (!widget.canSaveChatHistory || _messages.isEmpty) return;
    final session = ChatSession(
      id: _currentSessionId,
      title: ChatSession.deriveTitle(_messages),
      specialtyName: _selectedSpecialty.name,
      createdAt: _currentSessionCreatedAt,
      updatedAt: DateTime.now(),
      messages: List<AiRichMessage>.from(_messages),
    );
    await ChatHistoryService.instance.saveSession(session);
    if (!mounted) return;
    setState(() => _savedSessions = ChatHistoryService.instance.sessions);
  }

  void _startNewChat({EsfmSpecialty? specialty}) {
    CanvasNarrationService.instance.stop();
    setState(() {
      if (specialty != null) {
        _selectedSpecialty = specialty;
        _isAutoConfiguredSpecialty = false;
      }
      _messages.clear();
      _activeQuestion = null;
      _isAutoConfiguredSpecialty = false;
      _currentSessionId = _uuid.v4();
      _currentSessionCreatedAt = DateTime.now();
      _canvasModeManual = false;
      _autoCanvasDetected = false;
      _showSpecialtyBar = false;
      _showComposerOptions = false;
      _isTyping = false;
    });
  }

  void _selectSpecialty(EsfmSpecialty spec, {bool restoreHistoryIfEmpty = false}) {
    final changed = _selectedSpecialty != spec;
    if (!changed && !restoreHistoryIfEmpty) {
      if (_showSpecialtyBar) {
        setState(() => _showSpecialtyBar = false);
      }
      return;
    }
    CanvasNarrationService.instance.stop();
    setState(() {
      _selectedSpecialty = spec;
      _isAutoConfiguredSpecialty = false;
      // Ocultar automáticamente la barra de materias al elegir una
      _showSpecialtyBar = false;
      if (restoreHistoryIfEmpty &&
          widget.canSaveChatHistory &&
          _messages.isEmpty) {
        final existing =
            ChatHistoryService.instance.latestSessionForSpecialty(spec.name);
        if (existing != null) {
          _currentSessionId = existing.id;
          _currentSessionCreatedAt = existing.createdAt;
          _messages
            ..clear()
            ..addAll(existing.messages);
        }
      }
    });
    if (_messages.isNotEmpty) {
      _scrollToBottom();
    }
  }

  void _openSavedSession(ChatSession session) {
    CanvasNarrationService.instance.stop();
    setState(() {
      _currentSessionId = session.id;
      _currentSessionCreatedAt = session.createdAt;
      _selectedSpecialty = EsfmSpecialty.fromName(session.specialtyName);
      _messages
        ..clear()
        ..addAll(session.messages);
      _isTyping = false;
    });
    _scrollToBottom();
  }

  Future<void> _deleteSavedSession(String id) async {
    await ChatHistoryService.instance.deleteSession(id);
    if (!mounted) return;
    setState(() {
      _savedSessions = ChatHistoryService.instance.sessions;
      if (_currentSessionId == id) {
        _messages.clear();
        _currentSessionId = _uuid.v4();
        _currentSessionCreatedAt = DateTime.now();
      }
    });
  }

  @override
  void dispose() {
    _inputController.removeListener(_onInputChanged);
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  static final RegExp _shortGreetingRegex = RegExp(
    r'^(hola+|holi+|buenas(\s+(tardes|noches|dias|días))?|buenos\s+(dias|días)|hey+|saludos|gracias+|muchas\s+gracias|mil\s+gracias|ok+|oki+|okay|dale|listo|genial|perfecto|entendido|chau|adios|adiós|hasta\s+luego)[!.,¡¿?\s]*$',
    caseSensitive: false,
  );

  bool _isShortGreetingOrClosing(String text) {
    final clean = text.trim();
    if (clean.isEmpty || clean.length > 40) return false;
    return _shortGreetingRegex.hasMatch(clean);
  }

  Future<void> _sendPrompt([
    String? preset,
    bool? forceCanvasOverride,
    String? displayUserText,
    EsfmSpecialty? specialtyOverride,
  ]) async {
    final text = (preset ?? _inputController.text).trim();
    if (text.isEmpty || _isTyping) return;
    final visibleUserText = (displayUserText ?? text).trim();

    if (_showSpecialtyBar || _showComposerOptions) {
      setState(() {
        _showSpecialtyBar = false;
        _showComposerOptions = false;
      });
    }

    // Saludos o cierres breves: respuesta local en 1 línea a costo $0 y 0% de energía
    // Nunca activa la pizarra interactiva aunque el modo pizarra esté encendido.
    if (_isShortGreetingOrClosing(text) ||
        AiChatService.isGreetingOrChitchat(text)) {
      if (preset == null) _inputController.clear();
      final lower = text.toLowerCase();
      final reply = (lower.contains('gracias') ||
              lower.contains('ok') ||
              lower.contains('listo') ||
              lower.contains('genial') ||
              lower.contains('dale') ||
              lower.contains('chau') ||
              lower.contains('adi'))
          ? '¡Con gusto! Soy ${widget.title} (${_selectedSpecialty.label}); cuando quieras seguimos practicando.'
          : '¡Hola! Soy ${widget.title} (${_selectedSpecialty.label}). ¿Qué tema o pregunta del examen ESFM repasamos?';
      setState(() {
        _messages.add(AiRichMessage.user(visibleUserText, id: _uuid.v4()));
        _messages.add(AiRichMessage.plainAssistant(reply, id: _uuid.v4()));
      });
      _scrollToBottom();
      await _persistCurrentSession();
      return;
    }

    final requestedCanvas = forceCanvasOverride ?? _canvasModeManual;
    if (!requestedCanvas &&
        !AiChatService.isPerformanceQuery(text) &&
        widget.onDirectShortcutIntent != null) {
      final directShortcutReply = await widget.onDirectShortcutIntent!(text);
      if (!mounted) return;
      if (directShortcutReply != null) {
        if (preset == null) _inputController.clear();
        setState(() {
          _messages.add(AiRichMessage.user(visibleUserText, id: _uuid.v4()));
          _messages.add(directShortcutReply);
        });
        _scrollToBottom();
        await _persistCurrentSession();
        return;
      }
    }

    if (requestedCanvas && !widget.canUseCanvas) {
      if (widget.onTryConsumeFreeCanvasDemo != null) {
        final allowed = await widget.onTryConsumeFreeCanvasDemo!();
        if (allowed) {
          await _launchLiveDemo(
            text,
            skipFreeQuotaCheck: true,
            displayUserText: visibleUserText,
          );
          return;
        }
      }
      widget.onUpgradeRequested?.call('canvas');
      return;
    }
    final shouldForceCanvas = widget.canUseCanvas && requestedCanvas;
    final willUseCanvas = shouldForceCanvas ||
        (widget.canUseCanvas && CanvasIntentDetector.requestsVisualCanvas(text));

    // Verificación previa rápida de porcentaje diario antes de disparar la red
    final usedPct = widget.usedPercentListenable?.value ?? 0.0;
    final estimatedCost = widget.costPercentResolver?.call(
          willUseCanvas,
          _useAdvancedModel && widget.canUseAdvancedModel,
        ) ??
        0.0;
    if (widget.usedPercentListenable != null &&
        estimatedCost > 0 &&
        usedPct + estimatedCost > 100.01) {
      widget.onUpgradeRequested?.call('quota_exceeded');
      return;
    }

    final historySnapshot = List<AiRichMessage>.from(_messages);

    if (preset == null) {
      _inputController.clear();
    }

    CanvasNarrationService.instance.markUserInteraction();
    CanvasSfxService.instance.markUserInteraction();
    CanvasNarrationService.instance.stop();

    setState(() {
      _messages.add(AiRichMessage.user(visibleUserText, id: _uuid.v4()));
      _isTyping = true;
    });
    _scrollToBottom();

    final effectiveConfig = _aiConfig.provider == AiProvider.proxy
        ? _aiConfig.copyWith(
            qualityTier:
                (_useAdvancedModel && widget.canUseAdvancedModel)
                    ? 'advanced'
                    : 'basic',
          )
        : _aiConfig;

    var response = await _aiService.sendMessage(
      text,
      config: effectiveConfig,
      specialty: specialtyOverride ?? _selectedSpecialty,
      history: historySnapshot,
      forceCanvas: shouldForceCanvas,
      allowAutoCanvas: widget.canUseCanvas,
      questionContext: _activeQuestion,
      maxMemoryTurns: widget.maxMemoryTurns,
    );
    if (!mounted) return;
    if (widget.onEnrichAssistantMessage != null) {
      try {
        response = await widget.onEnrichAssistantMessage!(text, response);
      } catch (_) {}
      if (!mounted) return;
    }
    setState(() {
      _messages.add(response);
      if (_aiService.lastRespondedModel != null) {
        _activeModel = _aiService.lastRespondedModel;
      }
      _isTyping = false;
    });
    _scrollToBottom();
    await _persistCurrentSession();
  }

  /// Convierte una explicación en texto de KAI a pizarra visual preservando
  /// exactamente el ejercicio/tema explicado y deduciendo la materia correcta
  /// cuando el chat está en modo `General`.
  Future<void> _convertMessageToCanvas(
    AiRichMessage targetMsg,
    String? prevUserPrompt,
  ) async {
    if (_isTyping) return;
    final explanationText = (targetMsg.plainText ??
            targetMsg.blocks
                .where((b) => b.text != null && b.text!.trim().isNotEmpty)
                .map((b) => b.text!.trim())
                .join('\n'))
        .trim();

    if (explanationText.isEmpty) {
      if (prevUserPrompt != null && prevUserPrompt.trim().isNotEmpty) {
        await _sendPrompt(prevUserPrompt, true);
      }
      return;
    }

    final inferredSpec = _selectedSpecialty == EsfmSpecialty.general
        ? AiChatService.inferSpecialtyFromText(
            explanationText,
            contextText: prevUserPrompt,
            history: _messages,
          )
        : _selectedSpecialty;

    final compactSource = explanationText.length > 650
        ? '${explanationText.substring(0, 649)}…'
        : explanationText;

    final canvasPrompt =
        'Representa en pizarra visual paso a paso EXACTAMENTE este ejercicio y explicación anterior (mantén la misma materia "${inferredSpec.label}", los mismos datos y el mismo resultado; NO cambies de materia ni inventes otro ejercicio distinto):\n\n$compactSource';

    final displayLabel = inferredSpec != EsfmSpecialty.general
        ? 'Ver en pizarra (${inferredSpec.shortLabel})'
        : 'Ver explicación en pizarra';

    await _sendPrompt(
      canvasPrompt,
      true,
      displayLabel,
      inferredSpec,
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final target = _scrollController.position.maxScrollExtent + 240;
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _launchLiveDemo(
    String prompt, {
    bool skipFreeQuotaCheck = false,
    String? displayUserText,
  }) async {
    if (!skipFreeQuotaCheck &&
        !widget.canUseCanvas &&
        widget.onTryConsumeFreeCanvasDemo != null) {
      final allowed = await widget.onTryConsumeFreeCanvasDemo!();
      if (!allowed) {
        widget.onUpgradeRequested?.call('canvas');
        return;
      }
    }
    CanvasNarrationService.instance.markUserInteraction();
    CanvasSfxService.instance.markUserInteraction();
    CanvasNarrationService.instance.stop();
    final showcaseReply = _aiService.buildShowcaseMessage(prompt);
    setState(() {
      _messages.add(
        AiRichMessage.user(
          (displayUserText ?? prompt).trim(),
          id: _uuid.v4(),
        ),
      );
      _messages.add(showcaseReply);
    });
    _scrollToBottom();
    _persistCurrentSession();
  }

  void _openLiveDemosSheet() {
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(LucideIcons.clapperboard, color: Color(0xFF2563EB), size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Demos interactivas (0 tokens)',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Abre una presentación interactiva local para probar el lienzo y la vista de tarjetas sin consumir cuota de API.',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF4B5563)),
                  ),
                  const SizedBox(height: 12),
                  for (final item in _liveDemoCatalog)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        onTap: () {
                          Navigator.of(ctx).pop();
                          _launchLiveDemo(item.prompt);
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF9FAFB),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFE5E7EB)),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                LucideIcons.play,
                                size: 14,
                                color: Color(0xFF2563EB),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF111827),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      item.subtitle,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: Color(0xFF6B7280),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cerrar'),
            ),
          ],
        );
      },
    );
  }

  void _openModelSelectorSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final providerModels = _aiConfig.provider == AiProvider.openai
            ? AiConfig.openAiModels
            : AiConfig.geminiModels;
        final currentModelId = _activeModel ?? _aiConfig.model;

        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.78,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1D5DB),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Row(
                    children: [
                      const Icon(
                        LucideIcons.cpu,
                        color: Color(0xFF2563EB),
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Modelo de IA',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF111827),
                              ),
                            ),
                            Text(
                              _aiConfig.provider == AiProvider.openai
                                  ? 'OpenAI • ${providerModels.length} modelos'
                                  : 'Google Gemini API • ${providerModels.length} modelos',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Color(0xFFE5E7EB)),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(12),
                    children: [
                      ...providerModels.map((option) {
                        final isSelected = _aiConfig.isLiveApi &&
                            currentModelId == option.id;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFFEFF6FF)
                                : const Color(0xFFF9FAFB),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFF2563EB)
                                  : const Color(0xFFE5E7EB),
                            ),
                          ),
                          child: ListTile(
                            dense: true,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            onTap: () {
                              if (_aiConfig.apiKey.trim().isEmpty) {
                                Navigator.of(ctx).pop();
                                if (widget.allowApiConfigDialog) {
                                  _openApiConfigDialog();
                                }
                                return;
                              }
                              setState(() {
                                _aiConfig = AiConfig(
                                  provider: option.provider,
                                  apiKey: _aiConfig.apiKey,
                                  model: option.id,
                                );
                                _activeModel = option.id;
                              });
                              Navigator.of(ctx).pop();
                            },
                            title: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    option.label,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: isSelected
                                          ? const Color(0xFF1D4ED8)
                                          : const Color(0xFF111827),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (option.tag != null) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFDBEAFE),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      option.tag!,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF1D4ED8),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 2),
                                Text(
                                  option.id,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontFamily: 'monospace',
                                    color: Color(0xFF4B5563),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  option.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF6B7280),
                                  ),
                                ),
                              ],
                            ),
                            trailing: isSelected
                                ? const Icon(
                                    LucideIcons.circleCheck,
                                    color: Color(0xFF2563EB),
                                    size: 18,
                                  )
                                : const Icon(
                                    LucideIcons.chevronRight,
                                    color: Color(0xFF9CA3AF),
                                    size: 16,
                                  ),
                          ),
                        );
                      }),
                      Container(
                        decoration: BoxDecoration(
                          color: !_aiConfig.isLiveApi
                              ? const Color(0xFFFFFBEB)
                              : const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: !_aiConfig.isLiveApi
                                ? const Color(0xFFF59E0B)
                                : const Color(0xFFE5E7EB),
                          ),
                        ),
                        child: ListTile(
                          dense: true,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          onTap: () {
                            setState(() {
                              _aiConfig = AiConfig(
                                provider: AiProvider.demo,
                                apiKey: _aiConfig.apiKey,
                                model: _aiConfig.model,
                              );
                              _activeModel = null;
                            });
                            Navigator.of(ctx).pop();
                          },
                          leading: const Icon(
                            LucideIcons.laptop,
                            color: Color(0xFFD97706),
                            size: 18,
                          ),
                          title: const Text(
                            'Modo Demo Local',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF111827),
                            ),
                          ),
                          subtitle: const Text(
                            'Texto plano y escenas locales sin consumir cuota de API',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                          trailing: !_aiConfig.isLiveApi
                              ? const Icon(
                                  LucideIcons.circleCheck,
                                  color: Color(0xFFD97706),
                                  size: 18,
                                )
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openApiConfigDialog() {
    var selectedProvider = _aiConfig.provider;
    final keyController = TextEditingController(text: _aiConfig.apiKey);
    final modelController = TextEditingController(text: _aiConfig.model);

    showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Row(
                children: [
                  Icon(LucideIcons.settings2, color: Color(0xFF2563EB), size: 18),
                  SizedBox(width: 8),
                  Text(
                    'Configurar API de IA',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Conecta tu API Key de Google Gemini u OpenAI, o usa Modo Demo Local sin consumo de tokens.',
                      style: TextStyle(fontSize: 13, color: Color(0xFF4B5563)),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<AiProvider>(
                      initialValue: selectedProvider,
                      decoration: const InputDecoration(
                        labelText: 'Proveedor',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: AiProvider.demo,
                          child: Text('Modo Demo Local (Sin API Key)'),
                        ),
                        DropdownMenuItem(
                          value: AiProvider.gemini,
                          child: Text('Google Gemini API'),
                        ),
                        DropdownMenuItem(
                          value: AiProvider.openai,
                          child: Text('OpenAI API'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val == null) return;
                        setDialogState(() {
                          selectedProvider = val;
                          if (val == AiProvider.gemini &&
                              modelController.text.startsWith('gpt')) {
                            modelController.text = AiConfig.defaultGeminiModel;
                          } else if (val == AiProvider.openai &&
                              modelController.text.startsWith('gemini')) {
                            modelController.text = 'gpt-4o-mini';
                          }
                        });
                      },
                    ),
                    if (selectedProvider != AiProvider.demo) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: keyController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'API Key',
                          hintText: 'Pega tu clave aquí',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: modelController,
                        decoration: const InputDecoration(
                          labelText: 'Modelo',
                          hintText: 'gemini-3.5-flash-lite',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () {
                    setState(() {
                      _aiConfig = AiConfig(
                        provider: selectedProvider,
                        apiKey: keyController.text.trim(),
                        model: modelController.text.trim(),
                      );
                      _activeModel = null;
                    });
                    Navigator.of(ctx).pop();
                  },
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openAvatarPickerDialog() {
    final current = UserAvatarPreferenceService.instance.userAvatarGender;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Avatar en el lienzo',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final opt in const [
              ('female', 'Avatar Femenino', LucideIcons.userRound),
              ('male', 'Avatar Masculino', LucideIcons.user),
              ('robot', 'Avatar KAI', LucideIcons.bot),
            ])
              ListTile(
                dense: true,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                leading: Icon(opt.$3, size: 18, color: const Color(0xFF374151)),
                title: Text(opt.$2),
                trailing: current == opt.$1
                    ? const Icon(
                        LucideIcons.check,
                        size: 18,
                        color: Color(0xFF2563EB),
                      )
                    : null,
                onTap: () {
                  UserAvatarPreferenceService.instance.setAvatarGender(opt.$1);
                  Navigator.of(ctx).pop();
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _openCanvasPlaybackSettingsSheet() async {
    final settings = CanvasPlaybackSettings.instance;
    final sfx = CanvasSfxService.instance;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF111A2E) : Colors.white;
    final cardBg = isDark ? const Color(0xFF17223B) : const Color(0xFFF8FAFC);
    final border = isDark ? const Color(0x2682C8FF) : const Color(0xFFE2E8F0);
    final textPrimary =
        isDark ? const Color(0xFFF2F6FF) : const Color(0xFF0F172A);
    final textSecondary =
        isDark ? const Color(0xFFA8B9D6) : const Color(0xFF475569);
    final accent = isDark ? const Color(0xFF00C6FF) : const Color(0xFF007CE6);

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final voiceOn = settings.voiceEnabled;
            final sfxOn = sfx.enabled;
            final ccOn = settings.subtitlesEnabled;
            final speed = settings.speed;

            Widget toggleRow({
              required IconData icon,
              required Color iconColor,
              required String title,
              required String subtitle,
              required bool value,
              required ValueChanged<bool> onChanged,
            }) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: border),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: iconColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(icon, size: 17, color: iconColor),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                          Text(
                            subtitle,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      value: value,
                      activeThumbColor: accent,
                      onChanged: onChanged,
                    ),
                  ],
                ),
              );
            }

            return Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              decoration: BoxDecoration(
                color: bg,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SafeArea(
                top: false,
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
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Icon(LucideIcons.slidersHorizontal,
                            size: 18, color: accent),
                        const SizedBox(width: 8),
                        Text(
                          'Controles de video y pizarra',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    toggleRow(
                      icon: voiceOn ? LucideIcons.volume2 : LucideIcons.volumeX,
                      iconColor: const Color(0xFF10B981),
                      title: 'Voz del tutor',
                      subtitle: 'Narración hablada al reproducir cada escena',
                      value: voiceOn,
                      onChanged: (v) {
                        CanvasNarrationService.instance.markUserInteraction();
                        settings.setVoiceEnabled(v);
                        if (!v) CanvasNarrationService.instance.stop();
                        setSheetState(() {});
                      },
                    ),
                    toggleRow(
                      icon: sfxOn ? LucideIcons.music : LucideIcons.bellOff,
                      iconColor: const Color(0xFFF59E0B),
                      title: 'Efectos de sonido (SFX)',
                      subtitle: 'Sonidos sutiles en transiciones y resultados',
                      value: sfxOn,
                      onChanged: (v) {
                        sfx.markUserInteraction();
                        sfx.setEnabled(v);
                        setSheetState(() {});
                      },
                    ),
                    toggleRow(
                      icon: LucideIcons.captions,
                      iconColor: accent,
                      title: 'Subtítulos (CC)',
                      subtitle: 'Texto explicativo debajo de la animación',
                      value: ccOn,
                      onChanged: (v) {
                        settings.setSubtitlesEnabled(v);
                        setSheetState(() {});
                      },
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF6366F1)
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              LucideIcons.gauge,
                              size: 17,
                              color: Color(0xFF6366F1),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Velocidad',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                            ),
                          ),
                          for (final opt in const [1.0, 1.25, 1.5]) ...[
                            Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () {
                                  settings.setSpeed(opt);
                                  setSheetState(() {});
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: (speed - opt).abs() < 0.05
                                        ? accent
                                        : bg,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: (speed - opt).abs() < 0.05
                                          ? accent
                                          : border,
                                    ),
                                  ),
                                  child: Text(
                                    '${opt == 1.0 ? '1' : opt}×',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: (speed - opt).abs() < 0.05
                                          ? Colors.white
                                          : textPrimary,
                                    ),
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
            );
          },
        );
      },
    );
  }

  Widget _buildHistoryDrawer() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0A0F1E) : Colors.white;
    final surfaceCard =
        isDark ? const Color(0xFF111A2E) : const Color(0xFFF2F6FC);
    final textPrimary =
        isDark ? const Color(0xFFF2F6FF) : const Color(0xFF0B162C);
    final textSecondary =
        isDark ? const Color(0xFFA8B9D6) : const Color(0xFF475569);
    final dividerColor =
        isDark ? const Color(0x2482C8FF) : const Color(0xFFE2E8F0);
    final kamuiBlue =
        isDark ? const Color(0xFF00C6FF) : const Color(0xFF007CE6);

    final filteredSessions = _historyFilterSpecialty == null
        ? _savedSessions
        : _savedSessions
            .where((s) => s.specialtyName == _historyFilterSpecialty!.name)
            .toList();

    return Drawer(
      backgroundColor: bg,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 10, 8),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: kamuiBlue.withValues(alpha: isDark ? 0.18 : 0.12),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(LucideIcons.bot, size: 17, color: kamuiBlue),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'KAI · Historial',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar panel',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(LucideIcons.x, size: 18, color: textSecondary),
                  ),
                ],
              ),
            ),

            // Tarjeta organizada de Plan y Límites de Energía IA
            if (widget.usedPercentListenable != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
                child: ValueListenableBuilder<double>(
                  valueListenable: widget.usedPercentListenable!,
                  builder: (context, usedPct, _) {
                    final remPct = (100.0 - usedPct).clamp(0.0, 100.0);
                    final barColor = remPct < 15
                        ? const Color(0xFFEF2D3B)
                        : (remPct < 35
                            ? const Color(0xFFF59E0B)
                            : (isDark
                                ? const Color(0xFF22E57A)
                                : const Color(0xFF10B95A)));
                    return InkWell(
                      key: const ValueKey('energy_quota_pill'),
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => widget.onUpgradeRequested?.call('quota_info'),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: surfaceCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: dividerColor),
                        ),
                        child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  widget.planLabel ?? 'Tu plan de IA',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: textPrimary,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: kamuiBlue.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  widget.cycleBadgeLabel,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: kamuiBlue,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(LucideIcons.zap, size: 13, color: barColor),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  '${remPct.toStringAsFixed(0)}% energía disponible',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: barColor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Usado ${usedPct.toStringAsFixed(0)}%',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: (remPct / 100.0).clamp(0.0, 1.0),
                              minHeight: 6,
                              backgroundColor: isDark
                                  ? const Color(0xFF1F2D4A)
                                  : const Color(0xFFDCE6F4),
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(barColor),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              _drawerFeatureChip(
                                'Chat rápido',
                                true,
                                isDark,
                                kamuiBlue,
                                textSecondary,
                              ),
                              _drawerFeatureChip(
                                'Pizarra visual',
                                widget.canUseCanvas,
                                isDark,
                                kamuiBlue,
                                textSecondary,
                              ),
                              _drawerFeatureChip(
                                'Análisis profundo',
                                widget.canUseAdvancedModel,
                                isDark,
                                kamuiBlue,
                                textSecondary,
                              ),
                              _drawerFeatureChip(
                                'Historial',
                                widget.canSaveChatHistory,
                                isDark,
                                kamuiBlue,
                                textSecondary,
                              ),
                            ],
                          ),
                          if (widget.showUpgradeButton) ...[
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFFF59E0B),
                                  side: BorderSide(
                                    color: const Color(0xFFF59E0B)
                                        .withValues(alpha: 0.55),
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: () {
                                  Navigator.of(context).pop();
                                  if (widget.onOpenPlans != null) {
                                    widget.onOpenPlans!();
                                  } else {
                                    widget.onUpgradeRequested?.call('plans');
                                  }
                                },
                                icon:
                                    const Icon(LucideIcons.sparkles, size: 14),
                                label: const Text(
                                  'Ampliar límites y plan',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    );
                  },
                ),
              ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF007CE6),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  Navigator.of(context).pop();
                  _startNewChat();
                },
                icon: const Icon(LucideIcons.plus, size: 16),
                label: Text(
                  'Nuevo chat (${_selectedSpecialty.shortLabel})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (widget.canSaveChatHistory) ...[
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: const Text(
                          'Todas',
                          style: TextStyle(fontSize: 11.5),
                        ),
                        selected: _historyFilterSpecialty == null,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) =>
                            setState(() => _historyFilterSpecialty = null),
                      ),
                    ),
                    for (final spec in EsfmSpecialty.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(
                            spec.shortLabel,
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          selected: _historyFilterSpecialty == spec,
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) =>
                              setState(() => _historyFilterSpecialty = spec),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
            ],
            Divider(height: 1, color: dividerColor),
            Expanded(
              child: !widget.canSaveChatHistory
                  ? Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xFF2563EB)
                                    .withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                LucideIcons.history,
                                size: 24,
                                color: Color(0xFF2563EB),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Historial guardado (Planes 50 y 100 Bs)',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Guarda y retoma tus chats separados por materia (Física, Matemática, Química, Lenguaje y más) con los planes Completo (50 Bs) y Tutor VIP (100 Bs).',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.45,
                                color: textSecondary,
                              ),
                            ),
                            const SizedBox(height: 14),
                            FilledButton.icon(
                              onPressed: () {
                                Navigator.of(context).pop();
                                if (widget.onOpenPlans != null) {
                                  widget.onOpenPlans!();
                                } else {
                                  widget.onUpgradeRequested
                                      ?.call('chat_history');
                                }
                              },
                              icon: const Icon(LucideIcons.sparkles, size: 15),
                              label: const Text('Ampliar plan'),
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF2563EB),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : filteredSessions.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              _historyFilterSpecialty == null
                                  ? 'Tus chats se guardan automáticamente aquí al conversar.'
                                  : 'Aún no tienes chats guardados en ${_historyFilterSpecialty!.shortLabel}.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: textSecondary,
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          itemCount: filteredSessions.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 4),
                          itemBuilder: (context, index) {
                            final session = filteredSessions[index];
                            final isCurrent = session.id == _currentSessionId;
                            final spec =
                                EsfmSpecialty.fromName(session.specialtyName);
                            return Container(
                              decoration: BoxDecoration(
                                color: isCurrent
                                    ? const Color(0xFF2563EB)
                                        .withValues(alpha: isDark ? 0.22 : 0.10)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: ListTile(
                                dense: true,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                onTap: () {
                                  Navigator.of(context).pop();
                                  _openSavedSession(session);
                                },
                                leading: Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: Color(spec.accentHex),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                minLeadingWidth: 12,
                                title: Text(
                                  session.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: isCurrent
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: textPrimary,
                                  ),
                                ),
                                subtitle: Text(
                                  '${spec.shortLabel} • ${session.messages.length} mensajes',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: textSecondary,
                                  ),
                                ),
                                trailing: IconButton(
                                  tooltip: 'Eliminar chat',
                                  icon: Icon(
                                    LucideIcons.trash2,
                                    size: 15,
                                    color: textSecondary,
                                  ),
                                  onPressed: () =>
                                      _deleteSavedSession(session.id),
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveQuestionBanner(bool isDark) {
    final q = _activeQuestion;
    if (q == null) return const SizedBox.shrink();

    final accent = Color(_selectedSpecialty.accentHex);
    final surface = isDark ? const Color(0xFF152038) : Colors.white;
    final border = isDark ? const Color(0x2682C8FF) : const Color(0xFFE2E8F0);
    final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: surface,
        border: Border(bottom: BorderSide(color: border)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 7, 10, 7),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: isDark ? 0.24 : 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.sparkles, size: 11.5, color: accent),
                      const SizedBox(width: 4),
                      Text(
                        _isAutoConfiguredSpecialty
                            ? 'Auto: ${_selectedSpecialty.shortLabel}'
                            : _selectedSpecialty.shortLabel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    q.shortHeadline,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: textPrimary,
                    ),
                  ),
                ),
                Tooltip(
                  message: 'Quitar pregunta anclada',
                  child: InkWell(
                    onTap: () => setState(() => _activeQuestion = null),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        LucideIcons.x,
                        size: 14,
                        color: textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyChatState() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? Colors.white : const Color(0xFF111827);
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF4B5563);
    final cardColor = isDark ? const Color(0xFF152038) : Colors.white;
    final accent = Color(_selectedSpecialty.accentHex);

    final subjectSpecialties = EsfmSpecialty.values
        .where((s) => s != EsfmSpecialty.general)
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _selectedSpecialty == EsfmSpecialty.general
                            ? 'Chat General ESFM • Elige una materia o pregunta'
                            : 'Especialista en ${_selectedSpecialty.label}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _activeQuestion != null
                      ? 'Te ayudo a entender esta pregunta de ${_selectedSpecialty.shortLabel}'
                      : (_selectedSpecialty == EsfmSpecialty.general
                          ? '¿Qué quieres practicar hoy?'
                          : 'Estudiemos ${_selectedSpecialty.shortLabel} juntos'),
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _selectedSpecialty == EsfmSpecialty.general
                      ? 'Elige una materia o escríbeme tu duda directamente. Estoy aquí para explicártelo fácil y paso a paso.'
                      : 'Escríbeme tu duda y te respondo al instante. Si quieres verlo dibujado paso a paso, activa la Pizarra visual.',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: textSecondary,
                    height: 1.45,
                  ),
                ),

                // Botón sugerencia destacado para abrir la pizarra visual paso a paso
                if (_activeQuestion != null && widget.canUseCanvas) ...[
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () => _sendPrompt(
                      'Crea las tarjetas dinámicas paso a paso de esta pregunta en el lienzo interactivo.',
                      true,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: isDark ? 0.18 : 0.09),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: accent.withValues(alpha: isDark ? 0.55 : 0.35),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: accent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              LucideIcons.presentation,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Ver explicación visual paso a paso',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'KAI dibuja y anima esta pregunta de ${_activeQuestion!.topic.isNotEmpty ? _activeQuestion!.topic : _selectedSpecialty.shortLabel} para ti',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: textSecondary,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            LucideIcons.chevronRight,
                            size: 16,
                            color: accent,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                // Carrusel flotante horizontal de materias cuando está en Chat General
                if (_selectedSpecialty == EsfmSpecialty.general &&
                    _activeQuestion == null) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Elige una materia especializada',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 88,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: subjectSpecialties.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (_, idx) {
                        final spec = subjectSpecialties[idx];
                        return InkWell(
                          onTap: () => _selectSpecialty(
                            spec,
                            restoreHistoryIfEmpty: true,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            width: 176,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: cardColor,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: Color(spec.accentHex)
                                    .withValues(alpha: isDark ? 0.38 : 0.25),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: Color(spec.accentHex),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        spec.shortLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  spec.toolsSummary,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    height: 1.3,
                                    color: textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],

                const SizedBox(height: 16),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: isDark
                        ? const Color(0xFF93C5FD)
                        : const Color(0xFF1D4ED8),
                    side: BorderSide(
                      color: isDark
                          ? const Color(0xFF1D4ED8)
                          : const Color(0xFFBFDBFE),
                    ),
                    backgroundColor: isDark
                        ? const Color(0xFF1E3A8A).withValues(alpha: 0.25)
                        : const Color(0xFFEFF6FF),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _openLiveDemosSheet,
                  icon: const Icon(LucideIcons.sparkles, size: 15),
                  label: const Text(
                    'Ver ejemplo interactivo gratis',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _drawerFeatureChip(
    String label,
    bool enabled,
    bool isDark,
    Color accent,
    Color muted,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: enabled
            ? accent.withValues(alpha: isDark ? 0.16 : 0.10)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: enabled
              ? accent.withValues(alpha: 0.40)
              : muted.withValues(alpha: 0.30),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            enabled ? LucideIcons.check : LucideIcons.lock,
            size: 10.5,
            color: enabled ? accent : muted,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: enabled ? accent : muted,
            ),
          ),
        ],
      ),
    );
  }

  /// Barra desplegable de materias que se oculta automáticamente al elegir,
  /// escribir, enviar o desplazar el chat (máximo espacio vertical disponible).
  Widget _buildAutoHideSpecialtyBar({
    required bool isDark,
    required Color surfaceColor,
    required Color borderColor,
    required Color textSecondary,
  }) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: !_showSpecialtyBar
          ? const SizedBox.shrink()
          : Container(
              key: const ValueKey('auto_hide_specialty_bar'),
              width: double.infinity,
              decoration: BoxDecoration(
                color: surfaceColor,
                border: Border(bottom: BorderSide(color: borderColor)),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 840),
                  child: SizedBox(
                    height: 46,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      itemCount: EsfmSpecialty.values.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 7),
                      itemBuilder: (context, index) {
                        final spec = EsfmSpecialty.values[index];
                        final isSelected = spec == _selectedSpecialty;
                        final accent = Color(spec.accentHex);
                        return InkWell(
                          key: ValueKey('specialty_chip_${spec.name}'),
                          onTap: () => _selectSpecialty(
                            spec,
                            restoreHistoryIfEmpty: _messages.isEmpty,
                          ),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? accent.withValues(
                                      alpha: isDark ? 0.28 : 0.14,
                                    )
                                  : (isDark
                                      ? const Color(0xFF192642)
                                      : const Color(0xFFF2F6FC)),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: isSelected ? accent : borderColor,
                                width: isSelected ? 1.3 : 1.0,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: accent,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  spec.shortLabel,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? (isDark ? Colors.white : accent)
                                        : textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  /// Chips rápidos de mensajes sugeridos ("Explícame paso a paso", "Dame un truco", etc.)
  /// ubicados en la parte inferior justo encima del campo de escritura.
  bool _canOfferCanvasForReply(AiRichMessage msg, String? prevUserPrompt) {
    if (msg.isUser || msg.hasCanvas || msg.actions.isNotEmpty) return false;
    final assistantText = (msg.plainText ??
            msg.blocks
                .where((b) => b.text != null && b.text!.trim().isNotEmpty)
                .map((b) => b.text!.trim())
                .join('\n'))
        .trim();
    return AiChatService.isSubjectExerciseForCanvas(
      userPrompt: prevUserPrompt,
      assistantText: assistantText,
      resolvedSpecialtyLabel: msg.resolvedSpecialtyLabel,
      hasActiveQuestion: _activeQuestion != null,
    );
  }

  ({AiRichMessage assistant, String? userPrompt})?
      _latestCanvasEligibleExchange() {
    for (int i = _messages.length - 1; i >= 0; i--) {
      final msg = _messages[i];
      if (!msg.isUser) {
        final prevPrompt = (i > 0 && _messages[i - 1].isUser)
            ? _messages[i - 1].plainText
            : null;
        if (_canOfferCanvasForReply(msg, prevPrompt)) {
          return (assistant: msg, userPrompt: prevPrompt);
        }
        return null;
      }
    }
    return null;
  }

  List<String> _resolveBottomQuickSuggestions() {
    if (_activeQuestion != null) {
      return [
        ..._activeQuestion!.buildAssignedQuestions(
          canUseCanvas: widget.canUseCanvas,
        ),
        if (widget.showPerformanceQuickAction)
          ChatTutorScreen.performanceCheckChipLabel,
      ];
    }
    if (_messages.isEmpty) {
      return [
        if (widget.showPerformanceQuickAction)
          ChatTutorScreen.performanceCheckChipLabel,
        'Explícame paso a paso',
        'Dame un truco de examen',
        ..._selectedSpecialty.quickPrompts.take(3),
      ];
    }
    final canShowCanvasChip =
        widget.canUseCanvas && _latestCanvasEligibleExchange() != null;
    return [
      if (widget.showPerformanceQuickAction)
        ChatTutorScreen.performanceCheckChipLabel,
      'Explícame paso a paso',
      'Dame un truco',
      'Dame otro ejemplo',
      if (canShowCanvasChip) 'Ver en pizarra visual',
    ];
  }

  Widget _buildBottomQuickSuggestions({
    required bool isDark,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final showRow = !_showComposerOptions && !_isTyping;
    final suggestions = _resolveBottomQuickSuggestions();

    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      alignment: Alignment.bottomCenter,
      child: !showRow || suggestions.isEmpty
          ? const SizedBox.shrink()
          : Padding(
              key: const ValueKey('bottom_quick_suggestions_bar'),
              padding: const EdgeInsets.only(bottom: 8),
              child: SizedBox(
                height: 32,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: suggestions.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (_, idx) {
                    final label = suggestions[idx];
                    final lower = label.toLowerCase();
                    final isPerfChip =
                        label == ChatTutorScreen.performanceCheckChipLabel;
                    final isCanvasChip =
                        lower.contains('pizarra') || lower.contains('lienzo');
                    return InkWell(
                      key: isPerfChip
                          ? const ValueKey('quick_chip_performance')
                          : null,
                      onTap: _isTyping
                          ? null
                          : () {
                              if (isPerfChip) {
                                _sendPrompt(
                                  ChatTutorScreen.performanceCheckPrompt,
                                  false,
                                  'Consultar mi rendimiento',
                                  EsfmSpecialty.general,
                                );
                              } else if (isCanvasChip &&
                                  _activeQuestion == null) {
                                final latest = _latestCanvasEligibleExchange();
                                if (latest != null) {
                                  _convertMessageToCanvas(
                                    latest.assistant,
                                    latest.userPrompt,
                                  );
                                }
                              } else {
                                _sendPrompt(
                                  label,
                                  isCanvasChip ? true : null,
                                );
                              }
                            },
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isPerfChip
                              ? const Color(0xFF10B981)
                                  .withValues(alpha: isDark ? 0.22 : 0.12)
                              : isCanvasChip
                                  ? const Color(0xFF007CE6)
                                      .withValues(alpha: isDark ? 0.24 : 0.10)
                                  : (isDark
                                      ? const Color(0xFF17223B)
                                      : const Color(0xFFF4F7FC)),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: isPerfChip
                                ? const Color(0xFF10B981)
                                    .withValues(alpha: isDark ? 0.55 : 0.45)
                                : isCanvasChip
                                    ? const Color(0xFF00C6FF)
                                        .withValues(alpha: isDark ? 0.50 : 0.45)
                                    : borderColor,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isPerfChip) ...[
                              Icon(
                                LucideIcons.trendingUp,
                                size: 12,
                                color: isDark
                                    ? const Color(0xFF34D399)
                                    : const Color(0xFF059669),
                              ),
                              const SizedBox(width: 5),
                            ] else if (isCanvasChip) ...[
                              Icon(
                                LucideIcons.presentation,
                                size: 12,
                                color: isDark
                                    ? const Color(0xFF7CE8FF)
                                    : const Color(0xFF007CE6),
                              ),
                              const SizedBox(width: 5),
                            ],
                            Text(
                              label,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: isPerfChip
                                    ? (isDark
                                        ? const Color(0xFF6EE7B7)
                                        : const Color(0xFF047857))
                                    : isCanvasChip
                                        ? (isDark
                                            ? const Color(0xFF7CE8FF)
                                            : const Color(0xFF0064BD))
                                        : (isDark
                                            ? textPrimary
                                            : textSecondary),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
    );
  }

  /// Panel desplegable del botón `+` con las opciones de modo
  /// (Explicación / Pizarra visual y Rápido / Profundo). Se oculta
  /// automáticamente apenas el usuario elige una opción.
  Widget _buildComposerOptionsTray({
    required bool isDark,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
    required bool willUseCanvas,
  }) {
    final isAdvancedActive = _useAdvancedModel && widget.canUseAdvancedModel;
    final showAdvancedOption =
        _aiConfig.provider == AiProvider.proxy && widget.canUseCanvas;

    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      alignment: Alignment.bottomCenter,
      child: !_showComposerOptions
          ? const SizedBox.shrink()
          : Padding(
              key: const ValueKey('composer_options_tray'),
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF152038)
                      : const Color(0xFFF6F9FE),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        key: const ValueKey('canvas_mode_toggle'),
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          setState(() => _showComposerOptions = false);
                          if (!widget.canUseCanvas) {
                            _openLiveDemosSheet();
                            return;
                          }
                          setState(
                            () => _canvasModeManual = !_canvasModeManual,
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: willUseCanvas && widget.canUseCanvas
                                ? const Color(0xFF007CE6)
                                : (isDark
                                    ? const Color(0xFF1C2A47)
                                    : Colors.white),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: willUseCanvas && widget.canUseCanvas
                                  ? const Color(0xFF00C6FF)
                                  : borderColor,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                !widget.canUseCanvas
                                    ? LucideIcons.lock
                                    : willUseCanvas
                                        ? LucideIcons.clapperboard
                                        : LucideIcons.messageSquareText,
                                size: 15,
                                color: willUseCanvas && widget.canUseCanvas
                                    ? Colors.white
                                    : (isDark
                                        ? const Color(0xFF7CE8FF)
                                        : const Color(0xFF007CE6)),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      !widget.canUseCanvas
                                          ? 'Pizarra visual'
                                          : willUseCanvas
                                              ? 'Pizarra visual'
                                              : 'Explicación',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color:
                                            willUseCanvas && widget.canUseCanvas
                                                ? Colors.white
                                                : textPrimary,
                                      ),
                                    ),
                                    Text(
                                      !widget.canUseCanvas
                                          ? 'Ver demos gratis'
                                          : willUseCanvas
                                              ? 'Escenas animadas'
                                              : 'Texto directo',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color:
                                            willUseCanvas && widget.canUseCanvas
                                                ? Colors.white.withValues(
                                                    alpha: 0.85,
                                                  )
                                                : textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (showAdvancedOption) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: InkWell(
                          key: const ValueKey('model_quality_toggle'),
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            setState(() => _showComposerOptions = false);
                            if (!widget.canUseAdvancedModel) {
                              widget.onUpgradeRequested?.call('advanced_model');
                              return;
                            }
                            setState(
                              () => _useAdvancedModel = !_useAdvancedModel,
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: isAdvancedActive
                                  ? const Color(0xFF007CE6)
                                  : (isDark
                                      ? const Color(0xFF1C2A47)
                                      : Colors.white),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isAdvancedActive
                                    ? const Color(0xFF00C6FF)
                                    : borderColor,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  !widget.canUseAdvancedModel
                                      ? LucideIcons.lock
                                      : (isAdvancedActive
                                          ? LucideIcons.sparkles
                                          : LucideIcons.gauge),
                                  size: 15,
                                  color: isAdvancedActive
                                      ? Colors.white
                                      : (!widget.canUseAdvancedModel
                                          ? textSecondary
                                          : (isDark
                                              ? const Color(0xFF7CE8FF)
                                              : const Color(0xFF007CE6))),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        isAdvancedActive
                                            ? 'Profundo'
                                            : (widget.canUseAdvancedModel
                                                ? 'Rápido'
                                                : 'Profundo'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: isAdvancedActive
                                              ? Colors.white
                                              : textPrimary,
                                        ),
                                      ),
                                      Text(
                                        !widget.canUseAdvancedModel
                                            ? 'Plan Completo / VIP'
                                            : (isAdvancedActive
                                                ? 'Análisis detallado'
                                                : 'Respuesta ágil'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          color: isAdvancedActive
                                              ? Colors.white.withValues(
                                                  alpha: 0.85,
                                                )
                                              : textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isPhone = screenWidth < 600;
    final willUseCanvas = _canvasModeManual || _autoCanvasDetected;

    final bgColor =
        isDark ? const Color(0xFF0A0F1E) : const Color(0xFFF2F6FC);
    final surfaceColor = isDark ? const Color(0xFF111A2E) : Colors.white;
    final borderColor =
        isDark ? const Color(0x2682C8FF) : const Color(0xFFD8E4F2);
    final textPrimary =
        isDark ? const Color(0xFFF2F6FF) : const Color(0xFF0B162C);
    final textSecondary =
        isDark ? const Color(0xFFA8B9D6) : const Color(0xFF475569);
    final iconColor =
        isDark ? const Color(0xFFE6EEFF) : const Color(0xFF1E293B);
    final kamuiAccent =
        isDark ? const Color(0xFF00C6FF) : const Color(0xFF007CE6);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: bgColor,
      drawer: _buildHistoryDrawer(),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 56,
        backgroundColor: surfaceColor,
        foregroundColor: iconColor,
        iconTheme: IconThemeData(color: iconColor),
        surfaceTintColor: Colors.transparent,
        // Botón hamburguesa estilo Gemini con alto contraste y sello Kamui (imposible de perder)
        leadingWidth: 58,
        leading: Padding(
          padding: const EdgeInsets.only(left: 10),
          child: Center(
            child: Tooltip(
              message: 'Abrir historial y límites de IA',
              child: InkWell(
                key: const ValueKey('history_menu_leading_button'),
                onTap: () => _scaffoldKey.currentState?.openDrawer(),
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: kamuiAccent.withValues(
                          alpha: isDark ? 0.18 : 0.12,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: kamuiAccent.withValues(
                            alpha: isDark ? 0.60 : 0.45,
                          ),
                          width: 1.3,
                        ),
                      ),
                      child: Icon(
                        LucideIcons.menu,
                        size: 20,
                        color: isDark
                            ? const Color(0xFF7CE8FF)
                            : const Color(0xFF0057C2),
                      ),
                    ),
                    if (_savedSessions.isNotEmpty)
                      Positioned(
                        right: -3,
                        top: -3,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF007CE6),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: surfaceColor,
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            '${_savedSessions.length > 9 ? '9+' : _savedSessions.length}',
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        titleSpacing: 6,
        title: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: kamuiAccent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 1),
                  InkWell(
                    key: const ValueKey('specialty_selector_trigger'),
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {
                      setState(() {
                        _showSpecialtyBar = !_showSpecialtyBar;
                        if (_showSpecialtyBar) _showComposerOptions = false;
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 1),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6.5,
                            height: 6.5,
                            decoration: BoxDecoration(
                              color: Color(_selectedSpecialty.accentHex),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              _selectedSpecialty.shortLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 3),
                          Icon(
                            _showSpecialtyBar
                                ? LucideIcons.chevronUp
                                : LucideIcons.chevronDown,
                            size: 12.5,
                            color: textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Nuevo chat',
            visualDensity: VisualDensity.compact,
            onPressed: _startNewChat,
            icon: Icon(LucideIcons.squarePen, size: 18, color: iconColor),
          ),
          PopupMenuButton<String>(
            key: const ValueKey('kai_more_options_button'),
            tooltip: 'Historial y configuración',
            icon: Icon(LucideIcons.ellipsisVertical, size: 18, color: iconColor),
            onSelected: (value) {
              if (value == 'performance') {
                _sendPrompt(
                  ChatTutorScreen.performanceCheckPrompt,
                  false,
                  'Consultar mi rendimiento',
                  EsfmSpecialty.general,
                );
              } else if (value == 'history') {
                _scaffoldKey.currentState?.openDrawer();
              } else if (value == 'video_settings') {
                _openCanvasPlaybackSettingsSheet();
              } else if (value == 'demos') {
                _openLiveDemosSheet();
              } else if (value == 'avatar') {
                _openAvatarPickerDialog();
              } else if (value == 'model' && widget.allowApiConfigDialog) {
                _openModelSelectorSheet();
              } else if (value == 'api' && widget.allowApiConfigDialog) {
                _openApiConfigDialog();
              }
            },
            itemBuilder: (_) => [
              if (widget.showPerformanceQuickAction)
                const PopupMenuItem(
                  value: 'performance',
                  child: Row(
                    children: [
                      Icon(LucideIcons.trendingUp, size: 16),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Consultar mi rendimiento',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              const PopupMenuItem(
                value: 'history',
                child: Row(
                  children: [
                    Icon(LucideIcons.history, size: 16),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Historial de chats',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'video_settings',
                child: Row(
                  children: [
                    Icon(LucideIcons.slidersHorizontal, size: 16),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Controles de video',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'avatar',
                child: Row(
                  children: [
                    Icon(LucideIcons.userRound, size: 16),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Avatar del lienzo',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'demos',
                child: Row(
                  children: [
                    Icon(LucideIcons.clapperboard, size: 16),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Demos interactivas',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.allowApiConfigDialog) ...[
                const PopupMenuItem(
                  value: 'model',
                  child: Row(
                    children: [
                      Icon(LucideIcons.cpu, size: 16),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Cambiar modelo IA',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'api',
                  child: Row(
                    children: [
                      Icon(LucideIcons.settings, size: 16),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Configurar API Key',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: borderColor),
        ),
      ),
      body: Column(
        children: [
          // Barra desplegable de materias (oculta por defecto, se auto-oculta al elegir/escribir/desplazar)
          _buildAutoHideSpecialtyBar(
            isDark: isDark,
            surfaceColor: surfaceColor,
            borderColor: borderColor,
            textSecondary: textSecondary,
          ),

          // Banner compacto de pregunta activa (1 sola línea; los chips rápidos viven abajo)
          _buildActiveQuestionBanner(isDark),

          // Área principal del chat (ListView.builder ultraligero)
          Expanded(
            child: NotificationListener<UserScrollNotification>(
              onNotification: (_) {
                if (_showSpecialtyBar || _showComposerOptions) {
                  setState(() {
                    _showSpecialtyBar = false;
                    _showComposerOptions = false;
                  });
                }
                return false;
              },
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () {
                  if (_showSpecialtyBar || _showComposerOptions) {
                    setState(() {
                      _showSpecialtyBar = false;
                      _showComposerOptions = false;
                    });
                  }
                },
                child: _messages.isEmpty && !_isTyping
                    ? _buildEmptyChatState()
                    : Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 840),
                          child: ListView.builder(
                            controller: _scrollController,
                            addAutomaticKeepAlives: false,
                            padding: EdgeInsets.fromLTRB(
                              isPhone ? 8 : 16,
                              12,
                              isPhone ? 8 : 16,
                              16,
                            ),
                            itemCount: _messages.length + (_isTyping ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (_isTyping && index == _messages.length) {
                                return _TypingIndicator(
                                  isVisualMode: willUseCanvas,
                                  isDark: isDark,
                                );
                              }
                              final msg = _messages[index];
                              String? prevUserPrompt;
                              if (!msg.isUser &&
                                  index > 0 &&
                                  _messages[index - 1].isUser) {
                                prevUserPrompt = _messages[index - 1].plainText;
                              }
                              final showDisclaimer =
                                  ChatTutorScreen.shouldShowAiDisclaimerAt(
                                messages: _messages,
                                index: index,
                                isGenerating: _isTyping,
                              );
                              return RepaintBoundary(
                                child: msg.isUser
                                    ? _UserBubble(text: msg.plainText ?? '')
                                    : Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          _TutorBubble(
                                            message: msg,
                                            isPhone: isPhone,
                                            isDark: isDark,
                                            specialtyLabel:
                                                msg.resolvedSpecialtyLabel ??
                                                    _selectedSpecialty
                                                        .shortLabel,
                                            questionPrompt: prevUserPrompt,
                                            bottomMargin:
                                                showDisclaimer ? 0 : 14,
                                            canUseActionShortcuts:
                                                widget.canUseChatShortcuts,
                                            onActionShortcutTap:
                                                widget.onActionShortcutTap,
                                            onConvertToCanvas: (!_isTyping &&
                                                    prevUserPrompt != null &&
                                                    _canOfferCanvasForReply(
                                                      msg,
                                                      prevUserPrompt,
                                                    ))
                                                ? () => _convertMessageToCanvas(
                                                      msg,
                                                      prevUserPrompt,
                                                    )
                                                : null,
                                          ),
                                          if (showDisclaimer)
                                            _AiDisclaimerNote(
                                              isDark: isDark,
                                              leftInset: isPhone ? 10 : 14,
                                            ),
                                        ],
                                      ),
                              );
                            },
                          ),
                        ),
                      ),
              ),
            ),
          ),

          // Barra inferior optimizada: chips sugeridos + menú '+' auto-ocultable + input minimalista
          Container(
            decoration: BoxDecoration(
              color: surfaceColor,
              border: Border(top: BorderSide(color: borderColor)),
            ),
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 840),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Opciones de modo (Explicación / Pizarra visual y Rápido / Profundo)
                        // Solo visibles al presionar el botón '+' y se ocultan tras elegir
                        _buildComposerOptionsTray(
                          isDark: isDark,
                          borderColor: borderColor,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                          willUseCanvas: willUseCanvas,
                        ),

                        // Mensajes rápidos sugeridos ("Explícame paso a paso", "Dame un truco", etc.)
                        _buildBottomQuickSuggestions(
                          isDark: isDark,
                          borderColor: borderColor,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                        ),

                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Botón '+' compacto que despliega y oculta Explicación / Rápido
                            Tooltip(
                              message: 'Opciones de modo IA',
                              child: InkWell(
                                key: const ValueKey('composer_plus_button'),
                                borderRadius: BorderRadius.circular(14),
                                onTap: () {
                                  setState(() {
                                    _showComposerOptions =
                                        !_showComposerOptions;
                                    if (_showComposerOptions) {
                                      _showSpecialtyBar = false;
                                    }
                                  });
                                },
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 180),
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: _showComposerOptions
                                            ? const Color(0xFF007CE6)
                                            : (isDark
                                                ? const Color(0xFF192642)
                                                : const Color(0xFFF2F6FC)),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: _showComposerOptions ||
                                                  willUseCanvas ||
                                                  (_useAdvancedModel &&
                                                      widget
                                                          .canUseAdvancedModel)
                                              ? const Color(0xFF00C6FF)
                                              : borderColor,
                                          width: _showComposerOptions ? 1.4 : 1,
                                        ),
                                      ),
                                      child: Center(
                                        child: AnimatedRotation(
                                          turns:
                                              _showComposerOptions ? 0.125 : 0,
                                          duration:
                                              const Duration(milliseconds: 180),
                                          child: Icon(
                                            LucideIcons.plus,
                                            size: 20,
                                            color: _showComposerOptions
                                                ? Colors.white
                                                : iconColor,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (!_showComposerOptions &&
                                        (willUseCanvas ||
                                            (_useAdvancedModel &&
                                                widget.canUseAdvancedModel)))
                                      Positioned(
                                        right: -2,
                                        top: -2,
                                        child: Container(
                                          width: 10,
                                          height: 10,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF00C6FF),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: surfaceColor,
                                              width: 1.5,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                key: const ValueKey('chat_input_field'),
                                controller: _inputController,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _sendPrompt(),
                                style: TextStyle(
                                  fontSize: 14.5,
                                  color: textPrimary,
                                ),
                                decoration: InputDecoration(
                                  hintText: willUseCanvas
                                      ? '¿Qué quieres que KAI dibuje de ${_selectedSpecialty.shortLabel}?'
                                      : 'Pregúntale a KAI sobre ${_selectedSpecialty.shortLabel}...',
                                  hintStyle: TextStyle(
                                    fontSize: 13.5,
                                    color: textSecondary,
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 11,
                                  ),
                                  filled: true,
                                  fillColor: isDark
                                      ? const Color(0xFF192642)
                                      : const Color(0xFFF2F6FC),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(18),
                                    borderSide: BorderSide(color: borderColor),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(18),
                                    borderSide: BorderSide(color: borderColor),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(18),
                                    borderSide: const BorderSide(
                                      color: Color(0xFF00C6FF),
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 42,
                              height: 42,
                              child: FilledButton(
                                key: const ValueKey('chat_send_button'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF007CE6),
                                  foregroundColor: Colors.white,
                                  padding: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                onPressed:
                                    _isTyping ? null : () => _sendPrompt(),
                                child: const Icon(LucideIcons.send, size: 17),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UserBubble extends StatelessWidget {
  final String text;

  const _UserBubble({required this.text});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12, left: 48),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: const BoxDecoration(
          color: Color(0xFF007CE6),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(16),
            bottomRight: Radius.circular(4),
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14.5,
            height: 1.4,
          ),
        ),
      ),
    );
  }
}

class _TutorBubble extends StatelessWidget {
  final AiRichMessage message;
  final bool isPhone;
  final bool isDark;
  final String specialtyLabel;
  final String? questionPrompt;
  final VoidCallback? onConvertToCanvas;
  final bool canUseActionShortcuts;
  final void Function(ChatActionShortcut action)? onActionShortcutTap;
  final double bottomMargin;

  const _TutorBubble({
    required this.message,
    required this.isPhone,
    required this.isDark,
    required this.specialtyLabel,
    this.questionPrompt,
    this.onConvertToCanvas,
    this.canUseActionShortcuts = false,
    this.onActionShortcutTap,
    this.bottomMargin = 14,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        width: isPhone ? double.infinity : null,
        margin: EdgeInsets.only(bottom: bottomMargin, right: isPhone ? 0 : 16),
        padding: EdgeInsets.all(isPhone ? 10 : 14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF111827) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? const Color(0xFF1F2937) : const Color(0xFFE5E7EB),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  message.hasCanvas
                      ? LucideIcons.clapperboard
                      : LucideIcons.bot,
                  size: 13.5,
                  color: isDark
                      ? const Color(0xFF00B4D8)
                      : const Color(0xFF0077B6),
                ),
                const SizedBox(width: 6),
                Text(
                  'KAI · $specialtyLabel',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF4B5563),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            AiRichMessageView(
              message: message,
              questionPrompt: questionPrompt,
              onConvertToCanvas: onConvertToCanvas,
              canUseActionShortcuts: canUseActionShortcuts,
              onActionShortcutTap: onActionShortcutTap,
            ),
          ],
        ),
      ),
    );
  }
}

class _AiDisclaimerNote extends StatelessWidget {
  final bool isDark;
  final double leftInset;

  const _AiDisclaimerNote({
    required this.isDark,
    required this.leftInset,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        top: 6,
        left: leftInset,
        right: 16,
        bottom: 14,
      ),
      child: Semantics(
        liveRegion: false,
        child: Text(
          ChatTutorScreen.aiDisclaimerText,
          textAlign: TextAlign.left,
          style: TextStyle(
            fontFamily: 'Georgia',
            fontFamilyFallback: const ['Times New Roman', 'serif'],
            fontSize: 12,
            fontWeight: FontWeight.w400,
            height: 1.3,
            color: isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280),
          ),
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  final bool isVisualMode;
  final bool isDark;

  const _TypingIndicator({required this.isVisualMode, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF111827) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? const Color(0xFF1F2937) : const Color(0xFFE5E7EB),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Color(0xFF2563EB),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              isVisualMode
                  ? 'Preparando tu pizarra visual...'
                  : 'KAI está pensando...',
              style: TextStyle(
                fontSize: 13,
                color:
                    isDark ? const Color(0xFFCBD5E1) : const Color(0xFF4B5563),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
