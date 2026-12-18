import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/services/feedback_service.dart';
import '../../core/theme/app_colors.dart';
import '../quiz/quiz_models.dart';
import 'esfm_tutor_canvas_screen.dart';
import 'robo_bot_evolution_sheet.dart';
import 'tutor_companion_controller.dart';
import 'tutor_mascot_widget.dart';

/// Interruptor rápido para ocultar/mostrar a Robo-Bot cuando se quiera máxima concentración.
class TutorVisibilityToggleButton extends StatelessWidget {
  final bool compact;

  const TutorVisibilityToggleButton({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    TutorCompanionController? companion;
    try {
      companion = context.watch<TutorCompanionController>();
    } catch (_) {
      return const SizedBox.shrink();
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final visible = companion.isVisible;

    return InkWell(
      onTap: () {
        FeedbackService.optionTap();
        companion?.toggleVisibility();
      },
      onLongPress: () => RoboBotEvolutionSheet.show(context),
      borderRadius: BorderRadius.circular(14),
      child: Tooltip(
        message: visible ? 'Ocultar a KAI' : 'Mostrar a KAI',
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 10,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: visible
                ? AppColors.primary.withValues(alpha: 0.12)
                : AppColors.surface(isDark),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: visible
                  ? AppColors.primary.withValues(alpha: 0.36)
                  : AppColors.hairline(isDark),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                visible ? LucideIcons.bot : LucideIcons.eyeOff,
                size: 16,
                color: visible
                    ? AppColors.accent(isDark)
                    : AppColors.textMuted(isDark),
              ),
              if (!compact) ...[
                const SizedBox(width: 6),
                Text(
                  visible ? 'KAI' : 'Oculto',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: visible
                        ? AppColors.accent(isDark)
                        : AppColors.textMuted(isDark),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Asistente Flotante minimalista y liviano de **Robo-Bot**.
/// Abre directamente el Chat + Lienzo IA para todos los planes (incluido Gratuito);
/// los planes solo se sugieren al agotar la energía diaria o mediante el botón "Ampliar".
class FloatingTutorButton extends StatelessWidget {
  final QuestionModel? question;
  final String? selectedOption;
  final bool revealAnswer;
  final double bottomPadding;
  final double rightPadding;

  const FloatingTutorButton({
    super.key,
    this.question,
    this.selectedOption,
    this.revealAnswer = true,
    this.bottomPadding = 92,
    this.rightPadding = 14,
  });

  void _onPressed(BuildContext context) {
    TutorCompanionController? companion;
    try {
      companion = context.read<TutorCompanionController>();
    } catch (_) {}

    final q = question ?? companion?.activeQuestion;
    final selected = selectedOption ?? companion?.activeSelectedOption;
    final autoExplain =
        (companion?.isGlowing ?? false) && q != null && selected != null && revealAnswer;

    EsfmTutorCanvasScreen.open(
      context,
      question: q,
      selectedOption: selected,
      autoExplainWrongAnswer: autoExplain,
      revealAnswer: revealAnswer,
    );
  }

  @override
  Widget build(BuildContext context) {
    TutorCompanionController? companion;
    try {
      companion = context.watch<TutorCompanionController>();
    } catch (_) {
      return const SizedBox.shrink();
    }
    if (!companion.isVisible) return const SizedBox.shrink();

    final isGlowing = companion.isGlowing;
    final prompt = companion.floatingPrompt;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Positioned(
      right: rightPadding,
      bottom: bottomPadding,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (prompt != null && prompt.isNotEmpty)
            GestureDetector(
              onTap: () => _onPressed(context),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 210),
                margin: const EdgeInsets.only(right: 8, bottom: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: isGlowing
                      ? const Color(0xFF131C36)
                      : (isDark ? AppColors.surfaceElevatedDark : Colors.white),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(18),
                    topRight: Radius.circular(18),
                    bottomLeft: Radius.circular(18),
                    bottomRight: Radius.circular(6),
                  ),
                  border: Border.all(
                    color: isGlowing
                        ? AppColors.coinGold
                        : companion.currentMood.accentColor
                            .withValues(alpha: 0.45),
                    width: isGlowing ? 1.6 : 1.1,
                  ),
                ),
                child: Text(
                  prompt,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    height: 1.32,
                    color: isGlowing
                        ? Colors.white
                        : (isDark ? Colors.white : AppColors.riveBgNavy),
                  ),
                ),
              ),
            ),
          GestureDetector(
            onTap: () => _onPressed(context),
            onLongPress: () => RoboBotEvolutionSheet.show(context),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surface(isDark),
                border: Border.all(
                  color: isGlowing
                      ? AppColors.kamuiCyan
                      : AppColors.hairlineStrong(isDark),
                  width: isGlowing ? 1.6 : 1.0,
                ),
                boxShadow: isDark
                    ? null
                    : const [
                        BoxShadow(
                          color: Color(0x14000000),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
              ),
              child: TutorMascotWidget(
                state: companion.currentMood,
                persona: companion.persona,
                size: 44,
                showSpeechBubble: false,
                onMascotTap: () => _onPressed(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
