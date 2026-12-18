import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/ai_response_model.dart';
import '../painters/canvas_scene_painter.dart';
import '../registry/svg_asset_registry.dart';
import '../services/canvas_narration_service.dart';
import '../services/canvas_playback_settings.dart';
import '../services/canvas_sfx_service.dart';
import '../services/user_avatar_preference_service.dart';
import '../utils/easy_json_normalizer.dart';
import 'animated_character_widget.dart';

/// Widget reutilizable del **Lienzo IA Interactivo (Ultraligero para gama baja)**.
///
/// Optimizaciones clave:
/// - **Cero CPU/GPU en reposo**: el bucle de animación solo corre mientras el
///   reproductor está en `Reproducir`; al pausar o finalizar se detiene por completo.
/// - **`RepaintBoundary` + caché de SVG**: evita re-parsear SVGs en cada frame y
///   aísla el repintado del `ListView` del chat.
/// - **Vista dual (`Video` ↔ `Tarjetas ListView`)**: permite recorrer las escenas
///   en formato reproductor interactivo o en una lista ultraligera de tarjetas.
/// - **Presentación ampliada a ancho completo en teléfono**: al pulsar **Agrandar**,
///   ocupa el 100% del ancho de pantalla sin márgenes desperdiciados.
class AiCanvasWidget extends StatefulWidget {
  final CanvasScene scene;
  final bool allowFullscreen;
  final bool allowVerticalMode;
  final bool isExpanded;
  final bool edgeToEdge;
  final int initialFrameIndex;
  final String? questionSummary;
  final String? examTip;
  final String? keyFormula;

  const AiCanvasWidget({
    super.key,
    required this.scene,
    this.allowFullscreen = true,
    this.allowVerticalMode = true,
    this.isExpanded = false,
    this.edgeToEdge = false,
    this.initialFrameIndex = 0,
    this.questionSummary,
    this.examTip,
    this.keyFormula,
  });

  @override
  State<AiCanvasWidget> createState() => _AiCanvasWidgetState();
}

class _AiCanvasWidgetState extends State<AiCanvasWidget>
    with TickerProviderStateMixin {
  static int _playerCounter = 0;
  late final String _ownerId = 'canvas_player_${++_playerCounter}';

  late int _currentIndex;
  late AnimationController _progressController;
  late AnimationController _loopController;
  late AnimationController _sceneEntryController;
  late AnimationController _resultBounceController;
  late Animation<double> _sceneEntryCurve;
  late Animation<double> _resultBounceCurve;

  Timer? _popSfxTimer;

  bool _isPlaying = false;
  late bool _voiceEnabled;
  late bool _showSubtitles;
  bool _isSpeakingNow = false;
  bool _waitingSpeechToAdvance = false;
  int _activeSpeechSession = 0;
  late double _speed;

  List<CanvasFrame> get _frames => widget.scene.frames;
  bool get _isMultiFrame => _frames.length > 1;
  bool get _isFinalScene =>
      _frames.isNotEmpty && _currentIndex == _frames.length - 1;
  CanvasFrame get _activeFrame =>
      _frames.isEmpty ? const CanvasFrame(id: 'empty') : _frames[_currentIndex];

  @override
  void initState() {
    super.initState();
    final playbackSettings = CanvasPlaybackSettings.instance;
    _voiceEnabled = playbackSettings.voiceEnabled;
    _showSubtitles = playbackSettings.subtitlesEnabled;
    _speed = playbackSettings.speed;
    playbackSettings.voiceEnabledNotifier.addListener(_onPlaybackSettingsChanged);
    playbackSettings.subtitlesEnabledNotifier.addListener(_onPlaybackSettingsChanged);
    playbackSettings.speedNotifier.addListener(_onPlaybackSettingsChanged);

    _currentIndex = widget.initialFrameIndex.clamp(
      0,
      math.max(0, _frames.length - 1),
    );
    _progressController = AnimationController(
      vsync: this,
      duration: _durationForFrame(_activeFrame),
    )..addStatusListener(_handleProgressStatus);

    // Ciclo continuo de 60fps para personajes animados, ondas y partículas
    _loopController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    // Transición suave de entrada por escena (450ms, Curves.easeOutCubic)
    _sceneEntryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _sceneEntryCurve = CurvedAnimation(
      parent: _sceneEntryController,
      curve: Curves.easeOutCubic,
    );

    // Rebote elástico en la escena final (Curves.elasticOut) para el resultado
    _resultBounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _resultBounceCurve = Tween<double>(begin: 0.62, end: 1.0).animate(
      CurvedAnimation(
        parent: _resultBounceController,
        curve: Curves.elasticOut,
      ),
    );

    _triggerSceneEntry(isTransition: false);

    if (_isMultiFrame && widget.scene.autoPlay) {
      _isPlaying = true;
      _loopController.repeat();
      _progressController.forward(from: 0);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        CanvasNarrationService.instance.claimPlayback(
          _ownerId,
          onEvicted: _onEvictedByAnotherPlayer,
        );
      });
    } else {
      // En modo estático/pausado NO corre el bucle 60fps para ahorrar CPU y batería.
      _loopController.value = 0.0;
    }
  }

  void _triggerSceneEntry({required bool isTransition}) {
    _popSfxTimer?.cancel();
    _sceneEntryController.forward(from: 0.0);

    if (_isFinalScene) {
      _resultBounceController.forward(from: 0.0);
    } else {
      _resultBounceController.value = 1.0;
    }

    if (isTransition) {
      CanvasSfxService.instance.playWhoosh();
    }

    if (_isFinalScene && isTransition) {
      _popSfxTimer = Timer(const Duration(milliseconds: 160), () {
        if (!mounted) return;
        CanvasSfxService.instance.playChime();
      });
    } else if (isTransition) {
      _popSfxTimer = Timer(const Duration(milliseconds: 110), () {
        if (!mounted) return;
        CanvasSfxService.instance.playPop();
      });
    }
  }

  void _onEvictedByAnotherPlayer() {
    if (!mounted) return;
    _progressController.stop();
    _loopController.stop();
    _waitingSpeechToAdvance = false;
    _isPlaying = false;
    _isSpeakingNow = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(covariant AiCanvasWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scene != widget.scene) {
      CanvasNarrationService.instance.stop();
      _currentIndex = 0;
      _isSpeakingNow = false;
      _waitingSpeechToAdvance = false;
      _progressController.duration = _durationForFrame(_activeFrame);
      _triggerSceneEntry(isTransition: false);
      if (_isMultiFrame && widget.scene.autoPlay) {
        _isPlaying = true;
        _progressController.forward(from: 0);
      } else {
        _isPlaying = false;
        _progressController.stop();
        _progressController.value = 0;
      }
    }
  }

  void _onPlaybackSettingsChanged() {
    if (!mounted) return;
    final settings = CanvasPlaybackSettings.instance;
    final nextVoice = settings.voiceEnabled;
    final nextSubtitles = settings.subtitlesEnabled;
    final nextSpeed = settings.speed;

    final voiceTurnedOff = _voiceEnabled && !nextVoice;
    final speedChanged = (_speed - nextSpeed).abs() > 0.01;

    setState(() {
      _voiceEnabled = nextVoice;
      _showSubtitles = nextSubtitles;
      _speed = nextSpeed;
      if (voiceTurnedOff) {
        _isSpeakingNow = false;
        _waitingSpeechToAdvance = false;
      }
    });

    if (voiceTurnedOff) {
      CanvasNarrationService.instance.stop();
    }
    if (speedChanged) {
      _progressController.duration = _durationForFrame(_activeFrame);
      if (_isPlaying) {
        _progressController.forward();
      }
    }
  }

  @override
  void dispose() {
    final playbackSettings = CanvasPlaybackSettings.instance;
    playbackSettings.voiceEnabledNotifier.removeListener(_onPlaybackSettingsChanged);
    playbackSettings.subtitlesEnabledNotifier.removeListener(_onPlaybackSettingsChanged);
    playbackSettings.speedNotifier.removeListener(_onPlaybackSettingsChanged);
    _popSfxTimer?.cancel();
    CanvasNarrationService.instance.releasePlayback(_ownerId);
    _progressController.removeStatusListener(_handleProgressStatus);
    _progressController.dispose();
    _loopController.dispose();
    _sceneEntryController.dispose();
    _resultBounceController.dispose();
    super.dispose();
  }

  Duration _durationForFrame(CanvasFrame frame) {
    final words = frame.caption.trim().isEmpty
        ? 0
        : frame.caption.trim().split(RegExp(r'\s+')).length;
    final estimatedMs = math.max(frame.durationMs, words * 450 + 1300);
    final ms = (estimatedMs / _speed).round().clamp(1600, 14000);
    return Duration(milliseconds: ms);
  }

  Future<void> _speakActiveFrame() async {
    if (!_voiceEnabled) return;
    final caption = _activeFrame.caption;
    if (caption.isEmpty) return;

    final spokenIndex = _currentIndex;
    _waitingSpeechToAdvance = false;

    final session = await CanvasNarrationService.instance.speak(
      caption,
      ownerId: _ownerId,
      speed: _speed,
      onStart: () {
        if (!mounted || spokenIndex != _currentIndex) return;
        setState(() => _isSpeakingNow = true);
      },
      onComplete: () {
        if (!mounted || spokenIndex != _currentIndex) return;
        setState(() => _isSpeakingNow = false);
        if (_waitingSpeechToAdvance && _isPlaying) {
          _waitingSpeechToAdvance = false;
          _advanceToNextFrame();
        }
      },
    );
    _activeSpeechSession = session;
  }

  void _handleProgressStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !_isPlaying) return;
    if (_voiceEnabled &&
        (_isSpeakingNow || CanvasNarrationService.instance.isBusy)) {
      _waitingSpeechToAdvance = true;
      final guardSession = _activeSpeechSession;
      Future<void>.delayed(const Duration(seconds: 7), () {
        if (!mounted) return;
        if (_waitingSpeechToAdvance &&
            _isPlaying &&
            _activeSpeechSession == guardSession) {
          _waitingSpeechToAdvance = false;
          _advanceToNextFrame();
        }
      });
      return;
    }
    _advanceToNextFrame();
  }

  void _advanceToNextFrame() {
    if (_currentIndex < _frames.length - 1) {
      setState(() => _currentIndex++);
      _triggerSceneEntry(isTransition: true);
      _progressController.duration = _durationForFrame(_activeFrame);
      _progressController.forward(from: 0);
      _speakActiveFrame();
    } else {
      _loopController.stop();
      setState(() => _isPlaying = false);
    }
  }

  void _togglePlayPause() {
    CanvasNarrationService.instance.markUserInteraction();
    CanvasSfxService.instance.markUserInteraction();
    if (!_isMultiFrame) {
      CanvasNarrationService.instance.claimPlayback(
        _ownerId,
        onEvicted: _onEvictedByAnotherPlayer,
      );
      _triggerSceneEntry(isTransition: true);
      _speakActiveFrame();
      return;
    }
    if (_isPlaying) {
      _progressController.stop();
      _loopController.stop();
      _waitingSpeechToAdvance = false;
      CanvasNarrationService.instance.releasePlayback(_ownerId);
      setState(() {
        _isPlaying = false;
        _isSpeakingNow = false;
      });
    } else {
      CanvasNarrationService.instance.claimPlayback(
        _ownerId,
        onEvicted: _onEvictedByAnotherPlayer,
      );
      if (!_loopController.isAnimating) _loopController.repeat();
      if (_currentIndex >= _frames.length - 1 &&
          _progressController.value >= 0.99) {
        _currentIndex = 0;
        _progressController.value = 0;
        _triggerSceneEntry(isTransition: true);
      } else {
        CanvasSfxService.instance.playPop();
      }
      _waitingSpeechToAdvance = false;
      _progressController.duration = _durationForFrame(_activeFrame);
      setState(() => _isPlaying = true);
      _progressController.forward();
      _speakActiveFrame();
    }
  }

  void _goToFrame(int index, {bool keepPlaying = false}) {
    if (_frames.isEmpty) return;
    CanvasNarrationService.instance.markUserInteraction();
    CanvasSfxService.instance.markUserInteraction();
    final target = index.clamp(0, _frames.length - 1);
    CanvasNarrationService.instance.claimPlayback(
      _ownerId,
      onEvicted: _onEvictedByAnotherPlayer,
    );
    CanvasNarrationService.instance.stop();
    final shouldPlay = keepPlaying && _isMultiFrame;
    if (shouldPlay) {
      if (!_loopController.isAnimating) _loopController.repeat();
    } else {
      _loopController.stop();
    }
    setState(() {
      _currentIndex = target;
      _isPlaying = shouldPlay;
      _isSpeakingNow = false;
      _waitingSpeechToAdvance = false;
    });
    _triggerSceneEntry(isTransition: true);
    _progressController.stop();
    _progressController.duration = _durationForFrame(_activeFrame);
    if (_isPlaying) {
      _progressController.forward(from: 0);
    } else {
      _progressController.value = 0;
    }
    if (_voiceEnabled) {
      _speakActiveFrame();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_frames.isEmpty) return const SizedBox.shrink();

    final frame = _activeFrame;
    final frameScene = widget.scene.forFrame(frame);
    final isAtEnd =
        !_isPlaying &&
        _currentIndex == _frames.length - 1 &&
        _progressController.value >= 0.99;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardSurface = isDark ? const Color(0xFF11141C) : Colors.white;
    final headerSurface =
        isDark ? const Color(0xFF161A24) : const Color(0xFFF9FAFB);
    final controlsSurface =
        isDark ? const Color(0xFF161A24) : const Color(0xFFF8FAFC);
    final hairline =
        isDark ? const Color(0x24EEF0F5) : const Color(0xFFE5E7EB);
    final textPrimary =
        isDark ? const Color(0xFFEEF0F5) : const Color(0xFF111827);
    final accentColor =
        isDark ? const Color(0xFF00B4D8) : const Color(0xFF0077B6);

    final borderRadius = widget.edgeToEdge
        ? BorderRadius.zero
        : BorderRadius.circular(14);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: widget.isExpanded ? double.infinity : 560,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: cardSurface,
          borderRadius: borderRadius,
          border: widget.edgeToEdge
              ? Border.symmetric(
                  horizontal: BorderSide(color: hairline),
                )
              : Border.all(color: hairline),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          // 1) Encabezado minimalista de una sola fila (título + Escena X/Y + icono agrandar)
          if (!widget.isExpanded)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: headerSurface,
                border: Border(bottom: BorderSide(color: hairline)),
              ),
              child: Row(
                children: [
                  Icon(
                    _isMultiFrame
                        ? LucideIcons.clapperboard
                        : LucideIcons.layoutGrid,
                    size: 14,
                    color: accentColor,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      widget.scene.title,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (_isMultiFrame) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(
                          alpha: isDark ? 0.16 : 0.10,
                        ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Escena ${_currentIndex + 1}/${_frames.length}',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: accentColor,
                        ),
                      ),
                    ),
                  ],
                  if (widget.allowFullscreen) ...[
                    const SizedBox(width: 6),
                    Tooltip(
                      message: 'Agrandar presentación',
                      child: InkWell(
                        key: const ValueKey('canvas_expand_button'),
                        onTap: () => _openFullscreen(context),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(
                              alpha: isDark ? 0.16 : 0.10,
                            ),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: accentColor.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Icon(
                            LucideIcons.maximize2,
                            size: 13.5,
                            color: accentColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

          // 2) Lienzo interactivo
          GestureDetector(
              onTap: _togglePlayPause,
              onHorizontalDragEnd: _isMultiFrame
                  ? (details) {
                      final v = details.primaryVelocity ?? 0;
                      if (v < -180 && _currentIndex < _frames.length - 1) {
                        _goToFrame(_currentIndex + 1);
                      } else if (v > 180 && _currentIndex > 0) {
                        _goToFrame(_currentIndex - 1);
                      }
                    }
                  : null,
              child: ColoredBox(
                color: frameScene.backgroundColor,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_isMultiFrame)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 6, 10, 2),
                        child: AnimatedBuilder(
                          animation: _progressController,
                          builder: (context, _) {
                            return Row(
                              children: [
                                for (int i = 0; i < _frames.length; i++) ...[
                                  if (i > 0) const SizedBox(width: 5),
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () =>
                                          _goToFrame(i, keepPlaying: _isPlaying),
                                      behavior: HitTestBehavior.opaque,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 3,
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(999),
                                          child: LinearProgressIndicator(
                                            minHeight: 3.5,
                                            backgroundColor:
                                                const Color(0xFF94A3B8)
                                                    .withValues(alpha: 0.35),
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                              i == _currentIndex
                                                  ? const Color(0xFF2563EB)
                                                  : const Color(0xFF60A5FA),
                                            ),
                                            value: i < _currentIndex
                                                ? 1.0
                                                : i == _currentIndex
                                                    ? (_isPlaying
                                                        ? _progressController
                                                            .value
                                                        : math.max(
                                                            0.18,
                                                            _progressController
                                                                .value,
                                                          ))
                                                    : 0.0,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                      ),
                    if (frame.formula != null && frame.formula!.trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 4, 10, 4),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF111827)
                                  .withValues(alpha: 0.90),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              frame.formula!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF93C5FD),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    RepaintBoundary(
                      child: AspectRatio(
                        aspectRatio: widget.scene.width / widget.scene.height,
                        child: _AnimatedCanvasViewport(
                          scene: frameScene,
                          frameKey: '${frame.id}_$_currentIndex',
                          loopAnimation: _loopController,
                          entryAnimation: _sceneEntryCurve,
                          resultBounceAnimation: _resultBounceCurve,
                          currentIndex: _currentIndex,
                          totalFrames: _frames.length,
                          isFinalScene: _isFinalScene,
                          isSpeaking: _isSpeakingNow,
                        ),
                      ),
                    ),
                    if (_showSubtitles && frame.caption.isNotEmpty)
                      IgnorePointer(
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
                          color: Colors.black.withValues(alpha: 0.14),
                          child: Center(
                            child: Container(
                              constraints: const BoxConstraints(maxWidth: 680),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF111827)
                                    .withValues(alpha: 0.84),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (_isSpeakingNow) ...[
                                    const Icon(
                                      LucideIcons.audioLines,
                                      size: 13,
                                      color: Color(0xFF34D399),
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  Flexible(
                                    child: Text(
                                      frame.caption,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12.2,
                                        height: 1.3,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

          // 3) Controles mínimos de reproducción: Reproducir, Atrás y Adelante
          // (Voz, SFX, CC y velocidad se configuran desde el menú de opciones)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: controlsSurface,
              border: Border(top: BorderSide(color: hairline)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_isMultiFrame)
                  IconButton(
                    tooltip: 'Escena anterior',
                    visualDensity: VisualDensity.compact,
                    color: textPrimary,
                    onPressed: _currentIndex > 0
                        ? () => _goToFrame(_currentIndex - 1)
                        : null,
                    icon: const Icon(LucideIcons.skipBack, size: 17),
                  ),
                if (_isMultiFrame) const SizedBox(width: 6),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    backgroundColor: accentColor.withValues(
                      alpha: isDark ? 0.18 : 0.12,
                    ),
                    foregroundColor: accentColor,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: _togglePlayPause,
                  icon: Icon(
                    _isPlaying
                        ? LucideIcons.pause
                        : isAtEnd
                            ? LucideIcons.rotateCcw
                            : LucideIcons.play,
                    size: 14,
                  ),
                  label: Text(
                    _isPlaying
                        ? 'Pausar'
                        : isAtEnd
                            ? 'Repetir'
                            : 'Reproducir',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (_isMultiFrame) const SizedBox(width: 6),
                if (_isMultiFrame)
                  IconButton(
                    tooltip: 'Escena siguiente',
                    visualDensity: VisualDensity.compact,
                    color: textPrimary,
                    onPressed: _currentIndex < _frames.length - 1
                        ? () => _goToFrame(_currentIndex + 1)
                        : null,
                    icon: const Icon(LucideIcons.skipForward, size: 17),
                  ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }

  // ignore: unused_element
  void _openVerticalReelsMode(BuildContext context) {
    if (_isPlaying) {
      _togglePlayPause();
    } else {
      CanvasNarrationService.instance.stop();
    }
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Modo Vertical 9:16',
      barrierColor: const Color(0xFF020617).withValues(alpha: 0.92),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, _, _) {
        return _VerticalReelsStudioOverlay(
          scene: widget.scene,
          initialFrameIndex: _currentIndex,
          questionSummary: widget.questionSummary,
          examTip: widget.examTip,
          keyFormula: widget.keyFormula,
        );
      },
    );
  }

  void _openFullscreen(BuildContext context) {
    if (_isPlaying) {
      _togglePlayPause();
    } else {
      CanvasNarrationService.instance.stop();
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (ctx) => _FullscreenPresentationPage(
          scene: widget.scene,
          initialFrameIndex: _currentIndex,
          allowVerticalMode: widget.allowVerticalMode,
          questionSummary: widget.questionSummary,
          examTip: widget.examTip,
          keyFormula: widget.keyFormula,
        ),
      ),
    );
  }
}

/// Presentación ampliada a **ancho completo de pantalla** en teléfono (sin
/// márgenes laterales desperdiciados) y centrada limpia en pantallas grandes.
class _FullscreenPresentationPage extends StatelessWidget {
  final CanvasScene scene;
  final int initialFrameIndex;
  final bool allowVerticalMode;
  final String? questionSummary;
  final String? examTip;
  final String? keyFormula;

  const _FullscreenPresentationPage({
    required this.scene,
    required this.initialFrameIndex,
    required this.allowVerticalMode,
    this.questionSummary,
    this.examTip,
    this.keyFormula,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isPhone = screenWidth < 680;

    return Scaffold(
      key: const ValueKey('fullscreen_presentation_page'),
      backgroundColor: isPhone ? Colors.white : const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF111827),
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 52,
        titleSpacing: 12,
        leading: IconButton(
          tooltip: 'Cerrar presentación',
          icon: const Icon(LucideIcons.arrowLeft, size: 20),
          onPressed: () {
            CanvasNarrationService.instance.stop();
            Navigator.of(context).pop();
          },
        ),
        title: Text(
          scene.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Color(0xFF111827),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Cerrar',
            icon: const Icon(LucideIcons.x, size: 20),
            onPressed: () {
              CanvasNarrationService.instance.stop();
              Navigator.of(context).pop();
            },
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: Color(0xFFE5E7EB)),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: isPhone
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isPhone ? double.infinity : 920,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    key: const ValueKey('fullscreen_canvas_slot'),
                    width: double.infinity,
                    child: AiCanvasWidget(
                      scene: scene,
                      allowFullscreen: false,
                      allowVerticalMode: allowVerticalMode,
                      isExpanded: true,
                      edgeToEdge: isPhone,
                      initialFrameIndex: initialFrameIndex,
                      questionSummary: questionSummary,
                      examTip: examTip,
                      keyFormula: keyFormula,
                    ),
                  ),
                  if ((keyFormula != null && keyFormula!.trim().isNotEmpty) ||
                      (examTip != null && examTip!.trim().isNotEmpty))
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (keyFormula != null &&
                              keyFormula!.trim().isNotEmpty) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFFDBEAFE),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    LucideIcons.sigma,
                                    size: 16,
                                    color: Color(0xFF2563EB),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      keyFormula!,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF111827),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                          if (examTip != null && examTip!.trim().isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFBEB),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFFFDE68A),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    LucideIcons.lightbulb,
                                    size: 15,
                                    color: Color(0xFFD97706),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      examTip!,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        height: 1.35,
                                        color: Color(0xFF92400E),
                                      ),
                                    ),
                                  ),
                                ],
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
      ),
    );
  }
}

/// Estudio Vertical `9:16` (`380 × 675`) listo para grabar pantalla y subir a
/// TikTok / Reels / YouTube Shorts sin cajas de chat ni distracciones.
class _VerticalReelsStudioOverlay extends StatefulWidget {
  final CanvasScene scene;
  final int initialFrameIndex;
  final String? questionSummary;
  final String? examTip;
  final String? keyFormula;

  const _VerticalReelsStudioOverlay({
    required this.scene,
    required this.initialFrameIndex,
    this.questionSummary,
    this.examTip,
    this.keyFormula,
  });

  @override
  State<_VerticalReelsStudioOverlay> createState() =>
      _VerticalReelsStudioOverlayState();
}

class _VerticalReelsStudioOverlayState extends State<_VerticalReelsStudioOverlay>
    with TickerProviderStateMixin {
  static int _reelsCounter = 0;
  late final String _ownerId = 'reels_player_${++_reelsCounter}';

  late int _currentIndex;
  late AnimationController _progressController;
  late AnimationController _loopController;
  late AnimationController _entryController;
  late AnimationController _bounceController;
  late Animation<double> _entryCurve;
  late Animation<double> _bounceCurve;

  Timer? _popTimer;
  bool _isPlaying = false;
  bool _voiceEnabled = true;
  bool _isSpeakingNow = false;
  bool _waitingSpeech = false;
  int _speechSession = 0;

  List<CanvasFrame> get _frames => widget.scene.frames;
  bool get _isMultiFrame => _frames.length > 1;
  bool get _isFinalScene =>
      _frames.isNotEmpty && _currentIndex == _frames.length - 1;
  CanvasFrame get _activeFrame =>
      _frames.isEmpty ? const CanvasFrame(id: 'empty') : _frames[_currentIndex];

  @override
  void initState() {
    super.initState();
    _voiceEnabled = CanvasPlaybackSettings.instance.voiceEnabled;
    _currentIndex = widget.initialFrameIndex.clamp(
      0,
      math.max(0, _frames.length - 1),
    );
    _progressController = AnimationController(
      vsync: this,
      duration: _durationForFrame(_activeFrame),
    )..addStatusListener(_handleProgressStatus);

    _loopController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _entryCurve = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOutCubic,
    );

    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _bounceCurve = Tween<double>(begin: 0.62, end: 1.0).animate(
      CurvedAnimation(parent: _bounceController, curve: Curves.elasticOut),
    );

    _triggerEntry(isTransition: false);
  }

  @override
  void dispose() {
    _popTimer?.cancel();
    CanvasNarrationService.instance.releasePlayback(_ownerId);
    _progressController.removeStatusListener(_handleProgressStatus);
    _progressController.dispose();
    _loopController.dispose();
    _entryController.dispose();
    _bounceController.dispose();
    super.dispose();
  }

  Duration _durationForFrame(CanvasFrame frame) {
    final words = frame.caption.trim().isEmpty
        ? 0
        : frame.caption.trim().split(RegExp(r'\s+')).length;
    final ms = math.max(frame.durationMs, words * 450 + 1300).clamp(1800, 14000);
    return Duration(milliseconds: ms);
  }

  void _triggerEntry({required bool isTransition}) {
    _popTimer?.cancel();
    _entryController.forward(from: 0);
    if (_isFinalScene) {
      _bounceController.forward(from: 0);
    } else {
      _bounceController.value = 1.0;
    }
    if (isTransition) {
      CanvasSfxService.instance.playWhoosh();
      _popTimer = Timer(Duration(milliseconds: _isFinalScene ? 160 : 110), () {
        if (!mounted) return;
        if (_isFinalScene) {
          CanvasSfxService.instance.playChime();
        } else {
          CanvasSfxService.instance.playPop();
        }
      });
    }
  }

  void _handleProgressStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !_isPlaying) return;
    if (_voiceEnabled &&
        (_isSpeakingNow || CanvasNarrationService.instance.isBusy)) {
      _waitingSpeech = true;
      final guard = _speechSession;
      Future<void>.delayed(const Duration(seconds: 7), () {
        if (mounted && _waitingSpeech && _isPlaying && _speechSession == guard) {
          _waitingSpeech = false;
          _advance();
        }
      });
      return;
    }
    _advance();
  }

  void _advance() {
    if (_currentIndex < _frames.length - 1) {
      setState(() => _currentIndex++);
      _triggerEntry(isTransition: true);
      _progressController.duration = _durationForFrame(_activeFrame);
      _progressController.forward(from: 0);
      _speak();
    } else {
      setState(() => _isPlaying = false);
    }
  }

  Future<void> _speak() async {
    if (!_voiceEnabled || _activeFrame.caption.isEmpty) return;
    final idx = _currentIndex;
    _waitingSpeech = false;
    _speechSession = await CanvasNarrationService.instance.speak(
      _activeFrame.caption,
      ownerId: _ownerId,
      onStart: () {
        if (mounted && idx == _currentIndex) {
          setState(() => _isSpeakingNow = true);
        }
      },
      onComplete: () {
        if (mounted && idx == _currentIndex) {
          setState(() => _isSpeakingNow = false);
          if (_waitingSpeech && _isPlaying) {
            _waitingSpeech = false;
            _advance();
          }
        }
      },
    );
  }

  void _togglePlay() {
    CanvasNarrationService.instance.markUserInteraction();
    CanvasSfxService.instance.markUserInteraction();
    if (_isPlaying) {
      _progressController.stop();
      CanvasNarrationService.instance.releasePlayback(_ownerId);
      setState(() {
        _isPlaying = false;
        _isSpeakingNow = false;
      });
    } else {
      CanvasNarrationService.instance.claimPlayback(
        _ownerId,
        onEvicted: () {
          if (mounted) setState(() => _isPlaying = false);
        },
      );
      if (_currentIndex >= _frames.length - 1 &&
          _progressController.value >= 0.99) {
        _currentIndex = 0;
        _progressController.value = 0;
        _triggerEntry(isTransition: true);
      }
      _progressController.duration = _durationForFrame(_activeFrame);
      setState(() => _isPlaying = true);
      _progressController.forward();
      _speak();
    }
  }

  void _goTo(int index) {
    CanvasNarrationService.instance.markUserInteraction();
    CanvasSfxService.instance.markUserInteraction();
    CanvasNarrationService.instance.stop();
    setState(() {
      _currentIndex = index.clamp(0, _frames.length - 1);
      _isSpeakingNow = false;
      _waitingSpeech = false;
    });
    _triggerEntry(isTransition: true);
    _progressController.stop();
    _progressController.duration = _durationForFrame(_activeFrame);
    if (_isPlaying) {
      _progressController.forward(from: 0);
    } else {
      _progressController.value = 0;
    }
    _speak();
  }

  @override
  Widget build(BuildContext context) {
    final frame = _activeFrame;
    final frameScene = widget.scene.forFrame(frame);
    final headerText = (widget.questionSummary != null &&
            widget.questionSummary!.trim().isNotEmpty)
        ? widget.questionSummary!.trim()
        : widget.scene.title;
    final tipText = (widget.examTip != null && widget.examTip!.trim().isNotEmpty)
        ? widget.examTip!.trim()
        : (widget.keyFormula != null && widget.keyFormula!.trim().isNotEmpty
            ? 'Clave de examen: ${widget.keyFormula!.trim()}'
            : 'Domina cada paso visual y resuelve en segundos en el examen ESFM.');

    return Material(
      color: Colors.transparent,
      child: SafeArea(
        child: Column(
          children: [
            // Barra de estudio fuera del lienzo 9:16 (no ensucia el área de grabación)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          LucideIcons.smartphone,
                          size: 14,
                          color: Color(0xFF38BDF8),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'Modo Grabación 9:16 (TikTok / Reels)',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 12),
                        _StudioMiniButton(
                          icon: _isPlaying ? LucideIcons.pause : LucideIcons.play,
                          tooltip: _isPlaying ? 'Pausar' : 'Reproducir',
                          onTap: _togglePlay,
                        ),
                        if (_isMultiFrame) ...[
                          const SizedBox(width: 4),
                          _StudioMiniButton(
                            icon: LucideIcons.skipBack,
                            tooltip: 'Anterior',
                            onTap: _currentIndex > 0
                                ? () => _goTo(_currentIndex - 1)
                                : null,
                          ),
                          const SizedBox(width: 4),
                          _StudioMiniButton(
                            icon: LucideIcons.skipForward,
                            tooltip: 'Siguiente',
                            onTap: _currentIndex < _frames.length - 1
                                ? () => _goTo(_currentIndex + 1)
                                : null,
                          ),
                        ],
                        const SizedBox(width: 4),
                        _StudioMiniButton(
                          icon: _voiceEnabled
                              ? LucideIcons.volume2
                              : LucideIcons.volumeX,
                          tooltip: _voiceEnabled ? 'Silenciar voz' : 'Activar voz',
                          onTap: () {
                            setState(() => _voiceEnabled = !_voiceEnabled);
                            if (!_voiceEnabled) {
                              CanvasNarrationService.instance.stop();
                            }
                          },
                        ),
                        const SizedBox(width: 4),
                        ValueListenableBuilder<bool>(
                          valueListenable: CanvasSfxService.instance.enabledNotifier,
                          builder: (_, sfxOn, _) => _StudioMiniButton(
                            icon: sfxOn ? LucideIcons.music : LucideIcons.bellOff,
                            tooltip: sfxOn ? 'Silenciar SFX' : 'Activar SFX',
                            onTap: () => CanvasSfxService.instance.toggle(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _StudioMiniButton(
                          icon: LucideIcons.x,
                          tooltip: 'Cerrar modo 9:16',
                          onTap: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Contenedor vertical 9:16 exacto (380 × 675) centrado y escalable
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: Container(
                      key: const ValueKey('vertical_reels_frame'),
                      width: 380,
                      height: 675,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF0F172A), Color(0xFF1E1B4B)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.16),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF4F46E5).withValues(alpha: 0.28),
                            blurRadius: 36,
                            offset: const Offset(0, 14),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Progreso tipo Stories arriba
                          if (_isMultiFrame)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                              child: AnimatedBuilder(
                                animation: _progressController,
                                builder: (_, _) => Row(
                                  children: [
                                    for (int i = 0; i < _frames.length; i++) ...[
                                      if (i > 0) const SizedBox(width: 5),
                                      Expanded(
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(999),
                                          child: LinearProgressIndicator(
                                            minHeight: 3.5,
                                            backgroundColor: Colors.white
                                                .withValues(alpha: 0.22),
                                            valueColor:
                                                const AlwaysStoppedAnimation<Color>(
                                              Color(0xFF38BDF8),
                                            ),
                                            value: i < _currentIndex
                                                ? 1.0
                                                : i == _currentIndex
                                                    ? (_isPlaying
                                                        ? _progressController.value
                                                        : 0.35)
                                                    : 0.0,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),

                          // 1) Encabezado limpio con la pregunta resumida arriba
                          Padding(
                            padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 3.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF4F46E5),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: const Text(
                                        'ESFM • RESPUESTA VISUAL',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.6,
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                    if (_isMultiFrame)
                                      Text(
                                        '${_currentIndex + 1}/${_frames.length}',
                                        style: const TextStyle(
                                          color: Color(0xFF94A3B8),
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  headerText,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    height: 1.28,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // 2) Lienzo animado grande al centro
                          Expanded(
                            child: GestureDetector(
                              onTap: _togglePlay,
                              child: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 14),
                                decoration: BoxDecoration(
                                  color: frameScene.backgroundColor,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.28),
                                      blurRadius: 18,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Padding(
                                      padding: EdgeInsets.only(
                                        top: frame.formula != null ? 40 : 10,
                                        bottom: 58,
                                      ),
                                      child: _AnimatedCanvasViewport(
                                        scene: frameScene,
                                        frameKey: 'reels_${frame.id}_$_currentIndex',
                                        loopAnimation: _loopController,
                                        entryAnimation: _entryCurve,
                                        resultBounceAnimation: _bounceCurve,
                                        currentIndex: _currentIndex,
                                        totalFrames: _frames.length,
                                        isFinalScene: _isFinalScene,
                                        isSpeaking: _isSpeakingNow,
                                      ),
                                    ),
                                    if (frame.formula != null &&
                                        frame.formula!.trim().isNotEmpty)
                                      Positioned(
                                        top: 10,
                                        left: 12,
                                        right: 12,
                                        child: Center(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF0F172A),
                                              borderRadius: BorderRadius.circular(10),
                                              border: Border.all(
                                                color: const Color(0xFF38BDF8)
                                                    .withValues(alpha: 0.65),
                                              ),
                                            ),
                                            child: Text(
                                              frame.formula!,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Color(0xFF7DD3FC),
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    if (frame.caption.isNotEmpty)
                                      Positioned(
                                        left: 10,
                                        right: 10,
                                        bottom: 10,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 7,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF0F172A)
                                                .withValues(alpha: 0.84),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            frame.caption,
                                            textAlign: TextAlign.center,
                                            maxLines: 3,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12.5,
                                              height: 1.28,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // 3) "Truco de examen" destacado abajo
                          Container(
                            margin: const EdgeInsets.fromLTRB(14, 12, 14, 16),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFF59E0B),
                                width: 1.4,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFD97706),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    LucideIcons.lightbulb,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'TRUCO DE EXAMEN',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF92400E),
                                          letterSpacing: 0.6,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        tipText,
                                        maxLines: 5,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          height: 1.26,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF78350F),
                                        ),
                                      ),
                                    ],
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StudioMiniButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  const _StudioMiniButton({
    required this.icon,
    required this.tooltip,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: Icon(
            icon,
            size: 15,
            color: onTap == null ? Colors.white38 : Colors.white,
          ),
        ),
      ),
    );
  }
}

class _AnimatedCanvasViewport extends StatefulWidget {
  final CanvasScene scene;
  final String frameKey;
  final Animation<double> loopAnimation;
  final Animation<double> entryAnimation;
  final Animation<double> resultBounceAnimation;
  final int currentIndex;
  final int totalFrames;
  final bool isFinalScene;
  final bool isSpeaking;

  const _AnimatedCanvasViewport({
    required this.scene,
    required this.frameKey,
    required this.loopAnimation,
    required this.entryAnimation,
    required this.resultBounceAnimation,
    required this.currentIndex,
    required this.totalFrames,
    required this.isFinalScene,
    required this.isSpeaking,
  });

  @override
  State<_AnimatedCanvasViewport> createState() =>
      _AnimatedCanvasViewportState();
}

class _AnimatedCanvasViewportState extends State<_AnimatedCanvasViewport> {
  String? _inspectedNodeKey;
  String? _inspectedCaption;
  Timer? _inspectTimer;
  final Map<String, Widget> _svgCache = {};

  @override
  void didUpdateWidget(covariant _AnimatedCanvasViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.frameKey != widget.frameKey) {
      _inspectTimer?.cancel();
      _inspectedNodeKey = null;
      _inspectedCaption = null;
      if (_svgCache.length > 36) {
        _svgCache.clear();
      }
    }
  }

  Widget? _getCachedSvg(CanvasElement el) {
    final cacheKey =
        '${el.asset}|${el.color.toARGB32()}|${el.state ?? ''}|${el.frameStyle ?? ''}';
    final existing = _svgCache[cacheKey];
    if (existing != null) return existing;
    final svgString = SvgAssetRegistry.getSvgString(
      el.asset,
      primaryColor: el.color,
      state: el.state,
      frameStyle: el.frameStyle,
    );
    if (svgString == null) return null;
    final widget = SvgPicture.string(svgString, fit: BoxFit.contain);
    _svgCache[cacheKey] = widget;
    return widget;
  }

  @override
  void dispose() {
    _inspectTimer?.cancel();
    super.dispose();
  }

  void _handleInspectElement(CanvasElement el, String keyId) {
    CanvasSfxService.instance.markUserInteraction();
    CanvasSfxService.instance.playPop();
    _inspectTimer?.cancel();

    final parts = <String>[];
    if (el.label != null && el.label!.trim().isNotEmpty) {
      parts.add(el.label!.trim());
    }
    if (el.badge != null && el.badge!.trim().isNotEmpty) {
      parts.add('#${el.badge!.trim()}');
    }
    if (el.type == 'character') {
      final roleLabel = _friendlyRole(el.role);
      if (roleLabel != null &&
          (parts.isEmpty ||
              !parts.first.toLowerCase().contains(roleLabel.toLowerCase()))) {
        parts.add(roleLabel);
      }
    } else if (el.asset != null && el.asset!.trim().isNotEmpty) {
      final assetLabel = _friendlyAsset(el.asset!);
      if (parts.isEmpty ||
          !parts.first.toLowerCase().contains(assetLabel.toLowerCase())) {
        parts.add(assetLabel);
      }
    }

    final caption = parts.isEmpty ? 'Elemento interactivo' : parts.join(' • ');
    setState(() {
      _inspectedNodeKey = keyId;
      _inspectedCaption = caption;
    });
    _inspectTimer = Timer(const Duration(milliseconds: 2400), () {
      if (mounted) {
        setState(() {
          _inspectedNodeKey = null;
          _inspectedCaption = null;
        });
      }
    });
  }

  static String? _friendlyRole(String? role) {
    switch ((role ?? '').toLowerCase().trim()) {
      case 'teacher':
        return 'Docente';
      case 'student':
        return 'Estudiante';
      case 'scientist':
        return 'Ciencia';
      case 'graduate':
        return 'Egresado';
      case 'leader':
        return 'Líder';
      case 'doctor':
        return 'Salud';
      case 'artist':
        return 'Arte';
      case 'builder':
        return 'Constructor';
      default:
        return null;
    }
  }

  static String _friendlyAsset(String asset) {
    const names = {
      'flask': 'Matraz (Química)',
      'molecule': 'Molécula',
      'microscope': 'Microscopio',
      'dna': 'ADN',
      'thermometer': 'Termómetro',
      'ruler': 'Regla',
      'compass': 'Compás',
      'calculator': 'Calculadora',
      'prism': 'Prisma',
      'chart': 'Gráfico',
      'car': 'Automóvil',
      'bus': 'Autobús',
      'train': 'Tren',
      'bike': 'Bicicleta',
      'plane': 'Avión',
      'rocket': 'Cohete',
      'flag': 'Bandera',
      'mountain': 'Montaña',
      'map': 'Mapa',
      'scroll': 'Documento / Ley',
      'scales': 'Balanza',
      'chalkboard': 'Pizarra',
      'pencil': 'Lápiz',
      'medal': 'Medalla',
      'trophy': 'Trofeo',
      'school': 'Escuela',
      'book': 'Libro',
      'globe': 'Mundo',
      'brain': 'Mente',
      'lightbulb': 'Idea clave',
      'tree': 'Naturaleza',
      'atom': 'Átomo',
      'magnet': 'Imán',
      'money': 'Bolivianos (Bs)',
    };
    return names[asset.toLowerCase().trim()] ?? asset;
  }

  @override
  Widget build(BuildContext context) {
    final overlayElements = widget.scene.elements
        .where((e) => e.type == 'svg' || e.type == 'character')
        .toList();
    final hasExplicitCharacter =
        widget.scene.elements.any((e) => e.type == 'character');

    return AnimatedBuilder(
      animation: widget.entryAnimation,
      builder: (context, child) {
        final t = widget.entryAnimation.value.clamp(0.0, 1.0);
        final resolvedTransition = _resolveTransition(
          widget.scene.transition,
          widget.currentIndex,
        );
        return _applySceneTransition(
          transition: resolvedTransition,
          t: t,
          child: child!,
        );
      },
      child: LayoutBuilder(
      builder: (context, constraints) {
        final scale = math.min(
          constraints.maxWidth / widget.scene.width,
          constraints.maxHeight / widget.scene.height,
        );
        final offsetX = (constraints.maxWidth - widget.scene.width * scale) / 2;
        final offsetY =
            (constraints.maxHeight - widget.scene.height * scale) / 2;

        return AnimatedBuilder(
          animation: Listenable.merge([
            widget.loopAnimation,
            widget.entryAnimation,
            widget.resultBounceAnimation,
            UserAvatarPreferenceService.instance.avatarNotifier,
          ]),
          builder: (context, _) {
            final phase = widget.loopAnimation.value;
            final entryT = widget.entryAnimation.value;
            final bounceT =
                widget.isFinalScene ? widget.resultBounceAnimation.value : 1.0;
            final seenOverlayIds = <String, int>{};

            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: offsetX,
                  top: offsetY,
                  width: widget.scene.width * scale,
                  height: widget.scene.height * scale,
                  child: CustomPaint(
                    painter: CanvasScenePainter(
                      scene: widget.scene,
                      animationPhase: phase,
                      entryProgress: entryT,
                      resultBounceProgress: bounceT,
                      isFinalScene: widget.isFinalScene,
                    ),
                  ),
                ),
                for (int i = 0; i < overlayElements.length; i++)
                  () {
                    final el = overlayElements[i];
                    String? resolvedId = el.id;
                    if (resolvedId != null) {
                      final count = (seenOverlayIds[resolvedId] ?? 0) + 1;
                      seenOverlayIds[resolvedId] = count;
                      if (count > 1) {
                        resolvedId = '${resolvedId}_dup$count';
                      }
                    }
                    return _buildOverlayNode(
                      el,
                      scale,
                      offsetX: offsetX,
                      offsetY: offsetY,
                      phase: phase,
                      entryT: entryT,
                      bounceT: bounceT,
                      index: i,
                      totalOverlays: overlayElements.length,
                      resolvedId: resolvedId,
                    );
                  }(),
                // Modo Acompañante: en gráficos puros (Venn, Geometría, Tablas,
                // Gráficos) añade un pequeño personaje anfitrión en una esquina libre.
                if (!hasExplicitCharacter && widget.scene.elements.isNotEmpty)
                  _buildCompanionHost(
                    scale: scale,
                    offsetX: offsetX,
                    offsetY: offsetY,
                    phase: phase,
                    entryT: entryT,
                    bounceT: bounceT,
                  ),
                // Micro-animaciones entre escenas (destellos de transición + confeti final)
                if (entryT < 0.96 || (widget.isFinalScene && widget.totalFrames > 1))
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _SceneTransitionSparklesPainter(
                          entryT: entryT,
                          phase: phase,
                          isFinalScene: widget.isFinalScene && widget.totalFrames > 1,
                        ),
                      ),
                    ),
                  ),
                // Píldora interactiva al tocar cualquier personaje u objeto SVG
                if (_inspectedCaption != null)
                  Positioned(
                    top: 4,
                    right: 10,
                    child: IgnorePointer(
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 180),
                        opacity: 1,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E1B4B)
                                .withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: const Color(0xFF818CF8)
                                  .withValues(alpha: 0.65),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.18),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                LucideIcons.sparkles,
                                size: 11,
                                color: Color(0xFFFDE047),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _inspectedCaption!,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
      ),
    );
  }

  static String _resolveTransition(String raw, int frameIndex) {
    if (raw != 'auto' && raw.isNotEmpty) return raw;
    if (frameIndex == 0) return 'fade';
    const cycle = ['slide', 'zoom', 'slide_up', 'bounce', 'wipe'];
    return cycle[frameIndex % cycle.length];
  }

  Widget _applySceneTransition({
    required String transition,
    required double t,
    required Widget child,
  }) {
    if (t >= 0.999 || transition == 'none') return child;
    final opacity = t.clamp(0.0, 1.0);
    switch (transition) {
      case 'slide':
      case 'slide_left':
        return Opacity(
          opacity: opacity,
          child: FractionalTranslation(
            translation: Offset((1.0 - t) * 0.14, 0),
            child: child,
          ),
        );
      case 'slide_up':
        return Opacity(
          opacity: opacity,
          child: FractionalTranslation(
            translation: Offset(0, (1.0 - t) * 0.14),
            child: child,
          ),
        );
      case 'zoom':
        return Opacity(
          opacity: opacity,
          child: Transform.scale(
            scale: 0.90 + 0.10 * t,
            child: child,
          ),
        );
      case 'bounce':
        final spring = Curves.elasticOut.transform(t);
        return Opacity(
          opacity: opacity,
          child: Transform.scale(
            scale: 0.88 + 0.12 * spring,
            child: child,
          ),
        );
      case 'flip':
        final angle = (1.0 - t) * 0.35;
        return Opacity(
          opacity: opacity,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(angle),
            child: child,
          ),
        );
      case 'wipe':
      case 'curtain':
        return ClipRect(
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: t.clamp(0.05, 1.0),
            child: Opacity(opacity: opacity, child: child),
          ),
        );
      case 'fade':
      default:
        return Opacity(opacity: opacity, child: child);
    }
  }

  /// Determina la esquina inferior más despejada (izquierda o derecha) y dibuja
  /// al anfitrión animado con reacción contextual (`think`, `point`, `celebrate`).
  Widget _buildCompanionHost({
    required double scale,
    required double offsetX,
    required double offsetY,
    required double phase,
    required double entryT,
    required double bounceT,
  }) {
    const hostW = 34.0;
    const hostH = 50.0;
    final hasResultBadge =
        widget.scene.elements.any((e) => e.isResultBadge);
    final bottomOffset = hasResultBadge ? 36.0 : 8.0;
    final leftZone = Rect.fromLTWH(
      6,
      widget.scene.height - hostH - bottomOffset,
      hostW + 8,
      hostH + 4,
    );
    final rightZone = Rect.fromLTWH(
      widget.scene.width - hostW - 14,
      widget.scene.height - hostH - bottomOffset,
      hostW + 8,
      hostH + 4,
    );

    int countOverlaps(Rect zone) {
      int hits = 0;
      for (final el in widget.scene.elements) {
        // Ignora el rectángulo contenedor del universo Venn o líneas de suelo
        if (el.id == 'venn_universe' || el.type == 'line') continue;
        Rect r;
        if (el.type == 'circle' ||
            el.type == 'venn_circle' ||
            el.type == 'pie_chart' ||
            el.type == 'radar_chart' ||
            el.type == 'gauge_meter' ||
            el.type == 'donut_chart') {
          r = Rect.fromCircle(center: Offset(el.x, el.y), radius: el.radius);
        } else if (el.type == 'badge' || el.type == 'text') {
          r = Rect.fromCenter(center: Offset(el.x, el.y), width: 64, height: 22);
        } else {
          r = Rect.fromLTWH(el.x, el.y, el.width, el.height);
        }
        if (r.overlaps(zone)) hits++;
      }
      return hits;
    }

    final leftHits = countOverlaps(leftZone);
    final rightHits = countOverlaps(rightZone);
    // Si ambas esquinas están ocupadas por una tabla/gráfica grande, oculta al
    // acompañante automático para no tapar nunca datos ni etiquetas.
    if (leftHits > 0 && rightHits > 0) {
      return const SizedBox.shrink();
    }

    final placeOnRight = leftHits > rightHits;
    final hostX = placeOnRight ? widget.scene.width - hostW - 8.0 : 8.0;
    final hostY = widget.scene.height - hostH - bottomOffset;

    final String hostAction;
    if (widget.isFinalScene && widget.totalFrames > 1) {
      hostAction = 'celebrate';
    } else if (widget.currentIndex == 0) {
      hostAction = 'think';
    } else {
      hostAction = 'point';
    }

    final avatarGender = UserAvatarPreferenceService.instance.userAvatarGender;
    final hostColor =
        UserAvatarPreferenceService.variedColorForGender(avatarGender, 0);
    final hostHair = avatarGender == 'female'
        ? 'ponytail'
        : (avatarGender == 'male' ? 'short' : null);

    final popScale = (0.92 + 0.08 * entryT.clamp(0.0, 1.0)) *
        (widget.isFinalScene ? bounceT : 1.0);

    return Positioned(
      key: const ValueKey('canvas_companion_host'),
      left: offsetX + hostX * scale,
      top: offsetY + hostY * scale,
      width: hostW * scale,
      height: hostH * scale,
      child: IgnorePointer(
        child: Opacity(
          opacity: entryT.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: popScale,
            child: AnimatedCharacterWidget(
              phase: phase,
              role: avatarGender == 'robot' ? 'default' : 'student',
              action: hostAction,
              gender: avatarGender,
              hairStyle: hostHair,
              accentColor: hostColor,
              flipX: placeOnRight,
              isSpeaking: widget.isSpeaking,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverlayNode(
    CanvasElement el,
    double scale, {
    required double offsetX,
    required double offsetY,
    required double phase,
    required double entryT,
    required double bounceT,
    required int index,
    required int totalOverlays,
    String? resolvedId,
  }) {
    final isCharacter = el.type == 'character';
    Widget? cachedSvg;
    if (!isCharacter) {
      cachedSvg = _getCachedSvg(el);
      if (cachedSvg == null) return const SizedBox.shrink();
    }

    final left = offsetX + el.x * scale;
    final top = offsetY + el.y * scale;
    final width = el.width * scale;
    final height = el.height * scale;
    final boxWidth = math.max(width, 134 * scale);
    final boxLeft = left - (boxWidth - width) / 2;

    final effectiveId = resolvedId ?? el.id;
    final keyId = effectiveId ?? '${widget.frameKey}_$index';
    final nodeKey = effectiveId != null
        ? ValueKey('node_id_$effectiveId')
        : ValueKey('node_${widget.frameKey}_$index');
    final isInspected = _inspectedNodeKey == keyId;

    Widget visual;
    if (isCharacter) {
      final resolvedGender = UserAvatarPreferenceService.instance.resolveGender(
        explicitGender: el.gender,
        label: el.label,
        role: el.role,
        id: el.id,
        fallbackIndex: index,
      );
      final defaultFemaleHair = const ['long', 'ponytail', 'bun'][index % 3];
      final defaultMaleHair = const ['short', 'cap'][index % 2];
      final resolvedHair = el.hairStyle ??
          (resolvedGender == 'female'
              ? defaultFemaleHair
              : (resolvedGender == 'male' ? defaultMaleHair : null));

      visual = AnimatedCharacterWidget(
        phase: phase,
        role: el.role ?? 'default',
        action: isInspected ? 'celebrate' : (el.action ?? 'idle'),
        gender: resolvedGender,
        hairStyle: resolvedHair,
        prop: el.prop,
        accentColor: el.color,
        flipX: el.flipX,
        isSpeaking: widget.isSpeaking &&
            (el.action == 'talk' || el.action == 'explain' || el.highlighted),
      );
    } else {
      visual = cachedSvg!;
    }

    // Entrada escalonada suave: cada personaje/objeto entra con ritmo en lugar
    // de aparecer todos congelados de golpe.
    final staggerSpan = totalOverlays > 1 ? 0.34 : 0.0;
    final staggerStart =
        totalOverlays > 1 ? (index / (totalOverlays - 1)) * staggerSpan : 0.0;
    final rawLocal =
        ((entryT - staggerStart) / (1.0 - staggerStart).clamp(0.25, 1.0))
            .clamp(0.0, 1.0);
    final localT = Curves.easeOutCubic.transform(rawLocal);

    final finalBounce = (widget.isFinalScene && isCharacter && el.highlighted)
        ? (1.0 + (bounceT - 1.0) * 0.45)
        : 1.0;
    final inspectBoost = isInspected ? 1.09 : 1.0;
    final entryScale = (0.86 + 0.14 * localT) * finalBounce * inspectBoost;
    final entryOpacity = localT;
    final slideY = (1.0 - localT) * 8.0 * scale;

    final content = GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => _handleInspectElement(el, keyId),
      child: Opacity(
        opacity: entryOpacity,
        child: Transform.translate(
          offset: Offset(0, slideY),
          child: Transform.scale(
            scale: entryScale,
            child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  width: el.highlighted ? width * 1.16 : width,
                  height: el.highlighted ? height * 1.05 : height,
                  decoration: el.highlighted
                      ? BoxDecoration(
                          color: el.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12 * scale),
                          border: Border.all(
                            color: el.color,
                            width: math.max(1.3, 1.9 * scale),
                          ),
                        )
                      : const BoxDecoration(),
                ),
                SizedBox(width: width, height: height, child: visual),
                if (el.badge != null && el.badge!.isNotEmpty)
                  Positioned(
                    top: -6 * scale,
                    right: -4 * scale,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      padding: EdgeInsets.symmetric(
                        horizontal: 5 * scale,
                        vertical: 1.5 * scale,
                      ),
                      decoration: BoxDecoration(
                        color: el.highlighted
                            ? const Color(0xFFF59E0B)
                            : const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        el.badge!,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: math.max(8, 9.5 * scale),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            if (el.label != null && el.label!.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(top: 2.5 * scale),
                child: Text(
                  isCharacter
                      ? (EasyJsonNormalizer.normalizeCharacterLabel(el.label) ??
                          el.label!)
                      : EasyJsonNormalizer.normalizeTutorBrandText(el.label!),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: math.max(9.0, 10.5 * scale),
                    height: 1.15,
                    fontWeight: el.highlighted ? FontWeight.w800 : FontWeight.w700,
                    color: el.highlighted
                        ? el.color
                        : (widget.scene.backgroundColor.computeLuminance() < 0.35
                            ? Colors.white
                            : const Color(0xFF1E293B)),
                  ),
                ),
              ),
          ],
        ),
      ),
      ),
      ),
    );

    return AnimatedPositioned(
      key: nodeKey,
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeInOutCubic,
      left: boxLeft,
      top: top,
      width: boxWidth,
      child: content,
    );
  }
}

/// Pequeñas micro-animaciones entre escenas: destellos suaves al entrar cada
/// fotograma y confeti sutil al alcanzar la escena final resuelta.
class _SceneTransitionSparklesPainter extends CustomPainter {
  final double entryT;
  final double phase;
  final bool isFinalScene;

  const _SceneTransitionSparklesPainter({
    required this.entryT,
    required this.phase,
    required this.isFinalScene,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Destellos de transición mientras la escena entra (entryT: 0 -> 1)
    if (entryT < 0.96) {
      final alpha = (1.0 - entryT).clamp(0.0, 1.0) * 0.65;
      final paint = Paint()
        ..color = const Color(0xFF818CF8).withValues(alpha: alpha)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true;
      for (int i = 0; i < 6; i++) {
        final angle = (i * math.pi / 3) + entryT * 0.5;
        final dist = 24.0 + entryT * math.min(size.width, size.height) * 0.36;
        final cx = size.width * 0.5 + math.cos(angle) * dist;
        final cy = size.height * 0.5 + math.sin(angle) * dist;
        canvas.drawLine(Offset(cx - 4, cy), Offset(cx + 4, cy), paint);
        canvas.drawLine(Offset(cx, cy - 4), Offset(cx, cy + 4), paint);
      }
    }

    // 2. Confeti liviano celebratorio en la escena final
    if (isFinalScene) {
      const colors = [
        Color(0xFF10B981),
        Color(0xFFF59E0B),
        Color(0xFF38BDF8),
        Color(0xFFEC4899),
        Color(0xFF8B5CF6),
      ];
      for (int i = 0; i < 10; i++) {
        final x = size.width * (0.08 + i * 0.09) + math.sin(phase * 2 * math.pi + i) * 6;
        final y = ((phase + i * 0.13) % 1.0) * size.height * 0.65;
        final alpha = (1.0 - (y / (size.height * 0.65))).clamp(0.0, 0.75);
        canvas.drawCircle(
          Offset(x, y),
          2.6 + (i % 2),
          Paint()
            ..color = colors[i % colors.length].withValues(alpha: alpha)
            ..isAntiAlias = true,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SceneTransitionSparklesPainter oldDelegate) {
    return oldDelegate.entryT != entryT ||
        oldDelegate.phase != phase ||
        oldDelegate.isFinalScene != isFinalScene;
  }
}
