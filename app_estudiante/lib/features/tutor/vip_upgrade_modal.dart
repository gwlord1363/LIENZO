import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/services/feedback_service.dart';
import '../../core/theme/app_colors.dart';
import '../auth/auth_provider.dart';
import '../auth/user_model.dart';
import '../economy/coin_shop_sheet.dart';
import '../economy/monetization_config_service.dart';
import '../economy/monetization_settings.dart';
import '../economy/qr_payment_bottom_sheet.dart';
import '../economy/redeem_code_modal.dart';
import '../economy/upgrade_offer_engine.dart';
import 'tutor_companion_controller.dart';
import 'tutor_mascot_widget.dart';

/// Modal reutilizable de control de acceso (Gatekeeping) para funciones
/// exclusivas del Plan Tutor Premium (100 Bs).
/// Se adapta dinámicamente durante la primera semana:
/// - Plan 50 Bs (90 Días) -> Oferta especial 39 Bs (ahorras 11 Bs, mantiene 90 días)
/// - Plan Entrada (19 Bs) -> Oferta especial 79 Bs directo a Tutor Premium 90 Días
/// - Cuando el alumno falla una pregunta, el Búho saluda con mensaje contextual y contador.
class VipUpgradeModal extends StatelessWidget {
  final String featureTitle;
  final String featureDescription;
  final bool fromFailedQuestion;

  const VipUpgradeModal({
    super.key,
    required this.featureTitle,
    required this.featureDescription,
    this.fromFailedQuestion = false,
  });

  /// Verifica permisos y ejecuta [onAllowed] si el usuario es `tutor_vip`.
  /// Caso contrario muestra el [VipUpgradeModal].
  static bool guardAccess(
    BuildContext context, {
    required String featureTitle,
    required String featureDescription,
    bool fromFailedQuestion = false,
    required VoidCallback onAllowed,
  }) {
    final auth = context.read<AuthProvider>();
    if (auth.isTutorVip) {
      onAllowed();
      return true;
    }
    show(
      context,
      featureTitle: featureTitle,
      featureDescription: featureDescription,
      fromFailedQuestion: fromFailedQuestion,
    );
    return false;
  }

  /// Presenta el modal de invitación al Plan Tutor Premium (con oferta 1ra semana si aplica)
  static Future<void> show(
    BuildContext context, {
    String featureTitle = 'Función Exclusiva Tutor Premium',
    String featureDescription =
        'Activa a tu tutor KAI con diagnóstico personalizado, repaso de errores, ruta diaria al examen y boleta compartible.',
    bool fromFailedQuestion = false,
  }) {
    FeedbackService.riddle();
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => VipUpgradeModal(
        featureTitle: featureTitle,
        featureDescription: featureDescription,
        fromFailedQuestion: fromFailedQuestion,
      ),
    );
  }

  String _buildMascotMessage({
    required AuthProvider auth,
    required UpgradeOffer? vipOffer,
  }) {
    if (vipOffer != null && auth.accessTier == AccessTier.vitalicio50Bs) {
      final upgPrice = vipOffer.upgradePriceBs.toInt();
      if (fromFailedQuestion) {
        return '¡Tranquilo! Equivocarte ahora te ayuda a no fallar en el examen real. Por ser tu primera semana, puedes sumar Tutor Premium por solo $upgPrice Bs (antes 50 Bs) y practicamos juntos cada duda paso a paso. Disponible por ${vipOffer.formattedCountdown}.';
      }
      return '¡Hola! Ya diste un gran paso con tu Plan Completo. Durante tu primera semana puedes sumar Tutor Premium por solo $upgPrice Bs (ahorras 11 Bs) sin tocar tu fecha de vencimiento, para estudiar conmigo a diario. Quedan ${vipOffer.formattedCountdown}.';
    }

    if (vipOffer != null && auth.accessTier == AccessTier.mensual20Bs) {
      final upgPrice = vipOffer.upgradePriceBs.toInt();
      if (fromFailedQuestion) {
        return '¡No te desanimes! Cada error de hoy es un punto seguro mañana. Por ser tu primera semana, sube a Tutor Premium por solo $upgPrice Bs y repasamos cada pregunta juntos paso a paso. Quedan ${vipOffer.formattedCountdown}.';
      }
      return '¡Hola! Me alegra verte practicando. En tu primera semana puedes pasar directo a Tutor Premium por solo $upgPrice Bs y tener todo el Banco Oficial junto a tu tutor personal 30 días.';
    }

    final currentPlan =
        MonetizationConfigService.formattedTierLabel(auth.accessTier);
    if (fromFailedQuestion) {
      return '¡Ánimo! Fallar practicando es la mejor forma de aprender. Estás en $currentPlan; si activas Tutor Premium te acompaño paso a paso para que no vuelvas a dudar en esta pregunta.';
    }
    return 'Hola, soy KAI, tu compañero de estudio (estás en $currentPlan). $featureDescription';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthProvider>();
    final vipOffer = UpgradeOfferEngine.getPrimaryVipUpgrade(auth.user);
    TutorPersona persona = TutorPersona.profeBuho;
    try {
      persona = context.watch<TutorCompanionController>().persona;
    } catch (_) {}

    final isFirstWeekUpgrade = vipOffer != null;
    final vipPriceLabel =
        MonetizationConfigService.formattedPriceForTier(AccessTier.tutorVip);
    final vipPriceNum =
        MonetizationConfigService.effectivePriceForTier(AccessTier.tutorVip);
    final vipWithReferral = (vipPriceNum - 10).clamp(0, vipPriceNum).toInt();
    final badgeText = isFirstWeekUpgrade
        ? vipOffer.badge
        : 'PLAN TUTOR PREMIUM • ${vipPriceLabel.toUpperCase()} / MES';
    final ctaLabel = isFirstWeekUpgrade
        ? (auth.accessTier == AccessTier.vitalicio50Bs
            ? 'Activar Tutor Premium por solo ${vipOffer.upgradePriceBs.toInt()} Bs (antes 50 Bs)'
            : 'Subir a Tutor Premium Mensual por solo ${vipOffer.upgradePriceBs.toInt()} Bs')
        : 'Subir a Plan Tutor Premium ($vipPriceLabel / mes)';

    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 560,
          maxHeight: MediaQuery.of(context).size.height * 0.90,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.32),
                blurRadius: 30,
                offset: const Offset(0, -8),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
          child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle superior
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Encabezado con insignia VIP / Oferta 1ra Semana
            Row(
              children: [
                Flexible(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isFirstWeekUpgrade
                            ? const [Color(0xFF10B981), Color(0xFF059669)]
                            : const [Color(0xFFF59E0B), Color(0xFFD97706)],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isFirstWeekUpgrade
                              ? LucideIcons.flame
                              : LucideIcons.crown,
                          size: 13,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            badgeText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(LucideIcons.x, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Tarjeta oscura premium con el Búho Tutor saludando
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF17203A), Color(0xFF2D1B69)],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: AppColors.coinGold.withOpacity(0.55),
                  width: 1.5,
                ),
              ),
              child: Column(
                children: [
                  TutorMascotWidget(
                    state: (fromFailedQuestion || isFirstWeekUpgrade)
                        ? TutorMascotState.saludando
                        : TutorMascotState.pensando,
                    persona: persona,
                    size: 86,
                    darkSurface: true,
                    compact: true,
                    title: fromFailedQuestion
                        ? '${persona.displayName} te explica esta pregunta'
                        : featureTitle,
                    message: _buildMascotMessage(
                      auth: auth,
                      vipOffer: vipOffer,
                    ),
                  ),
                  if (isFirstWeekUpgrade) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppColors.coinGold.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.coinGold.withOpacity(0.5),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(LucideIcons.clock,
                              size: 14, color: AppColors.coinGold),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Oferta válida por: ${vipOffer.formattedCountdown}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.coinGold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 18),

            Text(
              'LO QUE LOGRAS CON TU TUTOR PREMIUM (30 DÍAS · SIN ANUNCIOS)',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
                color: isDark ? Colors.white54 : Colors.black45,
              ),
            ),
            const SizedBox(height: 10),

            _benefitRow(
              isDark,
              LucideIcons.shieldCheck,
              AppColors.success,
              'Banco Oficial completo y simulacros sin límites',
              'Practica sin anuncios con todas las materias, exámenes históricos y el Simulacro Oficial de 100 preguntas.',
            ),
            _benefitRow(
              isDark,
              LucideIcons.bot,
              const Color(0xFF635BFF),
              'KAI se adapta a ti y sigue tu progreso real',
              'Analiza tus datos, detecta tus fortalezas y debilidades, te da consejos a medida y te evalúa con preguntas en tus temas clave.',
            ),
            _benefitRow(
              isDark,
              LucideIcons.brain,
              AppColors.coinGold,
              'Convierte tus errores en puntos seguros (2x)',
              'Cada fallo se guarda automáticamente y lo repasamos juntos hasta que lo domines dos veces seguidas.',
            ),
            _benefitRow(
              isDark,
              LucideIcons.calendarCheck,
              const Color(0xFF0EA5E9),
              'Ruta diaria a tu medida y pizarra visual',
              'Metas claras hacia tu fecha de examen, explicaciones paso a paso en pizarra y detector de impulsividad o fatiga.',
            ),
            _benefitRow(
              isDark,
              LucideIcons.share2,
              const Color(0xFF10B981),
              'Progreso en la nube, Top Ranking y boleta compartible',
              'Respalda tus avances, compite en el Top Ranking oficial y comparte tu boleta de mejora.',
            ),

            const SizedBox(height: 16),

            // Caja de precio con ancla (39 Bs / 79 Bs en 1ra semana o 100 Bs regular)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: (isFirstWeekUpgrade
                        ? AppColors.success
                        : AppColors.coinGold)
                    .withOpacity(isDark ? 0.14 : 0.10),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: (isFirstWeekUpgrade
                          ? AppColors.success
                          : AppColors.coinGold)
                      .withOpacity(0.45),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isFirstWeekUpgrade
                        ? LucideIcons.badgePercent
                        : LucideIcons.sparkles,
                    color: isFirstWeekUpgrade
                        ? AppColors.success
                        : AppColors.coinGold,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isFirstWeekUpgrade
                              ? (auth.accessTier == AccessTier.vitalicio50Bs
                                  ? 'Solo Bs. ${vipOffer.upgradePriceBs.toInt()} (antes 50 Bs • ¡Ahorras 11 Bs!)'
                                  : 'Solo Bs. ${vipOffer.upgradePriceBs.toInt()} • Sube directo a Tutor Premium Mensual')
                              : 'Bs. ${vipPriceNum.toInt()} / mes • Acceso Total (30 Días)',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: isDark ? Colors.white : AppColors.riveBgNavy,
                          ),
                        ),
                        Text(
                          isFirstWeekUpgrade
                              ? (vipOffer.preservesExistingExpiry
                                  ? 'Mantiene tus 30 días actuales intactos • Pago rápido con QR de ${vipOffer.upgradePriceBs.toInt()} Bs'
                                  : 'Exclusivo 1ra semana • Pago rápido con QR de ${vipOffer.upgradePriceBs.toInt()} Bs')
                              : 'Con código de referido pagas solo Bs. $vipWithReferral (-10 Bs de ahorro)',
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
                ],
              ),
            ),

            const SizedBox(height: 18),

            // CTA Principal: Activar Upgrade 1ra Semana o Plan Tutor Premium regular
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () {
                  FeedbackService.success();
                  Navigator.of(context).pop();
                  if (isFirstWeekUpgrade) {
                    QrPaymentBottomSheet.show(
                      context,
                      defaultAmount: vipOffer.upgradePriceBs,
                      defaultPlan: vipOffer.paymentPlanName,
                      accessTier: 'tutor_vip',
                      isVip: true,
                      qrSlot: vipOffer.qrSlot,
                      preserveExistingExpiry: vipOffer.preservesExistingExpiry,
                      allowReferralDiscount: false,
                    );
                  } else {
                    final tutorPkg = MonetizationConfigService
                        .currentSettings.packages
                        .firstWhere(
                      (p) => p.isTutorVip,
                      orElse: () => MonetizationSettings.defaultSettings()
                          .packages
                          .firstWhere((p) => p.isTutorVip),
                    );
                    QrPaymentBottomSheet.show(context, package: tutorPkg);
                  }
                },
                icon: const Icon(LucideIcons.crown, size: 18),
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    ctaLabel,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF59E0B),
                  foregroundColor: const Color(0xFF17203A),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 10),

            // Acciones secundarias: Canjear código o Ver todos los planes
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      FeedbackService.optionTap();
                      Navigator.of(context).pop();
                      RedeemCodeModal.show(context);
                    },
                    icon: const Icon(LucideIcons.ticket, size: 16),
                    label: const Text(
                      'Tengo código',
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () {
                      FeedbackService.optionTap();
                      Navigator.of(context).pop();
                      CoinShopSheet.show(context);
                    },
                    icon: const Icon(LucideIcons.layers, size: 16),
                    label: const Text(
                      'Ver ofertas',
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
    ),
    );
  }

  Widget _benefitRow(
    bool isDark,
    IconData icon,
    Color color,
    String title,
    String subtitle,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : AppColors.riveBgNavy,
                  ),
                ),
                Text(
                  subtitle,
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
        ],
      ),
    );
  }
}
