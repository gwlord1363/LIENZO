import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/services/feedback_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../onboarding/onboarding_profile_service.dart';
import '../onboarding/welcome_onboarding_screen.dart';
import 'tutor_mascot_widget.dart';
import 'tutor_voice_service.dart';

/// Onboarding conversacional interactivo de primera vez para **KAI · Kamui IA**:
/// 1) Animación de entrada: KAI vuela desde el botón flotante al centro y asciende
///    arriba del texto conversacional.
/// 2) Demostraciones animadas paso a paso (el usuario toca la pantalla para avanzar):
///    - Texto claro paso a paso
///    - Ilustraciones / pizarras dinámicas (ejemplo en vivo)
///    - Análisis de errores y prácticas a medida
///    - Interfaz con tutores por materia e ícono de historial (`☰`)
/// 3) Progressive Profiling rápido (estilo de explicación + área prioritaria).
/// 4) Aceptación de Términos y Servicio de KAI IA (se muestra solo una vez).
class KaiConversationalOnboardingScreen extends StatefulWidget {
  final String? userId;
  final String studentName;
  final VoidCallback onCompleted;
  final bool skipFlightForTest;

  const KaiConversationalOnboardingScreen({
    super.key,
    required this.userId,
    required this.studentName,
    required this.onCompleted,
    this.skipFlightForTest = false,
  });

  @override
  State<KaiConversationalOnboardingScreen> createState() =>
      _KaiConversationalOnboardingScreenState();
}

class _KaiConversationalOnboardingScreenState
    extends State<KaiConversationalOnboardingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flightCtrl;
  bool _flightComplete = false;

  // Pasos 0..4: Demos táctiles (toca pantalla para continuar)
  // Paso 5: Progressive Profiling (estilo + materia prioritaria)
  // Paso 6: Términos y servicio de KAI IA
  int _step = 0;
  static const int _totalSteps = 7;

  String _selectedStyle = 'paso_a_paso';
  String _selectedSubject = 'Razonamiento Lógico';
  bool _acceptedTerms = false;
  bool _saving = false;

  static const List<({String id, String label, String hint, IconData icon})>
      _styleOptions = [
    (
      id: 'directo',
      label: 'Directo al grano',
      hint: 'Respuestas breves y rápidas',
      icon: LucideIcons.zap,
    ),
    (
      id: 'paso_a_paso',
      label: 'Paso a paso detallado',
      hint: 'Cada operación y razón bien explicada',
      icon: LucideIcons.listOrdered,
    ),
    (
      id: 'visual',
      label: 'Con esquemas visuales',
      hint: 'Diagramas y ejemplos gráficos',
      icon: LucideIcons.layoutGrid,
    ),
  ];

  static const List<String> _subjectOptions = [
    'Comprensión Lectora',
    'Razonamiento Lógico',
    'Conocimientos Generales',
    'Matemática y Física',
    'Química y Biología',
  ];

  String get _firstName {
    final clean = widget.studentName.trim();
    if (clean.isEmpty) return 'Postulante';
    return clean.split(RegExp(r'\s+')).first;
  }

  bool get _isTapStoryStep => _step <= 4;

  TutorMascotState get _kaiState {
    switch (_step) {
      case 0:
        return TutorMascotState.saludando;
      case 1:
        return TutorMascotState.feliz;
      case 2:
        return TutorMascotState.celebrando;
      case 3:
        return TutorMascotState.pensando;
      case 4:
        return TutorMascotState.feliz;
      case 5:
        return TutorMascotState.saludando;
      case 6:
      default:
        return _acceptedTerms
            ? TutorMascotState.celebrando
            : TutorMascotState.feliz;
    }
  }

  String get _stepTitle {
    switch (_step) {
      case 0:
        return '¡Hola $_firstName! Soy KAI, tu asistente IA de Kamui.';
      case 1:
        return 'Puedo explicarte cualquier tema en texto claro y directo.';
      case 2:
        return 'También genero ilustraciones y pizarras animadas paso a paso.';
      case 3:
        return 'Analizo tus errores y armo prácticas enfocadas en lo que te cuesta.';
      case 4:
        return 'Tienes docentes especialistas por materia e historial guardado.';
      case 5:
        return '¿Cómo prefieres que te explique, $_firstName?';
      case 6:
      default:
        return 'Un último paso: uso responsable de KAI IA.';
    }
  }

  String get _stepSubtitle {
    switch (_step) {
      case 0:
        return 'Te mostraré en unos segundos todo lo que podemos lograr juntos para tu ingreso a la ESFM.';
      case 1:
        return 'Ideal para resolver dudas rápidas de comprensión lectora, normativa, pedagogía o ejercicios.';
      case 2:
        return 'Cuando un problema de Matemática, Física o Química es visual, lo dibujo frente a ti.';
      case 3:
        return 'Cada vez que fallas una pregunta, puedo explicarte por qué y preparar bloques de refuerzo.';
      case 4:
        return 'Desliza el carrusel de materias para cambiar de tutor, o toca el ícono ☰ arriba a la izquierda para ver tu historial.';
      case 5:
        return 'Personaliza mi estilo para que cada explicación se adapte a tu ritmo.';
      case 6:
      default:
        return 'Revisa y acepta los términos para entrar a tu espacio de estudio con KAI.';
    }
  }

  @override
  void initState() {
    super.initState();
    _flightCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    _loadExistingPriority();

    if (widget.skipFlightForTest) {
      _flightCtrl.value = 1.0;
      _flightComplete = true;
    } else {
      _flightCtrl.forward().whenComplete(() {
        if (mounted) {
          setState(() => _flightComplete = true);
          _speakCurrentStep();
        }
      });
    }
  }

  void _speakCurrentStep() {
    if (!TutorVoiceService.isVoiceEnabled || widget.skipFlightForTest) return;
    final includeName = _step == 0 || _step == 5;
    TutorVoiceService.playPreloadedWithName(
      assetKey: 'kai_onboarding_step_$_step',
      studentName: includeName ? _firstName : null,
      fallbackText: '$_stepTitle $_stepSubtitle',
    );
  }

  Future<void> _loadExistingPriority() async {
    final profile = await OnboardingProfileService.loadProfile(widget.userId);
    if (!mounted || profile == null) return;
    if (profile.materiaPrioritaria.isNotEmpty) {
      setState(() => _selectedSubject = profile.materiaPrioritaria);
    }
    if (profile.estiloExplicacionKai.isNotEmpty) {
      setState(() => _selectedStyle = profile.estiloExplicacionKai);
    }
  }

  @override
  void dispose() {
    TutorVoiceService.stop();
    _flightCtrl.dispose();
    super.dispose();
  }

  void _advanceStep() {
    if (!_flightComplete) return;
    if (_step < _totalSteps - 1) {
      FeedbackService.optionTap();
      setState(() => _step++);
      _speakCurrentStep();
    }
  }

  void _goBack() {
    FeedbackService.optionTap();
    if (_step > 0) {
      setState(() => _step--);
      _speakCurrentStep();
    } else {
      TutorVoiceService.stop();
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _finishAndEnterKai() async {
    if (!_acceptedTerms || _saving) return;
    TutorVoiceService.stop();
    FeedbackService.success();
    setState(() => _saving = true);
    await OnboardingProfileService.markKaiOnboardingCompleted(
      uid: widget.userId,
      estiloExplicacion: _selectedStyle,
      materiaPrioritaria: _selectedSubject,
    );
    if (!mounted) return;
    widget.onCompleted();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = AppColors.accent(isDark);

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _flightCtrl,
          builder: (context, _) {
            final t = _flightCtrl.value;

            // Fase A (0.0 -> 0.55): vuela desde esquina inferior derecha al centro agrandándose
            // Fase B (0.55 -> 1.0): asciende suavemente hacia la parte superior sobre el texto
            if (!_flightComplete) {
              final Alignment alignment;
              final double scale;
              if (t < 0.55) {
                final p = const Cubic(0.22, 1, 0.36, 1).transform(t / 0.55);
                alignment = Alignment.lerp(
                  const Alignment(0.85, 0.85),
                  Alignment.center,
                  p,
                )!;
                scale = 0.65 + (0.60 * p);
              } else {
                final p = const Cubic(0.22, 1, 0.36, 1)
                    .transform((t - 0.55) / 0.45);
                alignment = Alignment.lerp(
                  Alignment.center,
                  const Alignment(0.0, -0.62),
                  p,
                )!;
                scale = 1.25 - (0.25 * p);
              }

              return Stack(
                children: [
                  Align(
                    alignment: alignment,
                    child: Transform.scale(
                      scale: scale,
                      child: const TutorMascotWidget(
                        state: TutorMascotState.saludando,
                        size: 86,
                        showSpeechBubble: false,
                        interactive3dTilt: false,
                      ),
                    ),
                  ),
                ],
              );
            }

            return Column(
              children: [
                // Barra superior con progreso y volver
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 16, 4),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: _step == 0 ? 'Cerrar' : 'Anterior',
                        onPressed: _goBack,
                        icon: Icon(
                          _step == 0 ? LucideIcons.x : LucideIcons.arrowLeft,
                          size: 20,
                          color: AppColors.textPrimary(isDark),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'KAI · Kamui IA',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary(isDark),
                        ),
                      ),
                      const Spacer(),
                      ValueListenableBuilder<bool>(
                        valueListenable: TutorVoiceService.voiceEnabledNotifier,
                        builder: (_, voiceOn, __) => IconButton(
                          tooltip: voiceOn
                              ? 'Silenciar voz de KAI'
                              : 'Activar voz de KAI',
                          onPressed: () async {
                            FeedbackService.optionTap();
                            final enabled =
                                await TutorVoiceService.toggleVoice();
                            if (enabled && mounted) {
                              _speakCurrentStep();
                            }
                          },
                          icon: Icon(
                            voiceOn ? LucideIcons.volume2 : LucideIcons.volumeX,
                            size: 18,
                            color: voiceOn
                                ? accent
                                : AppColors.textMuted(isDark),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(_totalSteps, (i) {
                          final active = i <= _step;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: const EdgeInsets.only(left: 4),
                            width: i == _step ? 18 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: active
                                  ? accent
                                  : AppColors.hairlineStrong(isDark),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),

                // Contenido principal: en pasos 0..4 tocar cualquier parte avanza al siguiente paso
                Expanded(
                  child: GestureDetector(
                    key: const ValueKey('kai_onboarding_tap_area'),
                    behavior: HitTestBehavior.opaque,
                    onTap: _isTapStoryStep ? _advanceStep : null,
                    child: Center(
                      child: SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(22, 10, 22, 24),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 460),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // KAI siempre visible arriba del texto conversacional
                              TutorMascotWidget(
                                state: _kaiState,
                                size: 84,
                                showSpeechBubble: false,
                                interactive3dTilt: false,
                              ),
                              const SizedBox(height: 16),

                              // Texto principal escribiéndose sin reflow
                              StableTypewriterText(
                                key: ValueKey('kai_onb_title_$_step'),
                                text: _stepTitle,
                                charDelay: const Duration(milliseconds: 16),
                                isDark: isDark,
                                textAlign: TextAlign.center,
                                fontSize: 21,
                                onFinished: () {},
                              ),
                              const SizedBox(height: 8),

                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 240),
                                child: Text(
                                  _stepSubtitle,
                                  key: ValueKey('kai_onb_sub_$_step'),
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.inter(
                                    fontSize: 13.5,
                                    height: 1.45,
                                    color: AppColors.textSecondary(isDark),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 20),

                              // Demostración animada o formulario del paso actual
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 280),
                                switchInCurve: const Cubic(0.22, 1, 0.36, 1),
                                child: KeyedSubtree(
                                  key: ValueKey('kai_onb_demo_$_step'),
                                  child: _buildStepBody(isDark),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Indicador inferior de interacción (solo en pasos táctiles 0..4)
                if (_isTapStoryStep)
                  GestureDetector(
                    onTap: _advanceStep,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Toca la pantalla para continuar',
                            style: GoogleFonts.inter(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: accent,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            LucideIcons.arrowRight,
                            size: 14,
                            color: accent,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildStepBody(bool isDark) {
    switch (_step) {
      case 0:
        return _DemoPillRow(
          isDark: isDark,
          items: const [
            (LucideIcons.messageSquare, 'Texto claro'),
            (LucideIcons.sparkles, 'Ilustraciones'),
            (LucideIcons.target, 'Tus errores'),
            (LucideIcons.graduationCap, 'Por materia'),
          ],
        );
      case 1:
        return _TextAnswerMiniDemo(isDark: isDark);
      case 2:
        return _IllustrationMiniDemo(isDark: isDark);
      case 3:
        return _ErrorAnalysisMiniDemo(isDark: isDark);
      case 4:
        return _SubjectsAndHistoryMiniDemo(isDark: isDark);
      case 5:
        return _buildProgressiveProfilingStep(isDark);
      case 6:
      default:
        return _buildTermsStep(isDark);
    }
  }

  Widget _buildProgressiveProfilingStep(bool isDark) {
    final accent = AppColors.accent(isDark);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final opt in _styleOptions) ...[
          InkWell(
            onTap: () {
              FeedbackService.optionTap();
              setState(() => _selectedStyle = opt.id);
            },
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: _selectedStyle == opt.id
                    ? accent.withValues(alpha: isDark ? 0.16 : 0.09)
                    : AppColors.surface(isDark),
                borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                border: Border.all(
                  color: _selectedStyle == opt.id
                      ? accent
                      : AppColors.hairline(isDark),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    opt.icon,
                    size: 17,
                    color: _selectedStyle == opt.id
                        ? accent
                        : AppColors.textSecondary(isDark),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          opt.label,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary(isDark),
                          ),
                        ),
                        Text(
                          opt.hint,
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: AppColors.textSecondary(isDark),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_selectedStyle == opt.id)
                    Icon(LucideIcons.check, size: 16, color: accent),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 8),
        Text(
          'Área que más quieres reforzar con KAI',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted(isDark),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: _subjectOptions.map((subj) {
            final selected = _selectedSubject == subj;
            return InkWell(
              onTap: () {
                FeedbackService.optionTap();
                setState(() => _selectedSubject = subj);
              },
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: selected
                      ? accent.withValues(alpha: isDark ? 0.18 : 0.10)
                      : AppColors.surface(isDark),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: selected ? accent : AppColors.hairline(isDark),
                  ),
                ),
                child: Text(
                  subj,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color:
                        selected ? accent : AppColors.textSecondary(isDark),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 18),
        FilledButton(
          key: const ValueKey('kai_profiling_continue_btn'),
          onPressed: _advanceStep,
          child: const Text('Continuar'),
        ),
      ],
    );
  }

  Widget _buildTermsStep(bool isDark) {
    final accent = AppColors.accent(isDark);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface(isDark),
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            border: Border.all(color: AppColors.hairline(isDark)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _TermBullet(
                isDark: isDark,
                icon: LucideIcons.graduationCap,
                text:
                    'KAI es un asistente educativo de apoyo para tu preparación ESFM; verifica siempre con el material oficial.',
              ),
              const SizedBox(height: 10),
              _TermBullet(
                isDark: isDark,
                icon: LucideIcons.shieldCheck,
                text:
                    'KAI nunca interviene durante los Simulacros Oficiales reales para respetar tu evaluación cronometrada.',
              ),
              const SizedBox(height: 10),
              _TermBullet(
                isDark: isDark,
                icon: LucideIcons.zap,
                text:
                    'Tus consultas usan tu energía diaria según tu plan activo (iniciando siempre en modo IA Básica económica).',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        InkWell(
          key: const ValueKey('kai_terms_checkbox_tile'),
          onTap: () {
            FeedbackService.optionTap();
            setState(() => _acceptedTerms = !_acceptedTerms);
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: _acceptedTerms
                  ? accent.withValues(alpha: isDark ? 0.14 : 0.08)
                  : AppColors.surfaceRaised(isDark),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _acceptedTerms ? accent : AppColors.hairline(isDark),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  _acceptedTerms ? LucideIcons.checkSquare : LucideIcons.square,
                  size: 19,
                  color: _acceptedTerms
                      ? accent
                      : AppColors.textSecondary(isDark),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Acepto los términos y condiciones de uso de KAI · Kamui IA',
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary(isDark),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          key: const ValueKey('kai_accept_terms_btn'),
          onPressed: (_acceptedTerms && !_saving) ? _finishAndEnterKai : null,
          icon: const Icon(LucideIcons.sparkles, size: 16),
          label: Text(
            _saving ? 'Preparando tu espacio...' : 'Aceptar y abrir KAI',
          ),
        ),
      ],
    );
  }
}

class _DemoPillRow extends StatelessWidget {
  final bool isDark;
  final List<(IconData, String)> items;

  const _DemoPillRow({required this.isDark, required this.items});

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accent(isDark);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: items.map((e) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surface(isDark),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.hairline(isDark)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(e.$1, size: 14, color: accent),
              const SizedBox(width: 6),
              Text(
                e.$2,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary(isDark),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

/// Mini-demo de respuesta en texto claro (Paso 1)
class _TextAnswerMiniDemo extends StatelessWidget {
  final bool isDark;
  const _TextAnswerMiniDemo({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accent(isDark);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: AppColors.hairline(isDark)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '¿Cuáles son los 4 momentos de la Ley 070?',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(LucideIcons.bot, size: 13, color: accent),
              const SizedBox(width: 5),
              Text(
                'KAI • Pedagogía ESFM',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted(isDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '1. Práctica (partir de la experiencia)\n'
            '2. Teoría (análisis y conceptos)\n'
            '3. Valoración (reflexión ética)\n'
            '4. Producción (creación tangible/intangible)',
            style: GoogleFonts.inter(
              fontSize: 12.5,
              height: 1.45,
              color: AppColors.textPrimary(isDark),
            ),
          ),
        ],
      ),
    );
  }
}

/// Mini-demo animada de ilustración / Diagrama de Venn en vivo (Paso 2)
class _IllustrationMiniDemo extends StatefulWidget {
  final bool isDark;
  const _IllustrationMiniDemo({required this.isDark});

  @override
  State<_IllustrationMiniDemo> createState() => _IllustrationMiniDemoState();
}

class _IllustrationMiniDemoState extends State<_IllustrationMiniDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final accent = AppColors.accent(isDark);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(LucideIcons.clapperboard, size: 14, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Ejemplo visual · Conjuntos ESFM',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary(isDark),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Interactivo',
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 112,
            width: double.infinity,
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (_, __) => CustomPaint(
                painter: _MiniVennDemoPainter(
                  progress: Curves.easeOutCubic.transform(_ctrl.value),
                  isDark: isDark,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'n(M ∩ F) = 23 + 20 − 35 = 8 postulantes',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniVennDemoPainter extends CustomPainter {
  final double progress;
  final bool isDark;

  _MiniVennDemoPainter({required this.progress, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height * 0.52;
    final r = math.min(size.height * 0.42, size.width * 0.22) * progress;
    final leftCenter = Offset(size.width * 0.41, cy);
    final rightCenter = Offset(size.width * 0.59, cy);

    final leftFill = Paint()
      ..color = AppColors.primary.withValues(alpha: isDark ? 0.26 : 0.16);
    final rightFill = Paint()
      ..color = AppColors.success.withValues(alpha: isDark ? 0.24 : 0.16);
    final leftStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = AppColors.kamuiCyan;
    final rightStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = AppColors.positive(isDark);

    canvas.drawCircle(leftCenter, r, leftFill);
    canvas.drawCircle(rightCenter, r, rightFill);
    canvas.drawCircle(leftCenter, r, leftStroke);
    canvas.drawCircle(rightCenter, r, rightStroke);

    if (progress > 0.65) {
      final textAlpha = ((progress - 0.65) / 0.35).clamp(0.0, 1.0);
      void drawLabel(String txt, Offset pos, Color color, double fs) {
        final tp = TextPainter(
          text: TextSpan(
            text: txt,
            style: TextStyle(
              fontSize: fs,
              fontWeight: FontWeight.w700,
              color: color.withValues(alpha: textAlpha),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
      }

      final ink = AppColors.textPrimary(isDark);
      drawLabel('15', leftCenter - Offset(r * 0.35, 0), ink, 13);
      drawLabel('8', Offset(size.width * 0.50, cy), AppColors.kamuiCyan, 15);
      drawLabel('12', rightCenter + Offset(r * 0.35, 0), ink, 13);
    }
  }

  @override
  bool shouldRepaint(covariant _MiniVennDemoPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isDark != isDark;
}

/// Mini-demo de análisis de errores y refuerzo (Paso 3)
class _ErrorAnalysisMiniDemo extends StatelessWidget {
  final bool isDark;
  const _ErrorAnalysisMiniDemo({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accent(isDark);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: AppColors.hairline(isDark)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _MiniBarRow(
            label: 'Comprensión Lectora',
            pct: 0.86,
            color: AppColors.positive(isDark),
            isDark: isDark,
          ),
          const SizedBox(height: 8),
          _MiniBarRow(
            label: 'Razonamiento Lógico',
            pct: 0.54,
            color: AppColors.coinGold,
            isDark: isDark,
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: isDark ? 0.14 : 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(LucideIcons.rotateCcw, size: 14, color: accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Refuerzo sugerido: 10 preguntas de Razonamiento Lógico',
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: accent,
                    ),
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

class _MiniBarRow extends StatelessWidget {
  final String label;
  final double pct;
  final Color color;
  final bool isDark;

  const _MiniBarRow({
    required this.label,
    required this.pct,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary(isDark),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${(pct * 100).round()}%',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 6,
            backgroundColor: AppColors.surfaceRaised(isDark),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

/// Mini-preview de la interfaz de tutores por materia + botón historial (Paso 4)
class _SubjectsAndHistoryMiniDemo extends StatelessWidget {
  final bool isDark;
  const _SubjectsAndHistoryMiniDemo({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accent(isDark);
    const subjects = [
      'General',
      'Matemática',
      'Física',
      'Química',
      'Biología',
      'Historia',
      'Lenguaje',
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: AppColors.hairline(isDark)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: accent),
                ),
                child: Icon(LucideIcons.menu, size: 15, color: accent),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Toca ☰ arriba a la izquierda para abrir tu historial de chats',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary(isDark),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 30,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: subjects.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (_, i) {
                final active = i == 1;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active ? accent : AppColors.surfaceRaised(isDark),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    subjects[i],
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: active
                          ? Colors.white
                          : AppColors.textSecondary(isDark),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TermBullet extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final String text;

  const _TermBullet({
    required this.isDark,
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.accent(isDark)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              height: 1.4,
              color: AppColors.textSecondary(isDark),
            ),
          ),
        ),
      ],
    );
  }
}
