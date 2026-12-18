import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/services/feedback_service.dart';
import '../../core/services/whatsapp_helper.dart';
import '../../core/theme/app_colors.dart';
import 'tutor_diagnosis_engine.dart';
import 'tutor_mascot_widget.dart';

/// Boleta visual de Diagnóstico ESFM diseñada para ser capturada con
/// [Screenshot] y compartida por WhatsApp o redes sociales.
class DiagnosticReportCard extends StatelessWidget {
  final String studentName;
  final String specialtyName;
  final TutorDiagnosisReport report;
  final String referralCode;

  const DiagnosticReportCard({
    super.key,
    required this.studentName,
    required this.specialtyName,
    required this.report,
    required this.referralCode,
  });

  /// Captura la boleta como imagen PNG y abre la hoja de compartir (WhatsApp / redes).
  /// Si la captura de imagen no está disponible en el entorno, comparte el resumen por texto.
  static Future<bool> captureAndShare({
    required BuildContext context,
    required ScreenshotController controller,
    required String studentName,
    required String specialtyName,
    required TutorDiagnosisReport report,
    required String referralCode,
  }) async {
    final weakText = report.weakestArea != null
        ? '${report.weakestArea!.areaName} (${report.weakestArea!.accuracyPercentage.toStringAsFixed(0)}%)'
        : 'Todas las áreas estables';

    final caption =
        '*Boleta de Diagnóstico ESFM 2026 · KAMUI KAI*\n'
        'Postulante: $studentName\n'
        'Especialidad: $specialtyName\n'
        '📊 Precisión: ${report.overallAccuracy.toStringAsFixed(1)}%\n'
        '🎯 Área a reforzar: $weakText\n'
        '📅 Meta diaria: ${report.dailyPlan.dailyQuestionGoal} preg/día (${report.dailyPlan.daysRemaining} días para el examen)\n'
        '🎁 Usa mi código *$referralCode* y ahorra en tu Plan ESFM Prep.';

    try {
      final bytes = await controller.capture(pixelRatio: 2.5);
      if (bytes != null && bytes.isNotEmpty) {
        final fileName =
            'boleta_esfm_${DateTime.now().millisecondsSinceEpoch}.png';

        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile.fromData(bytes, mimeType: 'image/png', name: fileName),
            ],
            text: caption,
            subject: 'Mi Boleta de Diagnóstico ESFM 2026',
          ),
        );
        FeedbackService.success();
        return true;
      }
    } catch (e) {
      debugPrint('DiagnosticReportCard capture fallback: $e');
    }

    // Fallback elegante: compartir resumen en texto o vía WhatsApp
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: caption,
          subject: 'Mi Boleta de Diagnóstico ESFM 2026',
        ),
      );
      return true;
    } catch (_) {
      if (context.mounted) {
        await WhatsAppHelper.openWhatsApp(
          context: context,
          message: caption,
        );
      }
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = report.recommendedMascotState.accentColor;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF17203A),
            Color(0xFF232752),
            Color(0xFF111827),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.coinGold.withOpacity(0.55),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Encabezado oficial
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.coinGold.withOpacity(0.22),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.coinGold.withOpacity(0.5)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.award,
                        size: 13, color: AppColors.coinGold),
                    SizedBox(width: 5),
                    Text(
                      'BOLETA DE DIAGNÓSTICO • TUTOR PREMIUM',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        color: AppColors.coinGold,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                'ESFM 2026',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Colors.white60,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Identidad + Búho + Puntaje principal
          Row(
            children: [
              TutorMascotWidget(
                state: report.recommendedMascotState,
                size: 64,
                showSpeechBubble: false,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      studentName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      specialtyName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.white.withOpacity(0.72),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: accent.withOpacity(0.24),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        report.recommendedMascotState.moodLabel,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: accent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${report.overallAccuracy.toStringAsFixed(0)}%',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      height: 1.0,
                    ),
                  ),
                  Text(
                    'Precisión',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: Colors.white.withOpacity(0.65),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 14),
          const Divider(color: Colors.white12, height: 1),
          const SizedBox(height: 12),

          // Métricas en 3 columnas
          Row(
            children: [
              Expanded(
                child: _miniMetric(
                  'Meta Diaria',
                  '${report.dailyPlan.dailyQuestionGoal} preg.',
                  LucideIcons.target,
                  AppColors.riveActiveBar,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _miniMetric(
                  'Faltan',
                  '${report.dailyPlan.daysRemaining} días',
                  LucideIcons.calendarClock,
                  AppColors.coinGold,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _miniMetric(
                  'Errores 2x',
                  '${report.pendingErrorsCount} act.',
                  LucideIcons.repeat,
                  AppColors.riveAccentPink,
                ),
              ),
            ],
          ),

          if (report.weakestArea != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(LucideIcons.crosshair,
                      size: 16, color: AppColors.coinGold),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Foco prioritario: ${report.weakestArea!.areaName} (${report.weakestArea!.accuracyPercentage.toStringAsFixed(0)}%)',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'App ESFM Prep 2026 • 100% Offline',
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.white.withOpacity(0.55),
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (referralCode.isNotEmpty)
                Text(
                  'Código: $referralCode',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: Color(0xFF34D399),
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniMetric(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.07),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: Colors.white.withOpacity(0.65),
            ),
          ),
        ],
      ),
    );
  }
}
