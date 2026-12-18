import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/services/feedback_service.dart';
import '../../core/theme/app_colors.dart';
import '../auth/auth_provider.dart';
import 'tutor_companion_controller.dart';
import 'tutor_mascot_widget.dart';
import 'tutor_voice_service.dart';

/// Niveles visuales evolutivos de Robo-Bot (renderizado en 2D dinámico).
enum RoboBotBody {
  cuerpo1(
    firestoreKey: 'cuerpo_1',
    assetPath: 'assets/models/robo_bot_cuerpo_1.glb',
    title: 'Guía Básico',
    planLabel: 'Gratis / Entrada',
    accentColor: Color(0xFF2563EB),
  ),
  cuerpo2(
    firestoreKey: 'cuerpo_2',
    assetPath: 'assets/models/robo_bot_cuerpo_2.glb',
    title: 'Tutor Multifuncional',
    planLabel: 'Plan Completo',
    accentColor: Color(0xFF10B981),
  ),
  cuerpo3(
    firestoreKey: 'cuerpo_3',
    assetPath: 'assets/models/robo_bot_cuerpo_3.glb',
    title: 'Súper Tutor',
    planLabel: 'Plan Tutor Premium',
    accentColor: Color(0xFFF59E0B),
  );

  const RoboBotBody({
    required this.firestoreKey,
    required this.assetPath,
    required this.title,
    required this.planLabel,
    required this.accentColor,
  });

  final String firestoreKey;
  final String assetPath;
  final String title;
  final String planLabel;
  final Color accentColor;

  /// Mapea el nivel de plan (`0..3`) al modelo `.glb` correspondiente.
  static RoboBotBody fromPlanLevel(int level) {
    if (level >= 3) return RoboBotBody.cuerpo3;
    if (level >= 2) return RoboBotBody.cuerpo2;
    return RoboBotBody.cuerpo1;
  }
}

/// Las 13 animaciones embebidas dentro de cada archivo `.glb`.
enum RoboBotAnimation {
  idle('idle'),
  seguirRuta('seguir_ruta'),
  senalar('senalar'),
  siguientePaso('siguiente_paso'),
  asistenteFlotante('asistente_flotante'),
  desbloquear('desbloquear'),
  oferta('oferta'),
  vipTutor('vip_tutor'),
  atencion('atencion'),
  buscando('buscando'),
  enCuestionario('en_cuestionario'),
  cargando('cargando'),
  logro('logro');

  const RoboBotAnimation(this.clipName);
  final String clipName;

  static RoboBotAnimation fromMascotState(TutorMascotState state) {
    switch (state) {
      case TutorMascotState.neutral:
        return RoboBotAnimation.idle;
      case TutorMascotState.saludando:
        return RoboBotAnimation.asistenteFlotante;
      case TutorMascotState.feliz:
        return RoboBotAnimation.seguirRuta;
      case TutorMascotState.asintiendo:
        return RoboBotAnimation.siguientePaso;
      case TutorMascotState.pensando:
        return RoboBotAnimation.buscando;
      case TutorMascotState.dudando:
        return RoboBotAnimation.atencion;
      case TutorMascotState.celebrando:
        return RoboBotAnimation.logro;
    }
  }
  TutorMascotState toMascotState() {
    switch (this) {
      case RoboBotAnimation.idle:
      case RoboBotAnimation.cargando:
        return TutorMascotState.neutral;
      case RoboBotAnimation.asistenteFlotante:
      case RoboBotAnimation.senalar:
      case RoboBotAnimation.oferta:
        return TutorMascotState.saludando;
      case RoboBotAnimation.seguirRuta:
      case RoboBotAnimation.desbloquear:
      case RoboBotAnimation.vipTutor:
        return TutorMascotState.feliz;
      case RoboBotAnimation.siguientePaso:
        return TutorMascotState.asintiendo;
      case RoboBotAnimation.buscando:
      case RoboBotAnimation.enCuestionario:
        return TutorMascotState.pensando;
      case RoboBotAnimation.atencion:
        return TutorMascotState.dudando;
      case RoboBotAnimation.logro:
        return TutorMascotState.celebrando;
    }
  }
}

/// Visor liviano de Robo-Bot usando el modelo 2D dinámico interactivo
/// (modelos 3D `.glb` desactivados momentáneamente para máximo rendimiento).
class RoboBotGlbViewer extends StatelessWidget {
  final RoboBotBody body;
  final RoboBotAnimation animation;
  final double width;
  final double height;
  final bool enableTouch;
  final bool loop;
  final VoidCallback? onTap;

  const RoboBotGlbViewer({
    super.key,
    required this.body,
    this.animation = RoboBotAnimation.idle,
    this.width = 160,
    this.height = 160,
    this.enableTouch = true,
    this.loop = true,
    this.onTap,
  });

  int get _planLevel => body == RoboBotBody.cuerpo3
      ? 3
      : (body == RoboBotBody.cuerpo2 ? 2 : 0);

  @override
  Widget build(BuildContext context) {
    final size = width < height ? width : height;
    return SizedBox(
      width: width,
      height: height,
      child: Center(
        child: TutorMascotWidget(
          state: animation.toMascotState(),
          persona: TutorPersona.roboBot,
          planLevelOverride: _planLevel,
          size: size,
          showSpeechBubble: false,
          interactive3dTilt: enableTouch,
          useGlbModel: false,
          onMascotTap: onTap,
        ),
      ),
    );
  }
}

/// Botón discreto `?` para tarjetas y opciones.
/// Al tocarlo, Robo-Bot aparece con su modelo 3D `.glb` y explica en 1-2 frases
/// para qué sirve esa opción, manteniendo la interfaz limpia sin texto minucioso.
class RoboInfoButton extends StatelessWidget {
  final String title;
  final String explanation;
  final RoboBotAnimation animation;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool darkSurface;

  const RoboInfoButton({
    super.key,
    required this.title,
    required this.explanation,
    this.animation = RoboBotAnimation.senalar,
    this.actionLabel,
    this.onAction,
    this.darkSurface = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = darkSurface || Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          FeedbackService.riddle();
          RoboCardExplainerSheet.show(
            context,
            title: title,
            explanation: explanation,
            animation: animation,
            actionLabel: actionLabel,
            onAction: onAction,
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Tooltip(
          message: '¿Para qué sirve?',
          child: Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: darkSurface
                  ? Colors.white.withValues(alpha: 0.16)
                  : (isDark
                      ? Colors.white.withValues(alpha: 0.09)
                      : AppColors.primary.withValues(alpha: 0.10)),
              shape: BoxShape.circle,
              border: Border.all(
                color: darkSurface
                    ? Colors.white.withValues(alpha: 0.25)
                    : AppColors.primary.withValues(alpha: 0.22),
              ),
            ),
            child: Icon(
              LucideIcons.helpCircle,
              size: 15,
              color: darkSurface ? Colors.white : AppColors.primary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Hoja interactiva liviana donde Robo-Bot (`.glb`) explica una tarjeta u opción.
class RoboCardExplainerSheet {
  static Future<void> show(
    BuildContext context, {
    required String title,
    required String explanation,
    RoboBotAnimation animation = RoboBotAnimation.senalar,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    int planLevel = 0;
    try {
      final auth = context.read<AuthProvider>();
      planLevel = TutorCompanionController.planLevelFromTier(auth.accessTier);
    } catch (_) {}

    try {
      context.read<TutorCompanionController>().explainOption(
            title: title,
            explanation: explanation,
          );
    } catch (_) {}

    if (TutorVoiceService.isVoiceEnabled) {
      TutorVoiceService.speak('$title. $explanation');
    }

    final body = RoboBotBody.fromPlanLevel(planLevel);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 18),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: body.accentColor.withValues(alpha: 0.35),
            width: 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.14),
              blurRadius: 28,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.black12,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                RoboBotGlbViewer(
                  body: body,
                  animation: animation,
                  width: 112,
                  height: 112,
                  enableTouch: true,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: body.accentColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'KAI explica',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: body.accentColor,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        title,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : AppColors.riveBgNavy,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        explanation,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          height: 1.4,
                          fontWeight: FontWeight.w500,
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : const Color(0xFF475569),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      TutorVoiceService.stop();
                      Navigator.of(ctx).pop();
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Entendido',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                if (onAction != null) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        TutorVoiceService.stop();
                        Navigator.of(ctx).pop();
                        onAction();
                      },
                      icon: const Icon(LucideIcons.arrowRight, size: 16),
                      label: Text(
                        actionLabel ?? 'Abrir',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    ).whenComplete(() => TutorVoiceService.stop());
  }
}
