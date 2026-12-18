import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';
import '../../core/catalog/catalog_model.dart';
import '../../core/catalog/catalog_service.dart';
import '../../core/services/feedback_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/auto_scroll_text.dart';
import '../auth/auth_provider.dart';
import '../leaderboard/ranking_service.dart';
import '../quiz/practice_screen.dart';
import '../quiz/quiz_models.dart';
import '../quiz/quiz_provider.dart';
import '../tutorial/tutorial_manager.dart';
import 'diagnostic_report_card.dart';
import 'floating_tutor_button.dart';
import 'robo_bot_evolution_sheet.dart';
import 'tutor_ai_chat_sheet.dart';
import 'tutor_diagnosis_engine.dart';
import 'tutor_mascot_widget.dart';
import 'tutor_voice_service.dart';
import 'vip_cloud_sync_service.dart';
import 'vip_upgrade_modal.dart';

/// Centro Inteligente del Plan Tutor Premium (100 Bs).
/// Integra:
/// 1) Profe Búho animado con voz offline y diagnóstico automático.
/// 2) Entrenador de Errores con Repaso Inteligente 2x consecutivo.
/// 3) Ruta de Estudio Diaria dinámica hacia la fecha oficial del examen ESFM.
/// 4) Boleta Visual compartible por WhatsApp.
/// 5) Sincronización opcional en la nube + Ranking Nacional por Especialidad.
/// 6) Guía interactiva de 2 pasos (`hasSeenVipTutorial`) + botón `?` de reinicio.
class TutorVipHubScreen extends StatefulWidget {
  final QuizResultSummary? latestResult;

  const TutorVipHubScreen({
    super.key,
    this.latestResult,
  });

  @override
  State<TutorVipHubScreen> createState() => _TutorVipHubScreenState();
}

class _TutorVipHubScreenState extends State<TutorVipHubScreen> {
  final ScreenshotController _screenshotController = ScreenshotController();

  // GlobalKeys para la guía interactiva VIP (2 pasos)
  final GlobalKey _mascotSectionKey = GlobalKey();
  final GlobalKey _errorTrainerKey = GlobalKey();

  TutorDiagnosisReport? _report;
  List<Specialty> _specialties = [];
  Specialty? _selectedSpecialty;
  RankingResult? _specialtyRanking;
  DateTime? _lastCloudSync;

  bool _isLoading = true;
  bool _isSyncing = false;
  bool _isSharingCard = false;
  bool _tutorialChecked = false;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  @override
  void dispose() {
    TutorVoiceService.stop();
    super.dispose();
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);

    try {
      final report = await TutorDiagnosisEngine.generateFullReport(
        latestResult: widget.latestResult,
      );
      final manifest = await CatalogService.loadCatalog();
      final selectedInstId = await CatalogService.getSelectedInstitutionId();
      Institution? inst;
      for (final i in manifest.instituciones) {
        if (i.id == selectedInstId) {
          inst = i;
          break;
        }
      }
      inst ??=
          manifest.instituciones.isNotEmpty ? manifest.instituciones.first : null;
      final specialties = inst?.especialidades ?? [];

      final savedSpecId = await TutorDiagnosisEngine.getSelectedSpecialtyId();
      Specialty? activeSpec;
      for (final s in specialties) {
        if (s.id == savedSpecId) {
          activeSpec = s;
          break;
        }
      }
      activeSpec ??= specialties.isNotEmpty ? specialties.first : null;

      final lastSync = await VipCloudSyncService.getLastSyncDate();
      RankingResult? ranking;

      if (mounted && activeSpec != null) {
        final auth = context.read<AuthProvider>();
        ranking = await VipCloudSyncService.fetchSpecialtyRanking(
          user: auth.user,
          specialtyId: activeSpec.id,
          specialtyName: activeSpec.nombre,
        );
      }

      if (mounted) {
        setState(() {
          _report = report;
          _specialties = specialties;
          _selectedSpecialty = activeSpec;
          _lastCloudSync = lastSync;
          _specialtyRanking = ranking;
          _isLoading = false;
        });

        if (!_tutorialChecked) {
          _tutorialChecked = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _launchVipTutorial(force: false);
            }
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _launchVipTutorial({required bool force}) async {
    if (!mounted) return;
    if (force) {
      await TutorialManager.resetTutorial(TutorialManager.hasSeenVipTutorial);
    }
    if (!mounted) return;
    await TutorialManager.showContextualTutorial(
      context: context,
      flagKey: TutorialManager.hasSeenVipTutorial,
      force: force,
      steps: [
        CoachMarkStepConfig(
          identify: 'vip_mascot',
          targetKey: _mascotSectionKey,
          title: 'Tu asistente KAI',
          description:
              '¡Hola! Analizo tus simulacros sin conexión, detecto tu materia más débil y te guío con consejos claros. ¡Tócame para escucharme!',
          mascotState: TutorMascotState.feliz,
          align: ContentAlign.bottom,
        ),
        CoachMarkStepConfig(
          identify: 'vip_error_trainer',
          targetKey: _errorTrainerKey,
          title: 'Entrenador de Errores (Regla 2x)',
          description:
              'Aquí se guardan tus fallos históricos. Una pregunta solo sale de esta bolsa cuando logras acertarla 2 veces seguidas. ¡Así blindas tu nota!',
          mascotState: TutorMascotState.celebrando,
          align: ContentAlign.top,
        ),
      ],
    );
  }

  Future<void> _pickExamDate() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isTutorVip) {
      VipUpgradeModal.show(
        context,
        featureTitle: 'Ruta de Estudio Diaria Personalizada',
        featureDescription:
            'Configura tu fecha oficial del examen ESFM y recibe una meta diaria calculada automáticamente.',
      );
      return;
    }

    final current = _report?.dailyPlan.targetExamDate ??
        TutorDiagnosisEngine.defaultTargetExamDate();
    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: current.isAfter(now) ? current : now.add(const Duration(days: 30)),
      firstDate: now.add(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365 * 2)),
      helpText: 'Fecha Oficial de tu Examen ESFM',
    );

    if (picked != null) {
      FeedbackService.success();
      await TutorDiagnosisEngine.saveTargetExamDate(picked);
      await _loadAllData();
    }
  }

  Future<void> _launchSmartErrorMiniSimulacro() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isTutorVip) {
      VipUpgradeModal.show(
        context,
        featureTitle: 'Entrenador de Errores (Repaso 2x)',
        featureDescription:
            'Convierte tus errores en puntos seguros con repetición espaciada offline de 2 aciertos seguidos.',
      );
      return;
    }

    final pool = _report?.smartErrorPool ?? [];
    if (pool.isEmpty) {
      FeedbackService.success();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.success,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: const Text(
            '¡Bolsa de errores limpia! Completa un simulacro para alimentar el entrenador.',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
        ),
      );
      return;
    }

    FeedbackService.riddle();
    final questions = pool.map((e) => e.question).toList();
    final quiz = context.read<QuizProvider>();
    quiz.startCustomQuestionsSession(
      customQuestions: questions,
      mode: QuizMode.practice,
    );

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PracticeScreen(
          title: 'Mini-Simulacro Errores (${questions.length})',
        ),
      ),
    );

    if (mounted) {
      await _loadAllData();
    }
  }

  Future<void> _shareReportCard() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isTutorVip) {
      VipUpgradeModal.show(
        context,
        featureTitle: 'Boleta de Diagnóstico para WhatsApp',
        featureDescription:
            'Genera y comparte tu boleta oficial con tus avances, precisión y código de referido por WhatsApp.',
      );
      return;
    }

    final report = _report;
    if (report == null || _isSharingCard) return;

    setState(() => _isSharingCard = true);
    try {
      await DiagnosticReportCard.captureAndShare(
        context: context,
        controller: _screenshotController,
        studentName: auth.user?.name ?? 'Postulante ESFM',
        specialtyName: _selectedSpecialty?.nombre ?? 'Admisión ESFM',
        report: report,
        referralCode: auth.referralCode,
      );
    } finally {
      if (mounted) setState(() => _isSharingCard = false);
    }
  }

  Future<void> _syncWithCloud() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isTutorVip) {
      VipUpgradeModal.show(
        context,
        featureTitle: 'Respaldo Cloud & Ranking por Especialidad',
        featureDescription:
            'Sincroniza tu progreso cuando tengas conexión y compite en el Ranking Nacional de tu especialidad.',
      );
      return;
    }

    final report = _report;
    if (report == null || _isSyncing) return;

    setState(() => _isSyncing = true);
    FeedbackService.optionTap();

    try {
      final status = await VipCloudSyncService.backupDiagnosticsToFirestore(
        user: auth.user,
        report: report,
        specialtyId: _selectedSpecialty?.id,
        specialtyName: _selectedSpecialty?.nombre,
      );

      RankingResult? refreshedRanking;
      if (_selectedSpecialty != null) {
        refreshedRanking = await VipCloudSyncService.fetchSpecialtyRanking(
          user: auth.user,
          specialtyId: _selectedSpecialty!.id,
          specialtyName: _selectedSpecialty!.nombre,
        );
      }

      if (mounted) {
        setState(() {
          if (status.lastSyncAt != null) _lastCloudSync = status.lastSyncAt;
          if (refreshedRanking != null) _specialtyRanking = refreshedRanking;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor:
                status.synced ? AppColors.success : AppColors.riveBgNavy,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            content: Text(
              status.message,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  Future<void> _onSpecialtyChanged(Specialty spec) async {
    FeedbackService.optionTap();
    await TutorDiagnosisEngine.saveSelectedSpecialtyId(spec.id);
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final ranking = await VipCloudSyncService.fetchSpecialtyRanking(
      user: auth.user,
      specialtyId: spec.id,
      specialtyName: spec.nombre,
    );
    if (mounted) {
      setState(() {
        _selectedSpecialty = spec;
        _specialtyRanking = ranking;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthProvider>();
    final isVip = auth.isTutorVip;
    final report = _report;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.crown, size: 18, color: AppColors.coinGold),
            const SizedBox(width: 8),
            Text(
              'Centro Tutor Premium',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w800,
                fontSize: 18,
                color: isDark ? Colors.white : AppColors.riveBgNavy,
              ),
            ),
          ],
        ),
        actions: [
          const Center(
            child: Padding(
              padding: EdgeInsets.only(right: 4),
              child: TutorVisibilityToggleButton(compact: true),
            ),
          ),
          IconButton(
            tooltip: 'Ver evolución de KAI',
            icon: Icon(
              LucideIcons.bot,
              size: 19,
              color: isDark ? Colors.white70 : AppColors.riveBgNavy,
            ),
            onPressed: () => RoboBotEvolutionSheet.show(context),
          ),
          // Botón de voz global de Robo-Bot
          ValueListenableBuilder<bool>(
            valueListenable: TutorVoiceService.voiceEnabledNotifier,
            builder: (_, voiceOn, __) {
              return IconButton(
                tooltip: voiceOn
                    ? 'Silenciar voz de KAI'
                    : 'Activar voz de KAI',
                icon: Icon(
                  voiceOn ? LucideIcons.volume2 : LucideIcons.volumeX,
                  size: 20,
                  color: voiceOn ? AppColors.success : Colors.grey,
                ),
                onPressed: () async {
                  FeedbackService.optionTap();
                  final next = await TutorVoiceService.toggleVoice();
                  if (next && report != null) {
                    TutorVoiceService.speak(report.owlCoachingMessage, force: true);
                  }
                },
              );
            },
          ),
        ],
      ),
      body: _isLoading || report == null
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.coinGold),
            )
          : RefreshIndicator(
              onRefresh: _loadAllData,
              color: AppColors.coinGold,
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 48),
                children: [
                  if (!isVip) ...[
                    _buildPreviewUpgradeBanner(context),
                    const SizedBox(height: 14),
                  ],

                  // 1. HERO: Mascota Búho Tutor con Voz y Diagnóstico
                  Container(
                    key: _mascotSectionKey,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF17203A), Color(0xFF2B1E5C)],
                      ),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: AppColors.coinGold.withOpacity(0.45),
                        width: 1.4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF17203A).withOpacity(0.28),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TutorMascotWidget(
                          state: report.recommendedMascotState,
                          size: 96,
                          darkSurface: true,
                          autoSpeak: isVip,
                          title: report.owlHeadline,
                          message: report.owlCoachingMessage,
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _heroChip(
                              LucideIcons.target,
                              'Precisión: ${report.overallAccuracy.toStringAsFixed(1)}%',
                              AppColors.success,
                            ),
                            _heroChip(
                              LucideIcons.clock,
                              report.averageSecondsPerQuestion > 0
                                  ? 'Ritmo: ${report.averageSecondsPerQuestion.toStringAsFixed(0)}s/preg'
                                  : '100% Offline',
                              AppColors.riveAccentBlue,
                            ),
                            _heroChip(
                              LucideIcons.flame,
                              report.dailyPlan.intensityLabel,
                              AppColors.coinGold,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 44,
                          child: ElevatedButton.icon(
                            onPressed: () => TutorAiChatSheet.show(context),
                            icon: const Icon(
                              LucideIcons.sparkles,
                              size: 16,
                            ),
                            label: Text(
                              'Preguntar / Explicación paso a paso',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.coinGold,
                              foregroundColor: AppColors.riveBgNavy,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // 2. ENTRENADOR DE ERRORES (Repaso Inteligente 2x)
                  _buildSmartErrorTrainerCard(report, isDark, isVip),

                  const SizedBox(height: 18),

                  // 3. RUTA DE ESTUDIO DIARIA HACIA EL EXAMEN ESFM
                  _buildDailyStudyPlanCard(report, isDark, isVip),

                  const SizedBox(height: 18),

                  // 4. ANÁLISIS POR ÁREA Y PATRONES DETECTADOS
                  _buildAreaAndPatternsCard(report, isDark),

                  const SizedBox(height: 18),

                  // 5. BOLETA DE DIAGNÓSTICO COMPARTIBLE POR WHATSAPP
                  _buildShareableCardSection(auth, report, isDark, isVip),

                  const SizedBox(height: 18),

                  // 6. SINCRONIZACIÓN CLOUD & RANKING NACIONAL POR ESPECIALIDAD
                  _buildCloudAndSpecialtyRankingSection(auth, isDark, isVip),
                ],
              ),
            ),
    );
  }

  Widget _buildPreviewUpgradeBanner(BuildContext context) {
    return InkWell(
      onTap: () => VipUpgradeModal.show(context),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            const Icon(LucideIcons.lock, color: Color(0xFF17203A), size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Vista previa • Activa Plan Tutor Premium (100 Bs) para desbloquear todas las acciones.',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF17203A),
                ),
              ),
            ),
            const Icon(LucideIcons.chevronRight,
                color: Color(0xFF17203A), size: 18),
          ],
        ),
      ),
    );
  }

  Widget _heroChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.18),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmartErrorTrainerCard(
    TutorDiagnosisReport report,
    bool isDark,
    bool isVip,
  ) {
    final pending = report.pendingErrorsCount;
    final oneAway = report.oneAwayFromMasteryCount;
    final recurrent = report.recurrentErrorsCount;

    return Container(
      key: _errorTrainerKey,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: (pending > 0 ? AppColors.riveAccentPink : AppColors.success)
              .withOpacity(0.4),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.22 : 0.04),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.riveAccentPink.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  LucideIcons.repeat,
                  color: AppColors.riveAccentPink,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Entrenador de Errores (Regla 2x)',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : AppColors.riveBgNavy,
                      ),
                    ),
                    Text(
                      'Una pregunta sale solo al acertarla 2 veces seguidas',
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
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _statBox(
                  isDark,
                  '$pending',
                  'En bolsa',
                  AppColors.riveAccentPink,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _statBox(
                  isDark,
                  '$oneAway',
                  'A 1 acierto (1/2)',
                  AppColors.success,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _statBox(
                  isDark,
                  '$recurrent',
                  'Recurrentes',
                  AppColors.coinGold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _launchSmartErrorMiniSimulacro,
              icon: Icon(
                isVip ? LucideIcons.play : LucideIcons.lock,
                size: 17,
              ),
              label: Text(
                pending > 0
                    ? 'Lanzar Mini-Simulacro de Errores ($pending)'
                    : 'Bolsa de Errores Dominada',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    pending > 0 ? AppColors.riveAccentPink : AppColors.success,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyStudyPlanCard(
    TutorDiagnosisReport report,
    bool isDark,
    bool isVip,
  ) {
    final plan = report.dailyPlan;
    final formattedDate = DateFormat('dd/MM/yyyy').format(plan.targetExamDate);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.primary.withOpacity(0.35),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  LucideIcons.calendarCheck,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ruta de Estudio Diaria',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : AppColors.riveBgNavy,
                      ),
                    ),
                    Text(
                      'Examen ESFM: $formattedDate (${plan.daysRemaining} días)',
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
              TextButton.icon(
                onPressed: _pickExamDate,
                icon: Icon(
                  isVip ? LucideIcons.calendar : LucideIcons.lock,
                  size: 14,
                ),
                label: const Text(
                  'Fecha',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.surfaceElevatedDark
                  : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Meta de hoy: ${plan.dailyQuestionGoal} preguntas',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : AppColors.riveBgNavy,
                      ),
                    ),
                    Text(
                      '~${plan.estimatedDailyMinutes} min',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '• ${plan.dailyWeakAreaGoal} preguntas en: ${plan.focusArea}',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  ),
                ),
                if (plan.dailyErrorReviewGoal > 0) ...[
                  const SizedBox(height: 3),
                  Text(
                    '• ${plan.dailyErrorReviewGoal} preguntas del Repaso Inteligente de Errores',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAreaAndPatternsCard(TutorDiagnosisReport report, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.activity,
                  color: AppColors.rivePurpleCard, size: 19),
              const SizedBox(width: 8),
              Text(
                'Radiografía por Área & Patrones',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : AppColors.riveBgNavy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (report.areaBreakdown.isEmpty)
            Text(
              'Aún no hay suficientes respuestas para trazar áreas. Completa un simulacro o práctica para ver tu análisis.',
              style: TextStyle(
                fontSize: 12.5,
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              ),
            )
          else
            ...report.areaBreakdown.take(5).map((area) {
              final color = area.accuracyPercentage >= 75
                  ? AppColors.success
                  : (area.accuracyPercentage >= 51
                      ? AppColors.coinGold
                      : AppColors.error);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: AutoScrollText(
                            area.areaName,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white : AppColors.riveBgNavy,
                            ),
                          ),
                        ),
                        Text(
                          '${area.accuracyPercentage.toStringAsFixed(0)}% (${area.correctCount}/${area.totalQuestions})',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: (area.accuracyPercentage / 100.0).clamp(0.0, 1.0),
                        minHeight: 7,
                        backgroundColor: isDark
                            ? AppColors.surfaceElevatedDark
                            : const Color(0xFFE2E8F0),
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                      ),
                    ),
                  ],
                ),
              );
            }),

          if (report.patterns.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Divider(height: 1),
            const SizedBox(height: 12),
            ...report.patterns.map(
              (p) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.coinGold.withOpacity(isDark ? 0.12 : 0.09),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.coinGold.withOpacity(0.35)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(LucideIcons.triangleAlert,
                        size: 16, color: AppColors.coinGold),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.title,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: isDark ? Colors.white : AppColors.riveBgNavy,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            p.recommendation,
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
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildShareableCardSection(
    AuthProvider auth,
    TutorDiagnosisReport report,
    bool isDark,
    bool isVip,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Boleta Compartible por WhatsApp',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: isDark ? Colors.white : AppColors.riveBgNavy,
          ),
        ),
        const SizedBox(height: 10),
        Screenshot(
          controller: _screenshotController,
          child: DiagnosticReportCard(
            studentName: auth.user?.name ?? 'Postulante ESFM',
            specialtyName: _selectedSpecialty?.nombre ?? 'Admisión ESFM',
            report: report,
            referralCode: auth.referralCode,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            onPressed: _isSharingCard ? null : _shareReportCard,
            icon: _isSharingCard
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(
                    isVip ? LucideIcons.share2 : LucideIcons.lock,
                    size: 17,
                  ),
            label: Text(
              _isSharingCard
                  ? 'Generando Boleta...'
                  : 'Compartir Boleta por WhatsApp',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF10B981),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCloudAndSpecialtyRankingSection(
    AuthProvider auth,
    bool isDark,
    bool isVip,
  ) {
    final ranking = _specialtyRanking;
    final syncLabel = _lastCloudSync != null
        ? 'Último respaldo: ${DateFormat('dd/MM HH:mm').format(_lastCloudSync!)}'
        : 'Respaldo opcional cuando tengas conexión';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.cloud, color: AppColors.primary, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ranking Nacional por Especialidad',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : AppColors.riveBgNavy,
                      ),
                    ),
                    Text(
                      syncLabel,
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: _isSyncing ? null : _syncWithCloud,
                icon: _isSyncing
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        isVip ? LucideIcons.refreshCw : LucideIcons.lock,
                        size: 14,
                      ),
                label: const Text(
                  'Sincronizar',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),

          if (_specialties.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _specialties.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (ctx, idx) {
                  final spec = _specialties[idx];
                  final selected = _selectedSpecialty?.id == spec.id;
                  return ChoiceChip(
                    label: Text(
                      spec.sigla.isNotEmpty ? spec.sigla : spec.nombre,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? Colors.white
                            : (isDark ? Colors.white70 : AppColors.riveBgNavy),
                      ),
                    ),
                    selected: selected,
                    selectedColor: AppColors.primary,
                    onSelected: (_) => _onSpecialtyChanged(spec),
                  );
                },
              ),
            ),
          ],

          const SizedBox(height: 12),
          if (ranking != null)
            ...ranking.entries.take(5).map((entry) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: entry.isCurrentUser
                      ? AppColors.primary.withOpacity(0.12)
                      : (isDark
                          ? AppColors.surfaceElevatedDark
                          : const Color(0xFFF8FAFC)),
                  borderRadius: BorderRadius.circular(14),
                  border: entry.isCurrentUser
                      ? Border.all(color: AppColors.primary.withOpacity(0.45))
                      : null,
                ),
                child: Row(
                  children: [
                    Text(
                      '#${entry.rank}',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                        color: entry.rank <= 3
                            ? AppColors.coinGold
                            : AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AutoScrollText(
                        entry.isCurrentUser ? '${entry.name} (Tú)' : entry.name,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : AppColors.riveBgNavy,
                        ),
                      ),
                    ),
                    Text(
                      entry.score,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _statBox(bool isDark, String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(isDark ? 0.14 : 0.09),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          AutoScrollText(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
            ),
          ),
        ],
      ),
    );
  }
}
