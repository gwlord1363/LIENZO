import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/catalog/catalog_model.dart';
import '../../core/services/feedback_service.dart';
import '../../core/theme/app_colors.dart';

enum SmartIntentType {
  openStudyHub,
  openPdfOfficial,
  openFlashcards,
  openReadings,
  openPracticeHub,
  launchQuickPractice,
  launchRealExam,
  launchMistakesReview,
  openApplicantsGraph,
  openRanking,
  openKaiChat,
  openExamTips,
  openAnalytics,
  openProfile,
  openPlans,
  launchDynamicModule,
}

class SmartIntentMatch {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final SmartIntentType type;
  final AcademicModule? module;
  final int score;

  const SmartIntentMatch({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.type,
    this.module,
    required this.score,
  });
}

/// Motor determinista de resolución de intención y búsqueda sobre el catálogo dinámico.
/// Permite escribir en lenguaje natural ("quiero hacer un simulacro", "leer pdf",
/// "ver cuántos postulan a mi esfm", "preguntar a kai") o buscar cualquier módulo del manifiesto.
class SmartIntentResolver {
  static String _norm(String input) {
    return input
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ñ', 'n')
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static List<SmartIntentMatch> resolve({
    required String query,
    required List<AcademicModule> modules,
  }) {
    final q = _norm(query);
    if (q.isEmpty) return const [];
    final tokens = q.split(' ').where((t) => t.length >= 2).toList();

    final List<SmartIntentMatch> results = [];

    // 1. Módulos dinámicos del catálogo (cero nombres quemados)
    for (final mod in modules) {
      final hayTitle = _norm(mod.titulo);
      final hayDesc = _norm('${mod.descripcion} ${mod.tipoSubcategoria}');
      int score = 0;

      if (hayTitle == q) score += 120;
      if (hayTitle.contains(q)) score += 80;
      if (hayDesc.contains(q)) score += 40;

      for (final t in tokens) {
        if (hayTitle.contains(t)) score += 28;
        if (hayDesc.contains(t)) score += 12;
      }

      if (score > 0) {
        results.add(
          SmartIntentMatch(
            id: 'mod_${mod.id}',
            title: mod.titulo,
            subtitle: mod.totalPreguntas > 0
                ? 'Módulo · ${mod.totalPreguntas} preguntas'
                : 'Módulo de preparación',
            icon: LucideIcons.bookOpen,
            type: SmartIntentType.launchDynamicModule,
            module: mod,
            score: score,
          ),
        );
      }
    }

    // 2. Intenciones de usuario y módulos del sistema
    final intents = <_IntentRule>[
      const _IntentRule(
        id: 'intent_real_exam',
        title: 'Simulacro real cronometrado',
        subtitle: 'Examen completo sin KAI · nota al finalizar',
        icon: LucideIcons.timer,
        type: SmartIntentType.launchRealExam,
        keywords: [
          'simulacro',
          'examen real',
          'cronometro',
          'cronometrado',
          '100 preguntas',
          'prueba real',
          'evaluarme',
          'medir',
          'examen',
        ],
      ),
      const _IntentRule(
        id: 'intent_quick_practice',
        title: 'Práctica rápida guiada',
        subtitle: 'Bloque corto con explicación inmediata y KAI',
        icon: LucideIcons.target,
        type: SmartIntentType.launchQuickPractice,
        keywords: [
          'practicar',
          'practica',
          'entrenar',
          'reto',
          'rapido',
          'rapida',
          'preguntas',
          'cuestionario',
          'empezar',
          'hoy',
        ],
      ),
      const _IntentRule(
        id: 'intent_pdf',
        title: 'Repositorio PDF oficial',
        subtitle: '218 páginas disponibles sin internet',
        icon: LucideIcons.fileText,
        type: SmartIntentType.openPdfOfficial,
        keywords: [
          'pdf',
          'documento',
          'repositorio',
          'archivo',
          'paginas',
          'libro',
          'oficial',
        ],
      ),
      const _IntentRule(
        id: 'intent_flashcards',
        title: 'Flashcards de memoria',
        subtitle: 'Repaso ágil por tarjetas',
        icon: LucideIcons.layers,
        type: SmartIntentType.openFlashcards,
        keywords: [
          'flashcard',
          'flashcards',
          'tarjeta',
          'tarjetas',
          'memorizar',
          'memoria',
          'repaso',
        ],
      ),
      const _IntentRule(
        id: 'intent_readings',
        title: 'Lecturas académicas',
        subtitle: 'Artículos completos para comprensión lectora',
        icon: LucideIcons.bookOpenCheck,
        type: SmartIntentType.openReadings,
        keywords: [
          'lectura',
          'lecturas',
          'leer',
          'texto',
          'textos',
          'articulo',
        ],
      ),
      const _IntentRule(
        id: 'intent_study',
        title: 'Centro de estudio',
        subtitle: 'Material explicado, tarjetas y lecturas',
        icon: LucideIcons.bookOpen,
        type: SmartIntentType.openStudyHub,
        keywords: [
          'estudiar',
          'estudio',
          'material',
          'temas',
          'aprender',
          'modulos',
          'banco',
        ],
      ),
      const _IntentRule(
        id: 'intent_mistakes',
        title: 'Repasar mis errores',
        subtitle: 'Refuerza las preguntas que fallaste',
        icon: LucideIcons.rotateCcw,
        type: SmartIntentType.launchMistakesReview,
        keywords: [
          'error',
          'errores',
          'fallos',
          'falladas',
          'equivocaciones',
          'reforzar',
          'corregir',
        ],
      ),
      const _IntentRule(
        id: 'intent_applicants',
        title: 'Gráfica de postulantes por ESFM',
        subtitle: 'Demanda por sede, especialidad y plazas',
        icon: LucideIcons.chartColumn,
        type: SmartIntentType.openApplicantsGraph,
        keywords: [
          'postulante',
          'postulantes',
          'grafica',
          'grafico',
          'esfm',
          'sede',
          'plazas',
          'demanda',
          'competencia',
          'cuantos',
          'estadistica',
        ],
      ),
      const _IntentRule(
        id: 'intent_ranking',
        title: 'Top postulantes',
        subtitle: 'Tabla nacional y tu posición actual',
        icon: LucideIcons.trophy,
        type: SmartIntentType.openRanking,
        keywords: [
          'ranking',
          'top',
          'tabla',
          'lideres',
          'posiciones',
          'puesto',
          'puntaje',
        ],
      ),
      const _IntentRule(
        id: 'intent_kai',
        title: 'Conversar con KAI',
        subtitle: 'Asistente IA y pizarra paso a paso de Kamui',
        icon: LucideIcons.bot,
        type: SmartIntentType.openKaiChat,
        keywords: [
          'kai',
          'ia',
          'tutor',
          'chat',
          'duda',
          'explicar',
          'explicacion',
          'ayuda',
          'lienzo',
          'preguntar',
          'kamui',
        ],
      ),
      const _IntentRule(
        id: 'intent_tips',
        title: 'Consejos del examen real',
        subtitle: 'Guía práctica para el día de la prueba',
        icon: LucideIcons.compass,
        type: SmartIntentType.openExamTips,
        keywords: [
          'consejo',
          'consejos',
          'tips',
          'recomendaciones',
          'dia del examen',
          'reglas',
        ],
      ),
      const _IntentRule(
        id: 'intent_analytics',
        title: 'Mi rendimiento y progreso',
        subtitle: 'Historial de notas y áreas a mejorar',
        icon: LucideIcons.chartPie,
        type: SmartIntentType.openAnalytics,
        keywords: [
          'progreso',
          'rendimiento',
          'diagnostico',
          'historial',
          'notas',
          'avance',
        ],
      ),
      const _IntentRule(
        id: 'intent_plans',
        title: 'Planes y códigos',
        subtitle: 'Ver opciones de acceso o canjear cupón',
        icon: LucideIcons.ticket,
        type: SmartIntentType.openPlans,
        keywords: [
          'plan',
          'planes',
          'codigo',
          'cupon',
          'vip',
          'pago',
          'qr',
        ],
      ),
      const _IntentRule(
        id: 'intent_profile',
        title: 'Mi perfil y sede',
        subtitle: 'Editar tu ESFM, especialidad o modo oscuro',
        icon: LucideIcons.user,
        type: SmartIntentType.openProfile,
        keywords: [
          'perfil',
          'cuenta',
          'ajustes',
          'tema',
          'oscuro',
          'claro',
          'cambiar sede',
          'cambiar esfm',
        ],
      ),
    ];

    for (final rule in intents) {
      int score = 0;
      for (final kw in rule.keywords) {
        if (q == kw) {
          score += 110;
        } else if (q.contains(kw)) {
          score += kw.contains(' ') ? 75 : 50;
        } else if (kw.contains(q) && q.length >= 3) {
          score += 36;
        } else {
          for (final t in tokens) {
            if (kw == t) {
              score += 32;
            } else if (kw.startsWith(t) && t.length >= 3) {
              score += 20;
            }
          }
        }
      }
      if (score > 0) {
        results.add(
          SmartIntentMatch(
            id: rule.id,
            title: rule.title,
            subtitle: rule.subtitle,
            icon: rule.icon,
            type: rule.type,
            score: score,
          ),
        );
      }
    }

    results.sort((a, b) => b.score.compareTo(a.score));
    return results.take(5).toList();
  }
}

class _IntentRule {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final SmartIntentType type;
  final List<String> keywords;

  const _IntentRule({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.type,
    required this.keywords,
  });
}

/// Buscador superior inteligente:
/// El postulante puede buscar un módulo o escribir qué quiere hacer hoy;
/// al enviar o tocar una sugerencia la app lo redirige directamente.
class SmartIntentSearchBar extends StatefulWidget {
  final List<AcademicModule> modules;
  final void Function(SmartIntentMatch match) onSelectMatch;
  final void Function(String freeText)? onAskKaiFallback;

  const SmartIntentSearchBar({
    super.key,
    required this.modules,
    required this.onSelectMatch,
    this.onAskKaiFallback,
  });

  @override
  State<SmartIntentSearchBar> createState() => _SmartIntentSearchBarState();
}

class _SmartIntentSearchBarState extends State<SmartIntentSearchBar> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  List<SmartIntentMatch> _matches = const [];
  bool _showSuggestions = false;

  static const List<(String, String)> _quickPrompts = [
    ('Simulacro real', 'simulacro'),
    ('Estudiar PDF', 'pdf'),
    ('Postulantes ESFM', 'postulantes'),
    ('Preguntar a KAI', 'kai'),
  ];

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (mounted) {
      setState(() {
        _showSuggestions = _focusNode.hasFocus || _controller.text.isNotEmpty;
      });
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    final resolved = SmartIntentResolver.resolve(
      query: value,
      modules: widget.modules,
    );
    setState(() {
      _matches = resolved;
      _showSuggestions = true;
    });
  }

  void _submitCurrent() {
    final q = _controller.text.trim();
    if (q.isEmpty) return;

    final resolved = SmartIntentResolver.resolve(
      query: q,
      modules: widget.modules,
    );

    if (resolved.isNotEmpty) {
      // Si la primera coincidencia es clara, entra directo
      if (resolved.length == 1 ||
          resolved.first.score >= 70 ||
          (resolved.length > 1 &&
              resolved[0].score - resolved[1].score >= 25)) {
        _selectMatch(resolved.first);
        return;
      }
      setState(() {
        _matches = resolved;
        _showSuggestions = true;
      });
      return;
    }

    if (widget.onAskKaiFallback != null) {
      FeedbackService.optionTap();
      final text = q;
      _clearSearch();
      widget.onAskKaiFallback!(text);
    }
  }

  void _selectMatch(SmartIntentMatch match) {
    FeedbackService.optionTap();
    _clearSearch();
    widget.onSelectMatch(match);
  }

  void _clearSearch() {
    _controller.clear();
    _focusNode.unfocus();
    setState(() {
      _matches = const [];
      _showSuggestions = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final query = _controller.text.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface(isDark),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _focusNode.hasFocus
                  ? AppColors.accent(isDark)
                  : AppColors.hairline(isDark),
              width: _focusNode.hasFocus ? 1.3 : 1.0,
            ),
          ),
          child: Row(
            children: [
              const SizedBox(width: 14),
              Icon(
                LucideIcons.search,
                size: 17,
                color: _focusNode.hasFocus
                    ? AppColors.accent(isDark)
                    : AppColors.textMuted(isDark),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  key: const ValueKey('home_intent_search_field'),
                  controller: _controller,
                  focusNode: _focusNode,
                  textInputAction: TextInputAction.search,
                  onChanged: _onQueryChanged,
                  onSubmitted: (_) => _submitCurrent(),
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: AppColors.textPrimary(isDark),
                  ),
                  decoration: InputDecoration(
                    hintText: '¿Qué quieres hacer hoy? Buscar módulo o acción',
                    hintStyle: GoogleFonts.inter(
                      fontSize: 13.5,
                      color: AppColors.textMuted(isDark),
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
              if (query.isNotEmpty) ...[
                IconButton(
                  onPressed: _clearSearch,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    LucideIcons.x,
                    size: 16,
                    color: AppColors.textMuted(isDark),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Material(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      onTap: _submitCurrent,
                      borderRadius: BorderRadius.circular(8),
                      child: const SizedBox(
                        width: 32,
                        height: 32,
                        child: Icon(
                          LucideIcons.arrowRight,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ] else
                const SizedBox(width: 8),
            ],
          ),
        ),
        if (_showSuggestions) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.surface(isDark),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.hairline(isDark)),
            ),
            child: query.isEmpty
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                        child: Text(
                          'Accesos directos',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted(isDark),
                          ),
                        ),
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _quickPrompts.map((item) {
                          return ActionChip(
                            label: Text(
                              item.$1,
                              style: GoogleFonts.inter(
                                fontSize: 12.5,
                                color: AppColors.textPrimary(isDark),
                              ),
                            ),
                            backgroundColor: AppColors.surfaceRaised(isDark),
                            side: BorderSide(color: AppColors.hairline(isDark)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            onPressed: () {
                              _controller.text = item.$2;
                              _onQueryChanged(item.$2);
                              _submitCurrent();
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  )
                : _matches.isEmpty
                    ? ListTile(
                        dense: true,
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 10),
                        leading: Icon(
                          LucideIcons.bot,
                          size: 18,
                          color: AppColors.accent(isDark),
                        ),
                        title: Text(
                          'Consultar a KAI sobre "$query"',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary(isDark),
                          ),
                        ),
                        subtitle: Text(
                          'Abrir asistente IA de Kamui',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppColors.textMuted(isDark),
                          ),
                        ),
                        trailing: Icon(
                          LucideIcons.arrowRight,
                          size: 15,
                          color: AppColors.textMuted(isDark),
                        ),
                        onTap: () {
                          final q = query;
                          _clearSearch();
                          widget.onAskKaiFallback?.call(q);
                        },
                      )
                    : Column(
                        children: _matches.map((m) {
                          return InkWell(
                            onTap: () => _selectMatch(m),
                            borderRadius: BorderRadius.circular(10),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 24,
                                    child: Icon(
                                      m.icon,
                                      size: 16,
                                      color: AppColors.accent(isDark),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          m.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.textPrimary(isDark),
                                          ),
                                        ),
                                        Text(
                                          m.subtitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.inter(
                                            fontSize: 12,
                                            color: AppColors.textMuted(isDark),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    LucideIcons.arrowUpRight,
                                    size: 15,
                                    color: AppColors.textMuted(isDark),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
          ),
        ],
      ],
    );
  }
}
