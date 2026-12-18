import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/ai_response_model.dart';
import '../services/canvas_narration_service.dart';
import '../utils/math_text_sanitizer.dart';
import 'ai_canvas_widget.dart';

/// Widget **100% reutilizable** para incrustar dentro de cualquier burbuja
/// de chat de IA (Robo-Bot, apps de simulacros, tutores o futuras apps).
///
/// Recibe un [AiRichMessage] y renderiza sus bloques enriquecidos:
/// - `text`: texto explicativo limpio
/// - `canvas`: ilustración SVG + figuras geométricas + vectores
/// - `formula`: tarjeta matemática/física destacada
/// - `steps`: pasos numerados claros
/// - `tip`: consejo rápido o conclusión
class AiRichMessageView extends StatefulWidget {
  final AiRichMessage message;
  final bool showJsonInspector;
  final String? questionPrompt;
  final VoidCallback? onConvertToCanvas;
  final bool canUseActionShortcuts;
  final void Function(ChatActionShortcut action)? onActionShortcutTap;

  const AiRichMessageView({
    super.key,
    required this.message,
    this.showJsonInspector = false,
    this.questionPrompt,
    this.onConvertToCanvas,
    this.canUseActionShortcuts = false,
    this.onActionShortcutTap,
  });

  @override
  State<AiRichMessageView> createState() => _AiRichMessageViewState();
}

class _AiRichMessageViewState extends State<AiRichMessageView> {
  String get _speakerOwnerId => 'rich_msg_${widget.message.id}';

  String _extractReadableText() {
    final parts = <String>[];
    for (final b in widget.message.blocks) {
      if (b.type == 'canvas') continue;
      if (b.title != null && b.title!.trim().isNotEmpty) {
        parts.add(b.title!.trim());
      }
      if (b.text != null && b.text!.trim().isNotEmpty) {
        parts.add(b.text!.trim());
      }
      if (b.items.isNotEmpty) {
        for (int i = 0; i < b.items.length; i++) {
          parts.add('Paso ${i + 1}: ${b.items[i]}');
        }
      }
    }
    return parts.join('. ');
  }

  @override
  void dispose() {
    if (CanvasNarrationService.instance.activeOwnerId == _speakerOwnerId) {
      CanvasNarrationService.instance.releasePlayback(_speakerOwnerId);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canConvertToCanvas =
        !widget.message.hasCanvas && widget.onConvertToCanvas != null;
    final readableText = _extractReadableText();
    final canReadAloud = readableText.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < widget.message.blocks.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _buildBlock(widget.message.blocks[i]),
        ],
        if (widget.message.actions.isNotEmpty) ...[
          const SizedBox(height: 10),
          _ActionShortcutsList(
            actions: widget.message.actions,
            canUseActionShortcuts: widget.canUseActionShortcuts,
            onActionTap: widget.onActionShortcutTap,
          ),
        ],
        if (canConvertToCanvas || canReadAloud) ...[
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.start,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              if (canReadAloud)
                ValueListenableBuilder<String?>(
                  valueListenable:
                      CanvasNarrationService.instance.activeSpeakerNotifier,
                  builder: (_, activeSpeaker, _) {
                    final isSpeakingThis = activeSpeaker == _speakerOwnerId;
                    final accent = isDark
                        ? const Color(0xFF00D4FF)
                        : const Color(0xFF0077CC);
                    return TextButton.icon(
                      key: ValueKey('listen_msg_${widget.message.id}'),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor:
                            isSpeakingThis ? Colors.white : accent,
                        backgroundColor: isSpeakingThis
                            ? accent
                            : accent.withValues(alpha: isDark ? 0.16 : 0.10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () {
                        CanvasNarrationService.instance.toggleReadMessage(
                          ownerId: _speakerOwnerId,
                          text: readableText,
                        );
                      },
                      icon: Icon(
                        isSpeakingThis
                            ? LucideIcons.square
                            : LucideIcons.volume2,
                        size: 13.5,
                      ),
                      label: Text(
                        isSpeakingThis ? 'Detener' : 'Escuchar',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  },
                ),
              if (canConvertToCanvas)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: isDark
                        ? const Color(0xFF7CE8FF)
                        : const Color(0xFF0077CC),
                    backgroundColor: isDark
                        ? const Color(0xFF00C2FF).withValues(alpha: 0.16)
                        : const Color(0xFFE0F4FF),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: widget.onConvertToCanvas,
                  icon: const Icon(LucideIcons.presentation, size: 13.5),
                  label: const Text(
                    'Ver en pizarra',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  String? _extractQuestionSummary() {
    if (widget.questionPrompt != null &&
        widget.questionPrompt!.trim().isNotEmpty) {
      return widget.questionPrompt!.trim();
    }
    for (final b in widget.message.blocks) {
      if (b.type == 'text' && b.text != null && b.text!.trim().isNotEmpty) {
        return b.text!.trim();
      }
    }
    return null;
  }

  String? _extractExamTip() {
    for (final b in widget.message.blocks) {
      if (b.type == 'tip' && b.text != null && b.text!.trim().isNotEmpty) {
        return b.text!.replaceFirst(
          RegExp(r'^truco de examen\s*[:\-–]\s*', caseSensitive: false),
          '',
        ).trim();
      }
    }
    return null;
  }

  String? _extractKeyFormula() {
    for (final b in widget.message.blocks) {
      if (b.type == 'formula' &&
          b.formula != null &&
          b.formula!.trim().isNotEmpty) {
        return b.formula!.trim();
      }
    }
    return null;
  }

  Widget _buildBlock(RichBlock block) {
    switch (block.type) {
      case 'canvas':
        if (block.scene == null) return const SizedBox.shrink();
        return AiCanvasWidget(
          scene: block.scene!,
          questionSummary: _extractQuestionSummary(),
          examTip: _extractExamTip(),
          keyFormula: _extractKeyFormula(),
        );
      case 'formula':
        return _FormulaCard(block: block);
      case 'steps':
        return _StepsCard(block: block);
      case 'tip':
        return _TipCard(block: block);
      case 'text':
      default:
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Text.rich(
          TextSpan(
            children: parseMarkdownBoldSpans(
              block.text ?? '',
              TextStyle(
                fontSize: 14.5,
                height: 1.5,
                color: isDark
                    ? const Color(0xFFE2E8F0)
                    : const Color(0xFF1E293B),
              ),
            ),
          ),
        );
    }
  }
}

/// Limpia prefijos numéricos redundantes al inicio de un ítem de pasos
/// (ej. `1. `, `2) `, `Paso 1: `, `**Paso 2:** `) para evitar doble numeración
/// cuando la UI ya muestra el círculo azul numerado.
String stripLeadingStepNumber(String raw) {
  var cleaned = raw.trim();
  cleaned = cleaned.replaceFirst(
    RegExp(
      r'^\*\*\s*(?:paso\s*\d+\s*[:.\-–)]?|\d+\s*[.):\-–])\s*\*\*\s*[:.\-–]?\s*',
      caseSensitive: false,
    ),
    '',
  );
  cleaned = cleaned.replaceFirst(
    RegExp(
      r'^(?:paso\s*\d+\s*[:.\-–)]?\s*|\d+\s*[.):\-–]\s+)',
      caseSensitive: false,
    ),
    '',
  );
  return cleaned.trimLeft();
}

/// Limpia LaTeX crudo (`$...$`, `\frac`, `\sqrt`, `^2`, `_n`), encabezados
/// Markdown (`###`), backticks y convierte segmentos `**negrita**` en
/// [TextSpan] reales con `FontWeight` resaltado para un chat 100% limpio.
List<TextSpan> parseMarkdownBoldSpans(String raw, TextStyle baseStyle) {
  if (raw.isEmpty) return [TextSpan(text: '', style: baseStyle)];

  // 1. Limpieza de LaTeX a Unicode matemático legible + limpieza de Markdown crudo
  final cleaned = MathTextSanitizer.sanitize(raw)
      .replaceAll(RegExp(r'^\s{0,3}#{1,6}\s+', multiLine: true), '')
      .replaceAll(RegExp(r'^\s*[-*]\s+', multiLine: true), '• ')
      .replaceAllMapped(RegExp(r'`([^`]+)`'), (m) => m.group(1) ?? '')
      .replaceAll('__', '');

  final boldStyle = baseStyle.copyWith(
    fontWeight: baseStyle.fontWeight == FontWeight.w700
        ? FontWeight.w800
        : FontWeight.w700,
  );
  final spans = <TextSpan>[];
  final regex = RegExp(r'\*\*(.+?)\*\*', dotAll: true);

  int lastEnd = 0;
  for (final match in regex.allMatches(cleaned)) {
    if (match.start > lastEnd) {
      final plain = cleaned.substring(lastEnd, match.start).replaceAll('**', '');
      if (plain.isNotEmpty) {
        spans.add(TextSpan(text: plain, style: baseStyle));
      }
    }
    final boldText = (match.group(1) ?? '').replaceAll('**', '');
    if (boldText.isNotEmpty) {
      spans.add(TextSpan(text: boldText, style: boldStyle));
    }
    lastEnd = match.end;
  }

  if (lastEnd < cleaned.length) {
    final tail = cleaned.substring(lastEnd).replaceAll('**', '');
    if (tail.isNotEmpty) {
      spans.add(TextSpan(text: tail, style: baseStyle));
    }
  }

  if (spans.isEmpty) {
    return [TextSpan(text: cleaned.replaceAll('**', ''), style: baseStyle)];
  }
  return spans;
}

class _FormulaCard extends StatelessWidget {
  final RichBlock block;

  const _FormulaCard({required this.block});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF11141C) : const Color(0xFFF0F9FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark
              ? const Color(0xFF00B4D8).withValues(alpha: 0.35)
              : const Color(0xFFBAE6FD),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (block.title != null && block.title!.isNotEmpty) ...[
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00B4D8)
                        .withValues(alpha: isDark ? 0.18 : 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    LucideIcons.sigma,
                    size: 14,
                    color: isDark
                        ? const Color(0xFF90E0EF)
                        : const Color(0xFF0077B6),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    block.title!,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? const Color(0xFF90E0EF)
                          : const Color(0xFF0077B6),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0B0D14) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark
                    ? const Color(0x24EEF0F5)
                    : const Color(0xFFE0F2FE),
              ),
            ),
            child: SelectableText(
              block.formula ?? block.text ?? '',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: isDark
                    ? const Color(0xFFEEF0F5)
                    : const Color(0xFF0B0D14),
                letterSpacing: 0.3,
              ),
            ),
          ),
          if (block.subtitle != null && block.subtitle!.isNotEmpty) ...[
            const SizedBox(height: 7),
            Text.rich(
              TextSpan(
                children: parseMarkdownBoldSpans(
                  block.subtitle!,
                  TextStyle(
                    fontSize: 12.5,
                    color: isDark
                        ? const Color(0xFFCBD5E1)
                        : const Color(0xFF475569),
                    height: 1.35,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StepsCard extends StatelessWidget {
  final RichBlock block;

  const _StepsCard({required this.block});

  static const List<Color> _stepAccentPalette = [
    Color(0xFF2563EB), // Azul
    Color(0xFF7C3AED), // Violeta
    Color(0xFF10B981), // Esmeralda
    Color(0xFFF59E0B), // Ámbar
    Color(0xFF06B6D4), // Cian
    Color(0xFFF43F5E), // Coral
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (block.title != null && block.title!.isNotEmpty) ...[
            Row(
              children: [
                Icon(
                  LucideIcons.listChecks,
                  size: 15,
                  color: isDark
                      ? const Color(0xFF93C5FD)
                      : const Color(0xFF2563EB),
                ),
                const SizedBox(width: 7),
                Text(
                  block.title!,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          for (int i = 0; i < block.items.length; i++) ...[
            if (i > 0) const SizedBox(height: 9),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _stepAccentPalette[i % _stepAccentPalette.length],
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text.rich(
                      TextSpan(
                        children: parseMarkdownBoldSpans(
                          stripLeadingStepNumber(block.items[i]),
                          TextStyle(
                            fontSize: 13.5,
                            color: isDark
                                ? const Color(0xFFE2E8F0)
                                : const Color(0xFF334155),
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  final RichBlock block;

  const _TipCard({required this.block});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2B2110) : const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF92400E) : const Color(0xFFFDE68A),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B)
                    .withValues(alpha: isDark ? 0.25 : 0.16),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                LucideIcons.lightbulb,
                size: 15,
                color: isDark
                    ? const Color(0xFFFBBF24)
                    : const Color(0xFFD97706),
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: parseMarkdownBoldSpans(
                  block.text ?? '',
                  TextStyle(
                    fontSize: 13,
                    color: isDark
                        ? const Color(0xFFFDE68A)
                        : const Color(0xFF92400E),
                    height: 1.4,
                    fontWeight: FontWeight.w500,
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

class _ActionShortcutsList extends StatelessWidget {
  final List<ChatActionShortcut> actions;
  final bool canUseActionShortcuts;
  final void Function(ChatActionShortcut action)? onActionTap;

  const _ActionShortcutsList({
    required this.actions,
    required this.canUseActionShortcuts,
    this.onActionTap,
  });

  static IconData _resolveIcon(String iconKey) {
    switch (iconKey) {
      case 'timer':
        return LucideIcons.timer;
      case 'target':
        return LucideIcons.target;
      case 'book_open':
        return LucideIcons.bookOpen;
      case 'rotate_ccw':
        return LucideIcons.rotateCcw;
      case 'bar_chart':
        return LucideIcons.trendingUp;
      case 'file_text':
        return LucideIcons.fileText;
      case 'layers':
        return LucideIcons.layers;
      case 'trophy':
        return LucideIcons.trophy;
      case 'lightbulb':
        return LucideIcons.lightbulb;
      case 'compass':
      default:
        return LucideIcons.compass;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? const Color(0xFF00C6FF) : const Color(0xFF007CE6);
    final lockedColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < actions.length; i++) ...[
          if (i > 0) const SizedBox(height: 6),
          Builder(
            builder: (_) {
              final action = actions[i];
              final isLocked = action.requiresPaidPlan && !canUseActionShortcuts;
              final tileAccent = isLocked ? lockedColor : accent;
              final bgColor = isLocked
                  ? (isDark
                      ? const Color(0xFF172033)
                      : const Color(0xFFF4F6FA))
                  : accent.withValues(alpha: isDark ? 0.14 : 0.08);
              final borderColor = isLocked
                  ? (isDark
                      ? const Color(0xFF2B3852)
                      : const Color(0xFFD8E1EC))
                  : accent.withValues(alpha: isDark ? 0.42 : 0.30);

              return Material(
                color: Colors.transparent,
                child: InkWell(
                  key: ValueKey('chat_action_shortcut_${action.id}'),
                  borderRadius: BorderRadius.circular(14),
                  onTap: onActionTap == null ? null : () => onActionTap!(action),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: borderColor),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: tileAccent.withValues(
                              alpha: isDark ? 0.20 : 0.14,
                            ),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Icon(
                            isLocked
                                ? LucideIcons.lock
                                : _resolveIcon(action.iconKey),
                            size: 15,
                            color: tileAccent,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                action.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? const Color(0xFFF2F6FF)
                                      : const Color(0xFF0F172A),
                                ),
                              ),
                              if (isLocked ||
                                  (action.subtitle != null &&
                                      action.subtitle!.trim().isNotEmpty))
                                Padding(
                                  padding: const EdgeInsets.only(top: 1),
                                  child: Text(
                                    isLocked
                                        ? 'Acceso directo disponible en planes de pago'
                                        : action.subtitle!.trim(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: isDark
                                          ? const Color(0xFFA8B9D6)
                                          : const Color(0xFF475569),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          isLocked
                              ? LucideIcons.sparkles
                              : LucideIcons.arrowUpRight,
                          size: 15,
                          color: tileAccent,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}
