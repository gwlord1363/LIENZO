import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/services/feedback_service.dart';
import '../../core/theme/app_colors.dart';
import '../auth/auth_provider.dart';
import 'robo_bot_3d_painter.dart';
import 'tutor_companion_controller.dart';
import 'tutor_voice_service.dart';

/// Estados interactivos y emocionales de **Robo-Bot** (Tutor minimalista estilo Duolingo).
enum TutorMascotState {
  neutral,
  saludando,
  feliz,
  asintiendo,
  pensando,
  dudando,
  celebrando;

  String get moodLabel {
    switch (this) {
      case TutorMascotState.neutral:
        return 'Listo para ayudarte';
      case TutorMascotState.saludando:
        return 'Soy KAI, tu asistente';
      case TutorMascotState.feliz:
        return 'Buen avance';
      case TutorMascotState.asintiendo:
        return 'Respuesta correcta';
      case TutorMascotState.pensando:
        return 'Analizando ejercicio';
      case TutorMascotState.dudando:
        return 'Revisemos este paso';
      case TutorMascotState.celebrando:
        return 'Meta lograda';
    }
  }

  Color get accentColor {
    switch (this) {
      case TutorMascotState.neutral:
        return AppColors.primary;
      case TutorMascotState.saludando:
        return AppColors.primary;
      case TutorMascotState.feliz:
        return AppColors.success;
      case TutorMascotState.asintiendo:
        return AppColors.success;
      case TutorMascotState.pensando:
        return AppColors.kamuiCyan;
      case TutorMascotState.dudando:
        return AppColors.error;
      case TutorMascotState.celebrando:
        return AppColors.primary;
    }
  }
}

/// Mascota vectorial ultraligera estilo Duolingo (1 solo controlador de animación).
/// - Cabeza grande expresiva + manitos y patitas pequeñas.
/// - Cero Rive, cero GLB, cero Matrix4 3D pesados: 60fps estables en gama baja.
class TutorMascotWidget extends StatefulWidget {
  final TutorMascotState state;
  final TutorPersona? persona;
  final int? planLevelOverride; // 0..3
  final String? message;
  final String? title;
  final double size;
  final bool showSpeechBubble;
  final bool autoSpeak;
  final bool horizontalLayout;
  final bool compact;
  final bool darkSurface;
  final bool interactive3dTilt;
  final bool useGlbModel;
  final String? actionLabel;
  final VoidCallback? onActionTap;
  final VoidCallback? onMascotTap;

  const TutorMascotWidget({
    super.key,
    this.state = TutorMascotState.neutral,
    this.persona,
    this.planLevelOverride,
    this.message,
    this.title,
    this.size = 84,
    this.showSpeechBubble = true,
    this.autoSpeak = false,
    this.horizontalLayout = true,
    this.compact = false,
    this.darkSurface = false,
    this.interactive3dTilt = false,
    this.useGlbModel = false,
    this.actionLabel,
    this.onActionTap,
    this.onMascotTap,
  });

  @override
  State<TutorMascotWidget> createState() => _TutorMascotWidgetState();
}

class _TutorMascotWidgetState extends State<TutorMascotWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loopController;
  int _tapTipIndex = 0;

  static const List<String> _roboTips = [
    'Un paso a la vez: 15 minutos diarios sostienen tu progreso.',
    'Cada error repasado hoy es un punto seguro en tu examen.',
    'Lee el enunciado con calma antes de elegir tu respuesta.',
    'Avanza por bloques cortos y mide tu progreso regularmente.',
  ];

  bool get _isWidgetTestEnv => WidgetsBinding.instance.runtimeType
      .toString()
      .contains('TestWidgetsFlutterBinding');

  TutorPersona _effectivePersona(BuildContext context) {
    if (widget.persona != null) return widget.persona!;
    try {
      return context.watch<TutorCompanionController>().persona;
    } catch (_) {
      return TutorVoiceService.activePersona;
    }
  }

  int _effectivePlanLevel(BuildContext context) {
    if (widget.planLevelOverride != null) {
      return widget.planLevelOverride!.clamp(0, 3);
    }
    try {
      final auth = context.watch<AuthProvider>();
      final tierLevel =
          TutorCompanionController.planLevelFromTier(auth.accessTier);
      try {
        final ctrl = context.read<TutorCompanionController>();
        if (ctrl.robotPlanLevel != tierLevel) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              ctrl.actualizarRobotPorPlan(tierLevel);
            }
          });
        }
      } catch (_) {}
      return tierLevel;
    } catch (_) {
      try {
        return context.watch<TutorCompanionController>().robotPlanLevel;
      } catch (_) {
        return 0;
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _loopController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );

    if (!_isWidgetTestEnv) {
      _loopController.repeat();
    } else {
      _loopController.value = 0.25;
    }

    if (widget.autoSpeak && (widget.message?.isNotEmpty ?? false)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          TutorVoiceService.speak(widget.message!);
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant TutorMascotWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.autoSpeak &&
        widget.message != null &&
        widget.message != oldWidget.message) {
      TutorVoiceService.speak(widget.message!);
    }
  }

  void _handleRobotTap() {
    FeedbackService.riddle();

    if (widget.onMascotTap != null) {
      widget.onMascotTap!();
      return;
    }

    final textToSpeak =
        (widget.message != null && widget.message!.trim().isNotEmpty)
            ? widget.message!
            : _roboTips[_tapTipIndex % _roboTips.length];
    _tapTipIndex++;

    if (TutorVoiceService.isSpeaking.value) {
      TutorVoiceService.stop();
    } else {
      TutorVoiceService.speak(textToSpeak, force: true);
    }
  }

  @override
  void dispose() {
    _loopController.dispose();
    super.dispose();
  }

  Widget _buildMascotFigure(
    BuildContext context,
    TutorPersona persona,
    int planLevel,
  ) {
    return RepaintBoundary(
      child: GestureDetector(
        onTap: _handleRobotTap,
        child: ValueListenableBuilder<bool>(
          valueListenable: TutorVoiceService.isSpeaking,
          builder: (context, isSpeaking, _) {
            return AnimatedBuilder(
              animation: _loopController,
              builder: (context, _) {
                final t = _loopController.value;
                final blinkAmount = (t > 0.90 && t < 0.96)
                    ? math.sin(((t - 0.90) / 0.06) * math.pi)
                    : 0.0;
                final voiceLevel = isSpeaking
                    ? (0.5 + 0.5 * math.sin(t * math.pi * 16)).abs()
                    : 0.0;

                return SizedBox(
                  width: widget.size,
                  height: widget.size,
                  child: CustomPaint(
                    painter: RoboBot3DPainter(
                      state: widget.state,
                      persona: persona,
                      planLevel: planLevel,
                      idlePhase: t,
                      gesturePhase: (t * 2.0) % 1.0,
                      blinkAmount: blinkAmount,
                      voiceLevel: voiceLevel,
                      tapPulse: 0.0,
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildSpeechBubble(
    BuildContext context,
    TutorPersona persona,
    int planLevel,
  ) {
    final isDark =
        widget.darkSurface || Theme.of(context).brightness == Brightness.dark;
    final msg = widget.message ?? '';
    final accent =
        planLevel == 3 ? AppColors.coinGold : widget.state.accentColor;

    final bubbleBg = widget.darkSurface
        ? Colors.white.withValues(alpha: 0.10)
        : (isDark ? AppColors.surfaceElevatedDark : Colors.white);
    final bubbleBorder = widget.darkSurface
        ? Colors.white.withValues(alpha: 0.22)
        : accent.withValues(alpha: 0.28);
    final titleColor = widget.darkSurface
        ? Colors.white
        : (isDark ? Colors.white : AppColors.riveBgNavy);
    final bodyColor = widget.darkSurface
        ? Colors.white.withValues(alpha: 0.94)
        : (isDark ? AppColors.textPrimaryDark : const Color(0xFF1E293B));

    return Container(
      padding: EdgeInsets.all(widget.compact ? 12 : 14),
      decoration: BoxDecoration(
        color: bubbleBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: bubbleBorder, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title ?? persona.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: widget.darkSurface ? Colors.white : accent,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              ValueListenableBuilder<bool>(
                valueListenable: TutorVoiceService.isSpeaking,
                builder: (_, speaking, __) {
                  return InkWell(
                    onTap: () async {
                      FeedbackService.optionTap();
                      if (speaking) {
                        await TutorVoiceService.stop();
                      } else {
                        await TutorVoiceService.setVoiceEnabled(true);
                        await TutorVoiceService.speak(
                          msg.isNotEmpty ? msg : _roboTips.first,
                          force: true,
                        );
                      }
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      child: Icon(
                        speaking ? LucideIcons.volume2 : LucideIcons.volume1,
                        size: 16,
                        color: speaking
                            ? (widget.darkSurface ? Colors.white : accent)
                            : (widget.darkSurface
                                ? Colors.white70
                                : AppColors.textSecondaryLight),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          if (msg.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              msg,
              style: GoogleFonts.inter(
                fontSize: widget.compact ? 13.5 : 14.0,
                height: 1.42,
                fontWeight: FontWeight.w500,
                color: bodyColor,
              ),
            ),
          ],
          if (widget.actionLabel != null && widget.onActionTap != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  FeedbackService.optionTap();
                  widget.onActionTap!();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: planLevel == 3 ? AppColors.coinGold : accent,
                  foregroundColor:
                      planLevel == 3 ? AppColors.riveBgNavy : Colors.white,
                  elevation: 0,
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.actionLabel!,
                        maxLines: 1,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        LucideIcons.arrowRight,
                        size: 16,
                        color: planLevel == 3
                            ? AppColors.riveBgNavy
                            : Colors.white,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (widget.title != null && msg.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                widget.title!,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: titleColor,
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final persona = _effectivePersona(context);
    final planLevel = _effectivePlanLevel(context);
    final hasBubble = widget.showSpeechBubble &&
        ((widget.message != null && widget.message!.isNotEmpty) ||
            widget.actionLabel != null);

    if (!hasBubble) {
      return _buildMascotFigure(context, persona, planLevel);
    }

    if (widget.horizontalLayout) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _buildMascotFigure(context, persona, planLevel),
          const SizedBox(width: 10),
          Expanded(child: _buildSpeechBubble(context, persona, planLevel)),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildMascotFigure(context, persona, planLevel),
        const SizedBox(height: 10),
        _buildSpeechBubble(context, persona, planLevel),
      ],
    );
  }
}
