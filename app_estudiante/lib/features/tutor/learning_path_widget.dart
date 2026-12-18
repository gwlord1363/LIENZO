import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/services/feedback_service.dart';
import '../../core/theme/app_colors.dart';
import 'tutor_companion_controller.dart';
import 'tutor_mascot_widget.dart';

/// Nodo dinámico de la Ruta de Aprendizaje estilo Duolingo.
/// Construido 100% desde el catálogo y progreso real (sin categorías quemadas).
class LearningPathNodeData {
  final String id;
  final String title;
  final String subtitle;
  final double progress; // 0.0 a 1.0
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const LearningPathNodeData({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  bool get isCompleted => progress >= 0.85;
}

/// Ruta guiada de aprendizaje por nodos con **Robo-Bot 3D**.
/// Robo-Bot se posiciona dinámicamente junto al nodo activo actual
/// y avanza automáticamente conforme el postulante domina cada etapa.
class LearningPathWidget extends StatelessWidget {
  final List<LearningPathNodeData> nodes;
  final String headerTitle;
  final String headerSubtitle;

  const LearningPathWidget({
    super.key,
    required this.nodes,
    this.headerTitle = 'Ruta Guiada de Aprendizaje',
    this.headerSubtitle = 'Avanza paso a paso a tu propio ritmo',
  });

  /// Determina el índice del nodo actual en el que debe pararse Robo-Bot 3D
  static int resolveActiveNodeIndex(List<LearningPathNodeData> nodes) {
    if (nodes.isEmpty) return 0;
    for (int i = 0; i < nodes.length; i++) {
      if (!nodes[i].isCompleted) return i;
    }
    return nodes.length - 1;
  }

  @override
  Widget build(BuildContext context) {
    if (nodes.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    TutorCompanionController? companion;
    try {
      companion = context.watch<TutorCompanionController>();
    } catch (_) {}
    final persona = companion?.persona ?? TutorPersona.profeBuho;
    final isVisible = companion?.isVisible ?? true;
    final activeIdx = resolveActiveNodeIndex(nodes);
    final completedCount = nodes.where((n) => n.isCompleted).length;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: AppColors.success.withOpacity(0.32),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.22 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  LucideIcons.route,
                  color: AppColors.success,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      headerTitle,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : AppColors.riveBgNavy,
                      ),
                    ),
                    Text(
                      headerSubtitle,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$completedCount/${nodes.length}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.success,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Camino serpenteante de nodos con el Búho/Búha moviéndose al nodo actual
          Column(
            children: List.generate(nodes.length, (idx) {
              final node = nodes[idx];
              final isActive = idx == activeIdx;
              final isLast = idx == nodes.length - 1;
              // Zig-zag suave izquierda / centro / derecha estilo Duolingo
              final alignmentPattern = [
                -0.38,
                0.32,
                -0.28,
                0.36,
              ];
              final xAlign = alignmentPattern[idx % alignmentPattern.length];
              final showMascotOnLeft = xAlign > 0;

              return Column(
                children: [
                  Align(
                    alignment: Alignment(xAlign, 0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (isActive &&
                            isVisible &&
                            showMascotOnLeft) ...[
                          TutorMascotWidget(
                            state: node.isCompleted
                                ? TutorMascotState.celebrando
                                : TutorMascotState.saludando,
                            persona: persona,
                            size: 54,
                            showSpeechBubble: false,
                          ),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: _buildNodeTile(
                            context,
                            node: node,
                            stepNumber: idx + 1,
                            isActive: isActive,
                            isDark: isDark,
                          ),
                        ),
                        if (isActive &&
                            isVisible &&
                            !showMascotOnLeft) ...[
                          const SizedBox(width: 8),
                          TutorMascotWidget(
                            state: node.isCompleted
                                ? TutorMascotState.celebrando
                                : TutorMascotState.saludando,
                            persona: persona,
                            size: 54,
                            showSpeechBubble: false,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (!isLast)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Container(
                        width: 3,
                        height: 20,
                        decoration: BoxDecoration(
                          color: node.isCompleted
                              ? AppColors.success
                              : (isDark
                                  ? AppColors.borderDark
                                  : const Color(0xFFCBD5E1)),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildNodeTile(
    BuildContext context, {
    required LearningPathNodeData node,
    required int stepNumber,
    required bool isActive,
    required bool isDark,
  }) {
    final pct = (node.progress * 100).round().clamp(0, 100);
    final nodeColor = node.isCompleted
        ? AppColors.success
        : (isActive ? node.color : (isDark ? Colors.white24 : Colors.black26));

    return InkWell(
      onTap: () {
        FeedbackService.optionTap();
        node.onTap();
      },
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        constraints: const BoxConstraints(maxWidth: 210),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isActive
              ? node.color.withOpacity(isDark ? 0.22 : 0.10)
              : (isDark
                  ? AppColors.surfaceElevatedDark
                  : const Color(0xFFF8FAFC)),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive
                ? node.color
                : (node.isCompleted
                    ? AppColors.success.withOpacity(0.55)
                    : (isDark ? AppColors.borderDark : AppColors.borderLight)),
            width: isActive ? 1.8 : 1.1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: nodeColor,
                shape: BoxShape.circle,
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: node.color.withOpacity(0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Icon(
                node.isCompleted ? LucideIcons.check : node.icon,
                color: Colors.white,
                size: 17,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Paso $stepNumber • $pct%',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: isActive
                          ? node.color
                          : (node.isCompleted
                              ? AppColors.success
                              : Colors.grey),
                    ),
                  ),
                  Text(
                    node.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : AppColors.riveBgNavy,
                    ),
                  ),
                  Text(
                    node.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
