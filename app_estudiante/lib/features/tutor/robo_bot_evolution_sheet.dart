import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/services/feedback_service.dart';
import '../../core/theme/app_colors.dart';
import '../auth/auth_provider.dart';
import '../economy/coin_shop_sheet.dart';
import 'robo_bot_glb_viewer.dart';
import 'tutor_companion_controller.dart';

/// Hoja interactiva "Cuerpos 3D de Robo-Bot".
/// Muestra un único visor `.glb` fluido y ligero donde el usuario puede girar el
/// robot y probar los 3 cuerpos evolutivos (`cuerpo_1`, `cuerpo_2`, `cuerpo_3`)
/// junto a sus animaciones embebidas.
class RoboBotEvolutionSheet extends StatefulWidget {
  const RoboBotEvolutionSheet({super.key});

  static Future<void> show(BuildContext context) {
    FeedbackService.riddle();
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const RoboBotEvolutionSheet(),
    );
  }

  @override
  State<RoboBotEvolutionSheet> createState() => _RoboBotEvolutionSheetState();
}

class _RoboBotEvolutionSheetState extends State<RoboBotEvolutionSheet> {
  RoboBotBody? _selectedBody;
  RoboBotAnimation _selectedAnim = RoboBotAnimation.asistenteFlotante;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthProvider>();
    final currentLevel =
        TutorCompanionController.planLevelFromTier(auth.accessTier);
    final activeBody =
        _selectedBody ?? RoboBotBody.fromPlanLevel(currentLevel);

    final stages = [
      (
        body: RoboBotBody.cuerpo1,
        price: 'Bs. 0 / 19',
        shortNote: 'Guía inicial y simulacros demo',
      ),
      (
        body: RoboBotBody.cuerpo2,
        price: 'Bs. 50',
        shortNote: 'Ruta completa y Banco Oficial',
      ),
      (
        body: RoboBotBody.cuerpo3,
        price: 'Bs. 100',
        shortNote: 'IA adaptable, seguimiento y solucionario paso a paso',
      ),
    ];

    final quickAnims = [
      (RoboBotAnimation.asistenteFlotante, 'Saludar'),
      (RoboBotAnimation.enCuestionario, 'Examen'),
      (RoboBotAnimation.logro, 'Logro'),
      (RoboBotAnimation.vipTutor, 'VIP'),
    ];

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: isDark ? Colors.white24 : Colors.black12,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Tu asistente KAI',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : AppColors.riveBgNavy,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(LucideIcons.x, size: 20),
                ),
              ],
            ),
          ),

          // Escenario 3D interactivo único (.glb real)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? const [Color(0xFF131E36), Color(0xFF0B1222)]
                    : const [Color(0xFFEAF2FF), Color(0xFFF8FAFF)],
              ),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: activeBody.accentColor.withValues(alpha: 0.35),
                width: 1.4,
              ),
            ),
            child: Column(
              children: [
                RoboBotGlbViewer(
                  body: activeBody,
                  animation: _selectedAnim,
                  width: 190,
                  height: 190,
                  enableTouch: true,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: quickAnims.map((item) {
                    final selected = _selectedAnim == item.$1;
                    return ChoiceChip(
                      label: Text(
                        item.$2,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? Colors.white
                              : (isDark ? Colors.white70 : AppColors.riveBgNavy),
                        ),
                      ),
                      selected: selected,
                      selectedColor: activeBody.accentColor,
                      backgroundColor: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.white,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) {
                        FeedbackService.optionTap();
                        setState(() => _selectedAnim = item.$1);
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Selector limpio de los 3 cuerpos (.glb)
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              itemCount: stages.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (ctx, idx) {
                final stage = stages[idx];
                final isSelected = activeBody == stage.body;
                final isOwned =
                    RoboBotBody.fromPlanLevel(currentLevel) == stage.body;

                return InkWell(
                  onTap: () {
                    FeedbackService.optionTap();
                    setState(() {
                      _selectedBody = stage.body;
                      _selectedAnim = idx == 2
                          ? RoboBotAnimation.vipTutor
                          : (idx == 1
                              ? RoboBotAnimation.enCuestionario
                              : RoboBotAnimation.asistenteFlotante);
                    });
                  },
                  borderRadius: BorderRadius.circular(18),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? stage.body.accentColor.withValues(alpha: 0.12)
                          : (isDark
                              ? AppColors.surfaceElevatedDark
                              : const Color(0xFFF8FAFC)),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isSelected
                            ? stage.body.accentColor
                            : (isDark
                                ? AppColors.borderDark
                                : AppColors.borderLight),
                        width: isSelected ? 1.6 : 1.0,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color:
                                stage.body.accentColor.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            idx == 2
                                ? LucideIcons.sparkles
                                : (idx == 1
                                    ? LucideIcons.cpu
                                    : LucideIcons.bot),
                            size: 19,
                            color: stage.body.accentColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      stage.body.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: isDark
                                            ? Colors.white
                                            : AppColors.riveBgNavy,
                                      ),
                                    ),
                                  ),
                                  if (isOwned) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.success
                                            .withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'ACTIVO',
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w900,
                                          color: AppColors.success,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                stage.shortNote,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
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
                        const SizedBox(width: 8),
                        Text(
                          stage.price,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: stage.body.accentColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () {
                  FeedbackService.success();
                  Navigator.of(context).pop();
                  CoinShopSheet.show(context);
                },
                icon: const Icon(LucideIcons.sparkles, size: 17),
                label: Text(
                  currentLevel >= 3 ? 'Mi Plan VIP' : 'Mejorar Plan',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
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
