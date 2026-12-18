import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';
import '../layouts/universal_layout_engine.dart';
import '../services/user_avatar_preference_service.dart';
import '../utils/easy_json_normalizer.dart';
import '../utils/math_text_sanitizer.dart';

/// Metadatos de consumo real de tokens de una respuesta de IA.
class AiTokenUsage {
  final int promptTokens;
  final int outputTokens;
  final int totalTokens;
  final String? model;
  final bool isDemo;

  const AiTokenUsage({
    required this.promptTokens,
    required this.outputTokens,
    required this.totalTokens,
    this.model,
    this.isDemo = false,
  });

  const AiTokenUsage.demo()
      : promptTokens = 0,
        outputTokens = 0,
        totalTokens = 0,
        model = 'Demo',
        isDemo = true;

  Map<String, dynamic> toJson() => {
        'promptTokens': promptTokens,
        'outputTokens': outputTokens,
        'totalTokens': totalTokens,
        if (model != null) 'model': model,
        'isDemo': isDemo,
      };

  factory AiTokenUsage.fromJson(Map<String, dynamic> json) {
    return AiTokenUsage(
      promptTokens: (json['promptTokens'] as num?)?.toInt() ?? 0,
      outputTokens: (json['outputTokens'] as num?)?.toInt() ?? 0,
      totalTokens: (json['totalTokens'] as num?)?.toInt() ?? 0,
      model: json['model']?.toString(),
      isDemo: json['isDemo'] == true,
    );
  }

  AiTokenUsage operator +(AiTokenUsage other) => AiTokenUsage(
        promptTokens: promptTokens + other.promptTokens,
        outputTokens: outputTokens + other.outputTokens,
        totalTokens: totalTokens + other.totalTokens,
        model: other.model ?? model,
        isDemo: isDemo && other.isDemo,
      );

  /// Formatea el consumo de forma legible y compacta para el pie de la tarjeta.
  String formatCompact() {
    if (isDemo) return '0 tokens • Modo Demo';
    final modelSuffix = (model != null && model!.trim().isNotEmpty)
        ? ' • ${model!.trim()}'
        : '';
    return '$totalTokens tokens (In: $promptTokens · Out: $outputTokens)$modelSuffix';
  }
}

/// Botón de acceso directo interactivo que KAI puede adjuntar a una respuesta
/// para redirigir con un clic a simulacros, módulos dinámicos del catálogo o
/// herramientas de estudio (habilitado únicamente para planes de pago).
class ChatActionShortcut {
  final String id;
  final String label;
  final String? subtitle;
  final String iconKey;
  final bool requiresPaidPlan;

  const ChatActionShortcut({
    required this.id,
    required this.label,
    this.subtitle,
    this.iconKey = 'compass',
    this.requiresPaidPlan = true,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        if (subtitle != null && subtitle!.isNotEmpty) 'subtitle': subtitle,
        'iconKey': iconKey,
        'requiresPaidPlan': requiresPaidPlan,
      };

  factory ChatActionShortcut.fromJson(Map<String, dynamic> json) {
    return ChatActionShortcut(
      id: (json['id'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      subtitle: json['subtitle']?.toString(),
      iconKey: (json['iconKey'] ?? 'compass').toString(),
      requiresPaidPlan: json['requiresPaidPlan'] != false,
    );
  }
}

/// Modelo principal que representa una respuesta enriquecida de la IA.
/// Diseñado para ser 100% reutilizable en cualquier chat o panel educativo.
class AiRichMessage {
  final String id;
  final bool isUser;
  final String? plainText;
  final List<RichBlock> blocks;
  final String? rawJson;
  final AiTokenUsage? tokenUsage;
  final String? resolvedSpecialtyLabel;
  final List<ChatActionShortcut> actions;
  final DateTime timestamp;

  const AiRichMessage({
    required this.id,
    required this.isUser,
    this.plainText,
    this.blocks = const [],
    this.rawJson,
    this.tokenUsage,
    this.resolvedSpecialtyLabel,
    this.actions = const [],
    required this.timestamp,
  });

  AiRichMessage copyWith({
    String? id,
    bool? isUser,
    String? plainText,
    List<RichBlock>? blocks,
    String? rawJson,
    AiTokenUsage? tokenUsage,
    String? resolvedSpecialtyLabel,
    List<ChatActionShortcut>? actions,
    DateTime? timestamp,
  }) {
    return AiRichMessage(
      id: id ?? this.id,
      isUser: isUser ?? this.isUser,
      plainText: plainText ?? this.plainText,
      blocks: blocks ?? this.blocks,
      rawJson: rawJson ?? this.rawJson,
      tokenUsage: tokenUsage ?? this.tokenUsage,
      resolvedSpecialtyLabel:
          resolvedSpecialtyLabel ?? this.resolvedSpecialtyLabel,
      actions: actions ?? this.actions,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  factory AiRichMessage.user(String text, {required String id}) {
    return AiRichMessage(
      id: id,
      isUser: true,
      plainText: text,
      timestamp: DateTime.now(),
    );
  }

  /// Crea una respuesta ultraligera en texto plano (modo chat normal sin lienzo).
  factory AiRichMessage.plainAssistant(
    String text, {
    required String id,
    AiTokenUsage? tokenUsage,
    String? resolvedSpecialtyLabel,
    List<ChatActionShortcut> actions = const [],
    DateTime? timestamp,
  }) {
    final cleaned = MathTextSanitizer.sanitize(text.trim());
    return AiRichMessage(
      id: id,
      isUser: false,
      plainText: cleaned,
      blocks: [RichBlock.text(cleaned)],
      tokenUsage: tokenUsage,
      resolvedSpecialtyLabel: resolvedSpecialtyLabel,
      actions: actions,
      timestamp: timestamp ?? DateTime.now(),
    );
  }

  /// Indica si este mensaje contiene al menos un bloque interactivo de lienzo.
  bool get hasCanvas => blocks.any((b) => b.type == 'canvas' && b.scene != null);

  /// Resumen compacto (~240 caracteres máx.) para enviar como memoria de
  /// conversación (últimas 3 respuestas) sin malgastar tokens con JSON crudo.
  String buildMemorySummary({int maxChars = 260}) {
    if (isUser) {
      final raw = (plainText ?? '').trim();
      return raw.length <= maxChars ? raw : '${raw.substring(0, maxChars - 1)}…';
    }

    if (!hasCanvas) {
      final raw = (plainText ??
              blocks
                  .where((b) => b.text != null && b.text!.trim().isNotEmpty)
                  .map((b) => b.text!.trim())
                  .join('\n'))
          .trim();
      return raw.length <= maxChars ? raw : '${raw.substring(0, maxChars - 1)}…';
    }

    final parts = <String>[];
    for (final b in blocks) {
      if (b.type == 'canvas' && b.scene != null) {
        final s = b.scene!;
        parts.add('Lienzo: ${s.title} (${s.frames.length} escenas)');
        final captions = s.frames
            .map((f) => f.caption.trim())
            .where((c) => c.isNotEmpty)
            .take(2)
            .join(' / ');
        if (captions.isNotEmpty) parts.add(captions);
      } else if (b.type == 'formula' && (b.formula ?? '').isNotEmpty) {
        parts.add('Fórmula: ${b.formula}');
      } else if (b.type == 'text' && (b.text ?? '').isNotEmpty) {
        parts.add(b.text!.trim());
      } else if (b.type == 'tip' && (b.text ?? '').isNotEmpty) {
        parts.add('Tip: ${b.text!.trim()}');
      }
    }
    final summary = parts.join(' | ').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (summary.length <= maxChars) return summary;
    return '${summary.substring(0, maxChars - 1)}…';
  }

  /// Serialización compacta para guardar chats en `SharedPreferences`.
  Map<String, dynamic> toStorageJson() => {
        'id': id,
        'isUser': isUser,
        if (plainText != null) 'plainText': plainText,
        if (rawJson != null) 'rawJson': rawJson,
        if (rawJson == null && blocks.isNotEmpty)
          'textBlocks': blocks
              .where((b) => b.type == 'text' && (b.text ?? '').isNotEmpty)
              .map((b) => b.text!)
              .toList(),
        if (tokenUsage != null) 'tokenUsage': tokenUsage!.toJson(),
        if (resolvedSpecialtyLabel != null &&
            resolvedSpecialtyLabel!.isNotEmpty)
          'resolvedSpecialtyLabel': resolvedSpecialtyLabel,
        if (actions.isNotEmpty)
          'actions': actions.map((a) => a.toJson()).toList(),
        'timestamp': timestamp.toIso8601String(),
      };

  /// Restaura un mensaje guardado reconstruyendo el lienzo desde `rawJson`
  /// o los bloques de texto plano con costo mínimo de almacenamiento.
  factory AiRichMessage.fromStorageJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? '').toString();
    final isUser = json['isUser'] == true;
    final ts = DateTime.tryParse((json['timestamp'] ?? '').toString()) ??
        DateTime.now();
    final usage = json['tokenUsage'] is Map<String, dynamic>
        ? AiTokenUsage.fromJson(json['tokenUsage'] as Map<String, dynamic>)
        : null;
    final resolvedSpec = json['resolvedSpecialtyLabel']?.toString();
    final parsedActions = (json['actions'] is List)
        ? (json['actions'] as List)
            .whereType<Map<String, dynamic>>()
            .map(ChatActionShortcut.fromJson)
            .where((a) => a.id.isNotEmpty && a.label.isNotEmpty)
            .toList()
        : const <ChatActionShortcut>[];

    if (isUser) {
      return AiRichMessage(
        id: id,
        isUser: true,
        plainText: (json['plainText'] ?? '').toString(),
        timestamp: ts,
      );
    }

    final rawJson = json['rawJson']?.toString();
    if (rawJson != null && rawJson.trim().isNotEmpty) {
      return AiRichMessage.fromAiJson(
        rawJson,
        id: id,
        tokenUsage: usage,
      ).copyWith(
        timestamp: ts,
        resolvedSpecialtyLabel: resolvedSpec,
        actions: parsedActions,
      );
    }

    final plain = json['plainText']?.toString();
    if (plain != null && plain.isNotEmpty) {
      return AiRichMessage.plainAssistant(
        plain,
        id: id,
        tokenUsage: usage,
        resolvedSpecialtyLabel: resolvedSpec,
        actions: parsedActions,
        timestamp: ts,
      );
    }

    final textBlocks = (json['textBlocks'] is List)
        ? (json['textBlocks'] as List)
            .map((e) => RichBlock.text(e.toString()))
            .toList()
        : const <RichBlock>[];
    return AiRichMessage(
      id: id,
      isUser: false,
      plainText: textBlocks.isNotEmpty ? textBlocks.first.text : '',
      blocks: textBlocks,
      tokenUsage: usage,
      resolvedSpecialtyLabel: resolvedSpec,
      actions: parsedActions,
      timestamp: ts,
    );
  }

  /// Parsea una respuesta JSON generada por la IA en bloques visuales.
  /// Tolerante a errores: limpia markdown, repara estructuras parciales y,
  /// si el texto no es JSON válido, hace fallback seguro a bloque de texto.
  factory AiRichMessage.fromAiJson(
    String rawResponse, {
    required String id,
    AiTokenUsage? tokenUsage,
  }) {
    try {
      final cleaned = EasyJsonNormalizer.cleanJsonText(_extractJsonString(rawResponse));
      final rawDecoded = _tryDecodeOrRepairJson(cleaned);
      final decoded = rawDecoded is Map<String, dynamic>
          ? EasyJsonNormalizer.normalizeRoot(rawDecoded)
          : rawDecoded;
      if (decoded is Map<String, dynamic>) {
        // Caso estándar: { "blocks": [...] }
        if (decoded['blocks'] is List) {
          final parsedBlocks = (decoded['blocks'] as List)
              .whereType<Map<String, dynamic>>()
              .map(RichBlock.fromJson)
              .where((b) => !b.isEmpty)
              .toList();
          if (parsedBlocks.isNotEmpty) {
            return AiRichMessage(
              id: id,
              isUser: false,
              blocks: parsedBlocks,
              rawJson: const JsonEncoder.withIndent('  ').convert(decoded),
              tokenUsage: tokenUsage,
              timestamp: DateTime.now(),
            );
          }
        }
        // Tolerancia extra: si la IA devolvió directamente un objeto de escena/frames
        if (decoded['frames'] is List || decoded['elements'] is List) {
          return AiRichMessage(
            id: id,
            isUser: false,
            blocks: [
              RichBlock(
                type: 'canvas',
                scene: CanvasScene.fromJson(decoded),
              ),
            ],
            rawJson: const JsonEncoder.withIndent('  ').convert(decoded),
            tokenUsage: tokenUsage,
            timestamp: DateTime.now(),
          );
        }
      }
    } catch (_) {
      // Fallback a texto plano si la IA no respetó el JSON
    }

    return AiRichMessage(
      id: id,
      isUser: false,
      blocks: [RichBlock.text(rawResponse)],
      rawJson: rawResponse,
      tokenUsage: tokenUsage,
      timestamp: DateTime.now(),
    );
  }

  /// Intenta decodificar JSON normal; si falla por comillas mal escapadas,
  /// llaves desbalanceadas o truncamiento, aplica sanitización estructural y
  /// reparación progresiva para rescatar las escenas completas en lugar de
  /// mostrar JSON crudo al usuario.
  static dynamic _tryDecodeOrRepairJson(String input) {
    try {
      return jsonDecode(input);
    } catch (_) {
      // Continúa hacia la reparación defensiva
    }

    // 1. Sanitización de errores típicos de modelos ligeros (ej. \"ch\":\"...\",
    //    llave extra antes de una clave hermana dentro de un array, comas colgantes).
    final sanitized = _sanitizeMalformedAiJson(input);
    try {
      return jsonDecode(sanitized);
    } catch (_) {
      // Continúa hacia reparación por truncamiento sobre el texto sanitizado
    }

    final repairedSanitized = _repairTruncatedJson(sanitized);
    if (repairedSanitized != null) {
      return jsonDecode(repairedSanitized);
    }

    final repaired = _repairTruncatedJson(input);
    if (repaired != null) {
      return jsonDecode(repaired);
    }
    throw const FormatException('JSON irreparable');
  }

  /// Repara errores sintácticos frecuentes en salidas JSON de LLMs ligeros:
  /// - Comillas escapadas fuera de strings (ej. `},\"ch\":\"Robo|...\"`)
  /// - Llaves `}` extra que cierran prematuramente un objeto dentro de un array
  ///   antes de claves hermanas como `"ch"` o `"r"`
  /// - Comas colgantes antes de `}` o `]`
  static String _sanitizeMalformedAiJson(String source) {
    // Paso A: Desescapa comillas `\"` usadas como delimitadores JSON por error.
    final unescaped = StringBuffer();
    bool inString = false;
    bool startedFromEscaped = false;
    int i = 0;
    while (i < source.length) {
      final ch = source[i];
      if (!inString) {
        if (ch == '\\' && i + 1 < source.length && source[i + 1] == '"') {
          unescaped.write('"');
          inString = true;
          startedFromEscaped = true;
          i += 2;
          continue;
        }
        if (ch == '"') {
          unescaped.write('"');
          inString = true;
          startedFromEscaped = false;
          i++;
          continue;
        }
        unescaped.write(ch);
        i++;
      } else {
        if (ch == '\\' && i + 1 < source.length) {
          final next = source[i + 1];
          if (next == '"' && startedFromEscaped) {
            // Si la comilla escapada va seguida de un delimitador JSON (:, }, ], ,)
            // es el cierre del string mal escapado.
            int look = i + 2;
            while (look < source.length &&
                (source[look] == ' ' ||
                    source[look] == '\t' ||
                    source[look] == '\r' ||
                    source[look] == '\n')) {
              look++;
            }
            if (look >= source.length ||
                source[look] == ':' ||
                source[look] == ',' ||
                source[look] == '}' ||
                source[look] == ']') {
              unescaped.write('"');
              inString = false;
              startedFromEscaped = false;
              i += 2;
              continue;
            }
          }
          unescaped.write(ch);
          unescaped.write(next);
          i += 2;
          continue;
        }
        if (ch == '"') {
          unescaped.write('"');
          inString = false;
          startedFromEscaped = false;
          i++;
          continue;
        }
        // Limpia saltos de línea literales dentro de strings JSON (inválidos en RFC 8259)
        if (ch == '\n' || ch == '\r') {
          unescaped.write(' ');
          i++;
          continue;
        }
        unescaped.write(ch);
        i++;
      }
    }

    var text = unescaped.toString();

    // Paso B: Si un `}` cierra prematuramente un objeto dentro de un array `[`
    // y justo después viene `,"clave":`, omite ese `}` sobrante para que las
    // claves hermanas (`ch`, `r`, `eq`, etc.) permanezcan dentro del objeto.
    final balanced = StringBuffer();
    final stack = <String>[];
    inString = false;
    bool escaped = false;
    for (int idx = 0; idx < text.length; idx++) {
      final ch = text[idx];
      if (escaped) {
        balanced.write(ch);
        escaped = false;
        continue;
      }
      if (ch == '\\' && inString) {
        balanced.write(ch);
        escaped = true;
        continue;
      }
      if (ch == '"') {
        balanced.write(ch);
        inString = !inString;
        continue;
      }
      if (inString) {
        balanced.write(ch);
        continue;
      }
      if (ch == '{' || ch == '[') {
        stack.add(ch);
        balanced.write(ch);
        continue;
      }
      if (ch == '}') {
        if (stack.length >= 2 &&
            stack.last == '{' &&
            stack[stack.length - 2] == '[') {
          // Mira hacia adelante: si viene `, "clave" :`, este `}` es prematuro
          int look = idx + 1;
          while (look < text.length && _isWs(text[look])) {
            look++;
          }
          if (look < text.length && text[look] == ',') {
            look++;
            while (look < text.length && _isWs(text[look])) {
              look++;
            }
            if (look < text.length && text[look] == '"') {
              // Confirma que a ese string le sigue `:`
              int kEnd = look + 1;
              bool kEsc = false;
              while (kEnd < text.length) {
                final kc = text[kEnd];
                if (kEsc) {
                  kEsc = false;
                } else if (kc == '\\') {
                  kEsc = true;
                } else if (kc == '"') {
                  break;
                }
                kEnd++;
              }
              int afterKey = kEnd + 1;
              while (afterKey < text.length && _isWs(text[afterKey])) {
                afterKey++;
              }
              if (afterKey < text.length && text[afterKey] == ':') {
                // Omite el `}` prematuro para mantener el objeto abierto
                continue;
              }
            }
          }
        }
        if (stack.isNotEmpty && stack.last == '{') {
          stack.removeLast();
        }
        balanced.write(ch);
        continue;
      }
      if (ch == ']') {
        if (stack.isNotEmpty && stack.last == '[') {
          stack.removeLast();
        }
        balanced.write(ch);
        continue;
      }
      balanced.write(ch);
    }

    // Paso C: Elimina comas colgantes antes de `}` o `]`
    return balanced
        .toString()
        .replaceAll(RegExp(r',\s*([}\]])'), r'$1');
  }

  static bool _isWs(String ch) =>
      ch == ' ' || ch == '\t' || ch == '\r' || ch == '\n';

  static String? _repairTruncatedJson(String source) {
    var text = source.trim();
    if (!text.startsWith('{') && !text.startsWith('[')) return null;

    // Intenta recortar progresivamente hasta el último separador limpio si falla
    for (int attempt = 0; attempt < 6; attempt++) {
      final candidate = _closeOpenJsonStructures(text);
      try {
        jsonDecode(candidate);
        return candidate;
      } catch (_) {
        // Recorta la última línea o el último fragmento incompleto tras una coma
        final lastComma = text.lastIndexOf(',');
        final lastBrace = text.lastIndexOf('}');
        final lastBracket = text.lastIndexOf(']');
        final cut = math.max(lastComma, math.max(lastBrace, lastBracket));
        if (cut <= 1 || cut >= text.length - 1) {
          // Si ya estamos en el borde, corta un paso más atrás
          final prevComma = text.lastIndexOf(',', math.max(0, text.length - 2));
          if (prevComma <= 1) return null;
          text = text.substring(0, prevComma);
        } else if (cut == lastComma) {
          text = text.substring(0, lastComma);
        } else {
          text = text.substring(0, cut + 1);
        }
      }
    }
    return null;
  }
  
  static String _closeOpenJsonStructures(String raw) {
    final stack = <String>[];
    bool inString = false;
    bool escaped = false;

    for (int i = 0; i < raw.length; i++) {
      final ch = raw[i];
      if (escaped) {
        escaped = false;
        continue;
      }
      if (ch == '\\' && inString) {
        escaped = true;
        continue;
      }
      if (ch == '"') {
        inString = !inString;
        continue;
      }
      if (inString) continue;
      if (ch == '{') {
        stack.add('}');
      } else if (ch == '[') {
        stack.add(']');
      } else if (ch == '}' || ch == ']') {
        if (stack.isNotEmpty && stack.last == ch) {
          stack.removeLast();
        }
      }
    }

    var fixed = raw.trimRight();
    if (inString) {
      fixed = '$fixed"';
    }
    // Elimina comas o dos puntos colgantes antes de cerrar
    fixed = fixed.replaceAll(RegExp(r'[,:\s]+$'), '');
    final buffer = StringBuffer(fixed);
    for (int i = stack.length - 1; i >= 0; i--) {
      buffer.write(stack[i]);
    }
    return buffer.toString();
  }

  static String _extractJsonString(String input) {
    final trimmed = input.trim();
    if (trimmed.startsWith('```')) {
      final firstNewline = trimmed.indexOf('\n');
      final lastFence = trimmed.lastIndexOf('```');
      if (firstNewline != -1 && lastFence > firstNewline) {
        return trimmed.substring(firstNewline + 1, lastFence).trim();
      }
      if (firstNewline != -1) {
        return trimmed.substring(firstNewline + 1).trim();
      }
    }
    final start = trimmed.indexOf('{');
    if (start != -1) {
      final end = trimmed.lastIndexOf('}');
      if (end > start) {
        return trimmed.substring(start, end + 1);
      }
      // Si el JSON se truncó y no tiene '}' final, devuelve desde '{'
      return trimmed.substring(start);
    }
    return trimmed;
  }
}

/// Bloque individual dentro de una respuesta de la IA:
/// - `text`: párrafo explicativo
/// - `canvas`: reproductor interactivo de escenas animadas (1 o más frames)
/// - `formula`: caja destacada con fórmula matemática/física y resultado
/// - `steps`: lista numerada de pasos
/// - `tip`: nota o consejo motivacional/académico
class RichBlock {
  final String type;
  final String? text;
  final String? title;
  final String? formula;
  final String? subtitle;
  final List<String> items;
  final CanvasScene? scene;

  const RichBlock({
    required this.type,
    this.text,
    this.title,
    this.formula,
    this.subtitle,
    this.items = const [],
    this.scene,
  });

  bool get isEmpty {
    if (type == 'canvas') return scene == null || scene!.frames.isEmpty;
    if (type == 'steps') return items.isEmpty;
    if (type == 'formula') {
      return (formula == null || formula!.trim().isEmpty) &&
          (text == null || text!.trim().isEmpty);
    }
    return text == null || text!.trim().isEmpty;
  }

  factory RichBlock.text(String content) =>
      RichBlock(type: 'text', text: content);

  factory RichBlock.fromJson(Map<String, dynamic> json) {
    final type = (json['type'] ?? 'text').toString().trim().toLowerCase();
    CanvasScene? parsedScene;
    if (type == 'canvas') {
      if (json['scene'] is Map<String, dynamic>) {
        parsedScene = CanvasScene.fromJson(
          json['scene'] as Map<String, dynamic>,
        );
      } else if (json['frames'] is List ||
          json['elements'] is List ||
          json['layout'] != null ||
          json['family'] != null) {
        // Permite { "type": "canvas", "title": "...", "frames": [...] } directo
        parsedScene = CanvasScene.fromJson(json);
      }
    }

    return RichBlock(
      type: type,
      text: MathTextSanitizer.sanitizeNullable(json['text']?.toString()),
      title: MathTextSanitizer.sanitizeNullable(json['title']?.toString()),
      formula: MathTextSanitizer.sanitizeNullable(json['formula']?.toString()),
      subtitle: MathTextSanitizer.sanitizeNullable(json['subtitle']?.toString()),
      items: (json['items'] is List)
          ? (json['items'] as List)
              .map((e) => MathTextSanitizer.sanitize(e.toString()))
              .where((e) => e.isNotEmpty)
              .toList()
          : const [],
      scene: parsedScene,
    );
  }
}

/// Escena / Storyboard interactivo de lienzo (coordenadas base 1:1 -> 400 x 400).
/// Soporta múltiples [frames] secuenciales (modo video interactivo) y también
/// compatibilidad total con un único arreglo `elements`.
class CanvasScene {
  final String title;
  final double width;
  final double height;
  final Color backgroundColor;
  final bool showGrid;
  final bool autoPlay;
  final String theme;
  final String transition;
  final List<CanvasFrame> frames;

  const CanvasScene({
    required this.title,
    this.width = 400,
    this.height = 400,
    this.backgroundColor = const Color(0xFFF8FAFF),
    this.showGrid = true,
    this.autoPlay = true,
    this.theme = 'default',
    this.transition = 'auto',
    this.frames = const [],
  });

  /// Acceso rápido a los elementos del primer frame (compatibilidad).
  List<CanvasElement> get elements =>
      frames.isNotEmpty ? frames.first.elements : const [];

  bool get isMultiFrame => frames.length > 1;

  /// Crea una vista estática de un solo frame para el [CanvasScenePainter].
  CanvasScene forFrame(CanvasFrame frame) => CanvasScene(
        title: title,
        width: width,
        height: height,
        backgroundColor: frame.backgroundColor ?? backgroundColor,
        showGrid: frame.showGrid ?? showGrid,
        autoPlay: autoPlay,
        theme: frame.theme ?? theme,
        transition: frame.transition ?? transition,
        frames: [frame],
      );

  factory CanvasScene.fromJson(Map<String, dynamic> rawJson) {
    final json = EasyJsonNormalizer.normalizeSceneMap(rawJson);
    final width = _toDouble(json['width'], 400).clamp(240.0, 640.0);
    final height = _toDouble(json['height'], 400).clamp(160.0, 640.0);
    final theme = EasyJsonNormalizer.normalizeTheme(json['theme']);
    final transition = EasyJsonNormalizer.normalizeTransition(json['transition']);
    final bg = parseHexColor(json['background'], _defaultBgForTheme(theme));
    final showGrid = json['grid'] is bool
        ? json['grid'] as bool
        : (theme == 'default' || theme == 'blueprint' || theme == 'notebook');

    final List<CanvasFrame> parsedFrames = [];
    if (json['frames'] is List && (json['frames'] as List).isNotEmpty) {
      final rawFrames = (json['frames'] as List).whereType<Map<String, dynamic>>();
      int idx = 0;
      for (final frameMap in rawFrames) {
        parsedFrames.add(
          CanvasFrame.fromJson(
            frameMap,
            index: idx++,
            canvasWidth: width,
            canvasHeight: height,
          ),
        );
      }
    } else if (json['elements'] is List) {
      parsedFrames.add(
        CanvasFrame.fromJson(
          {
            'caption': json['caption'] ?? json['title'] ?? '',
            'elements': json['elements'],
          },
          index: 0,
          canvasWidth: width,
          canvasHeight: height,
        ),
      );
    } else if (UniversalLayoutEngine.isUniversalFamily(
      (json['layout'] ?? json['family'] ?? json['type'] ?? '').toString(),
    )) {
      parsedFrames.add(
        CanvasFrame.fromJson(
          json,
          index: 0,
          canvasWidth: width,
          canvasHeight: height,
        ),
      );
    }

    return CanvasScene(
      title: MathTextSanitizer.sanitize(
        (json['title'] ?? 'Escena Interactiva IA').toString(),
      ),
      width: width,
      height: height,
      backgroundColor: bg,
      showGrid: showGrid,
      autoPlay: json['autoPlay'] != false,
      theme: theme,
      transition: transition,
      frames: parsedFrames,
    );
  }

  static Color _defaultBgForTheme(String theme) {
    switch (theme) {
      case 'notebook':
        return const Color(0xFFFFFDF7);
      case 'chalkboard':
        return const Color(0xFF0F3D2E);
      case 'blueprint':
        return const Color(0xFF0B2545);
      case 'nature':
        return const Color(0xFFE0F2FE);
      case 'space':
        return const Color(0xFF0B1026);
      case 'sunset':
        return const Color(0xFFFFF7ED);
      case 'laboratory':
        return const Color(0xFFF0FDFA);
      case 'minimal':
        return const Color(0xFFFFFFFF);
      case 'comic':
        return const Color(0xFFFEFCE8);
      case 'ocean':
        return const Color(0xFFE0F7FA);
      default:
        return const Color(0xFFF8FAFF);
    }
  }
}

/// Un fotograma/escena individual dentro de la secuencia tipo video.
class CanvasFrame {
  final String id;
  final String caption;
  final String? formula;
  final int durationMs;
  final Color? backgroundColor;
  final bool? showGrid;
  final String? theme;
  final String? transition;
  final String? layoutFamily;
  final List<CanvasElement> elements;

  const CanvasFrame({
    required this.id,
    this.caption = '',
    this.formula,
    this.durationMs = 3400,
    this.backgroundColor,
    this.showGrid,
    this.theme,
    this.transition,
    this.layoutFamily,
    this.elements = const [],
  });

  factory CanvasFrame.fromJson(
    Map<String, dynamic> rawJson, {
    required int index,
    required double canvasWidth,
    required double canvasHeight,
  }) {
    final json = EasyJsonNormalizer.normalizeFrameMap(rawJson);
    final expanded = <CanvasElement>[];
    String? detectedFamily;

    // 1. Soporta declaración directa de Familia Universal en el frame
    final frameLayout = (json['layout'] ?? json['family'])?.toString().trim().toLowerCase();
    if (frameLayout != null && UniversalLayoutEngine.isUniversalFamily(frameLayout)) {
      detectedFamily = frameLayout;
      final payload = json['layoutData'] is Map<String, dynamic>
          ? <String, dynamic>{
              ...(json['layoutData'] as Map<String, dynamic>),
              'type': frameLayout,
            }
          : <String, dynamic>{...json, 'type': frameLayout};
      expanded.addAll(
        UniversalLayoutEngine.expand(
          payload,
          canvasWidth: canvasWidth,
          canvasHeight: canvasHeight,
        ),
      );
    }

    // 2. Soporta `elements` (familias universales, macros clásicos o primitivas)
    final rawElements = (json['elements'] is List)
        ? (json['elements'] as List).whereType<Map<String, dynamic>>().toList()
        : const <Map<String, dynamic>>[];

    // Red de seguridad: si una IA básica omitió x/y en múltiples elementos primitivos,
    // los distribuimos automáticamente para que jamás se apilen en (0, 0).
    final rawPrimitivesWithoutCoords = rawElements.where((raw) {
      final t = EasyJsonNormalizer.normalizeElementType(
        (raw['type'] ?? raw['layout'] ?? '').toString(),
      );
      final isMacro = UniversalLayoutEngine.isUniversalFamily(t) ||
          const {'row_people', 'sequence_row', 'force_diagram', 'story_scene', 'easy_stage'}.contains(t);
      return !isMacro && raw['x'] == null && raw['y'] == null;
    }).toList();

    final autoPositions = rawPrimitivesWithoutCoords.isNotEmpty
        ? EasyJsonNormalizer.computeAutoPositions(
            rawPrimitivesWithoutCoords.length,
            canvasWidth: canvasWidth,
            canvasHeight: canvasHeight,
          )
        : const <Offset>[];
    int autoPosIdx = 0;

    for (final rawItem in rawElements) {
      final raw = EasyJsonNormalizer.normalizeElementMap(rawItem);
      final rawType = (raw['type'] ?? raw['layout'] ?? '').toString().trim().toLowerCase();
      if (detectedFamily == null && UniversalLayoutEngine.isUniversalFamily(rawType)) {
        detectedFamily = rawType;
      }

      Map<String, dynamic> effectiveRaw = raw;
      final isMacro = UniversalLayoutEngine.isUniversalFamily(rawType) ||
          const {'row_people', 'sequence_row', 'force_diagram', 'story_scene', 'easy_stage', 'custom_draw'}.contains(rawType);
      if (!isMacro && raw['x'] == null && raw['y'] == null && autoPosIdx < autoPositions.length) {
        final pos = autoPositions[autoPosIdx++];
        final isCentered = rawType == 'circle' || rawType == 'badge' || rawType == 'text' || rawType == 'regular_polygon';
        final defaultW = rawType == 'character' ? 54.0 : 52.0;
        final defaultH = rawType == 'character' ? 82.0 : 52.0;
        effectiveRaw = {
          ...raw,
          'x': isCentered ? pos.dx : (pos.dx - defaultW / 2).clamp(8.0, canvasWidth - defaultW - 8.0),
          'y': isCentered ? pos.dy : (pos.dy - defaultH / 2).clamp(16.0, canvasHeight - defaultH - 8.0),
        };
      }

      expanded.addAll(
        CanvasMacroExpander.expand(
          effectiveRaw,
          canvasWidth: canvasWidth,
          canvasHeight: canvasHeight,
        ),
      );
    }

    // Deduplicación anti-doble-pill: si un frame generó 2 badges con el mismo texto
    // (ej. `r: "..."` + un badge manual en `elements`), conservamos únicamente
    // la versión prioritaria (con `isResultBadge: true` si existe) para evitar
    // píldoras duplicadas apiladas.
    final cleanedElements = _deduplicateFrameBadges(expanded);

    final duration = _toInt(json['durationMs'], 3400).clamp(1600, 7500);
    final frameTheme = json['theme'] != null
        ? EasyJsonNormalizer.normalizeTheme(json['theme'])
        : null;
    final frameTransition = json['transition'] != null
        ? EasyJsonNormalizer.normalizeTransition(json['transition'])
        : null;

    return CanvasFrame(
      id: (json['id'] ?? 'frame_$index').toString(),
      caption: MathTextSanitizer.sanitize(
        (json['caption'] ?? json['narration'] ?? '').toString(),
      ),
      formula: MathTextSanitizer.sanitizeNullable(json['formula']?.toString()),
      durationMs: duration,
      backgroundColor: json['background'] != null
          ? parseHexColor(json['background'], const Color(0xFFF8FAFF))
          : (frameTheme != null ? CanvasScene._defaultBgForTheme(frameTheme) : null),
      showGrid: json['grid'] is bool ? json['grid'] as bool : null,
      theme: frameTheme,
      transition: frameTransition,
      layoutFamily: detectedFamily,
      elements: cleanedElements,
    );
  }

  static List<CanvasElement> _deduplicateFrameBadges(List<CanvasElement> source) {
    final resultIndicesByText = <String, int>{};
    for (int i = 0; i < source.length; i++) {
      final el = source[i];
      if (el.type != 'badge' || el.label == null) continue;
      final norm = el.label!.trim().toLowerCase();
      if (norm.isEmpty) continue;
      final prevIdx = resultIndicesByText[norm];
      if (prevIdx == null) {
        resultIndicesByText[norm] = i;
      } else if (el.isResultBadge && !source[prevIdx].isResultBadge) {
        resultIndicesByText[norm] = i;
      }
    }

    final keepBadgeIndices = resultIndicesByText.values.toSet();
    final seenBrackets = <String>{};
    final out = <CanvasElement>[];
    for (int i = 0; i < source.length; i++) {
      final el = source[i];
      if (el.type == 'badge' &&
          el.label != null &&
          el.label!.trim().isNotEmpty &&
          !keepBadgeIndices.contains(i)) {
        continue;
      }
      if (el.type == 'bracket' &&
          el.label != null &&
          el.label!.trim().isNotEmpty) {
        final key = '${el.label!.trim().toLowerCase()}|${el.height >= 0 ? 'b' : 't'}';
        if (!seenBrackets.add(key)) {
          continue;
        }
      }
      out.add(el);
    }
    return out;
  }
}

/// Elemento individual dibujable dentro de [CanvasFrame].
/// Incluye `id` opcional para animar movimientos suaves entre escenas
/// (ej: un bloque que se desliza o un personaje que camina).
class CanvasElement {
  final String? id;
  final String type;
  final double x;
  final double y;
  final double width;
  final double height;
  final double x2;
  final double y2;
  final double radius;
  final double rotation;
  final double strokeWidth;
  final Color color;
  final Color? strokeColor;
  final String? label;
  final String? sublabel;
  final String? badge;
  final String? asset;
  final bool highlighted;
  final bool doubleHead;
  final double fontSize;
  final String anim;
  final String? role;
  final String? action;
  final String? gender;
  final String? hairStyle;
  final String? prop;
  final String? state;
  final String? frameStyle;
  final bool flipX;
  final bool animated;
  final double opacity;
  final bool isResultBadge;
  final Map<String, dynamic> meta;

  const CanvasElement({
    this.id,
    required this.type,
    this.x = 0,
    this.y = 0,
    this.width = 40,
    this.height = 40,
    this.x2 = 0,
    this.y2 = 0,
    this.radius = 20,
    this.rotation = 0,
    this.strokeWidth = 2.2,
    this.color = const Color(0xFF4F46E5),
    this.strokeColor,
    this.label,
    this.sublabel,
    this.badge,
    this.asset,
    this.highlighted = false,
    this.doubleHead = false,
    this.fontSize = 13,
    this.anim = 'pop',
    this.role,
    this.action,
    this.gender,
    this.hairStyle,
    this.prop,
    this.state,
    this.frameStyle,
    this.flipX = false,
    this.animated = false,
    this.opacity = 1.0,
    this.isResultBadge = false,
    this.meta = const {},
  });

  factory CanvasElement.fromJson(
    Map<String, dynamic> rawJson, {
    double maxWidth = 400,
    double maxHeight = 400,
  }) {
    final json = EasyJsonNormalizer.normalizeElementMap(rawJson);
    final type = (json['type'] ?? 'rect').toString().trim().toLowerCase();
    final defaultW = type == 'character' ? 54.0 : 44.0;
    final defaultH = type == 'character' ? 82.0 : 44.0;
    final rawW = _toDouble(json['w'] ?? json['width'], defaultW).clamp(8.0, maxWidth);
    final rawH = type == 'bracket'
        ? _toDouble(json['h'] ?? json['height'], -1)
        : _toDouble(json['h'] ?? json['height'], defaultH).clamp(8.0, maxHeight);

    final rawX = _toDouble(json['x'], 0).clamp(0.0, maxWidth);
    final rawY = _toDouble(json['y'], 0).clamp(0.0, maxHeight);
    final rawX2 = _toDouble(json['x2'], rawX).clamp(0.0, maxWidth);
    final rawY2 = _toDouble(json['y2'], rawY).clamp(0.0, maxHeight);

    return CanvasElement(
      id: json['id']?.toString(),
      type: type,
      x: rawX,
      y: rawY,
      width: rawW,
      height: rawH,
      x2: rawX2,
      y2: rawY2,
      radius: _toDouble(json['r'] ?? json['radius'], 20).clamp(4.0, 120.0),
      rotation: _toDouble(json['rotation'], 0),
      strokeWidth: _toDouble(json['strokeWidth'], 2.2).clamp(1.0, 8.0),
      color: parseHexColor(json['color'], const Color(0xFF4F46E5)),
      strokeColor: json['strokeColor'] != null
          ? parseHexColor(json['strokeColor'], const Color(0xFF1E293B))
          : null,
      label: MathTextSanitizer.sanitizeNullable(json['label']?.toString()),
      sublabel: MathTextSanitizer.sanitizeNullable(json['sublabel']?.toString()),
      badge: MathTextSanitizer.sanitizeNullable(json['badge']?.toString()),
      asset: json['asset']?.toString(),
      highlighted: json['highlighted'] == true,
      doubleHead: json['doubleHead'] == true,
      fontSize: _toDouble(json['fontSize'], 13).clamp(8.0, 28.0),
      anim: (json['anim'] ?? 'pop').toString().toLowerCase(),
      role: json['role']?.toString(),
      action: json['action']?.toString(),
      gender: json['gender']?.toString().trim().toLowerCase(),
      hairStyle: json['hairStyle']?.toString().trim().toLowerCase(),
      prop: json['prop']?.toString().trim().toLowerCase(),
      state: json['state']?.toString().trim().toLowerCase(),
      frameStyle: json['frameStyle']?.toString().trim().toLowerCase(),
      flipX: json['flipX'] == true,
      animated: json['animated'] == true,
      opacity: _toDouble(json['opacity'], 1.0).clamp(0.05, 1.0),
      isResultBadge: json['isResultBadge'] == true,
      meta: json['meta'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['meta'] as Map<String, dynamic>)
          : const {},
    );
  }
}

/// Expansor determinístico de **macros de alto nivel anti-errores**.
/// Permite que la IA describa estructuras semánticas (filas de personas,
/// series numéricas, diagramas de fuerzas o historias) sin tener que calcular
/// manualmente 30 coordenadas en píxeles, evitando solapamientos y errores.
class CanvasMacroExpander {
  static List<CanvasElement> expand(
    Map<String, dynamic> raw, {
    required double canvasWidth,
    required double canvasHeight,
  }) {
    final type = (raw['type'] ?? raw['layout'] ?? 'rect').toString().trim().toLowerCase();
    if (UniversalLayoutEngine.isUniversalFamily(type)) {
      return UniversalLayoutEngine.expand(
        raw,
        canvasWidth: canvasWidth,
        canvasHeight: canvasHeight,
      );
    }
    switch (type) {
      case 'row_people':
        return _expandRowPeople(raw, canvasWidth, canvasHeight);
      case 'sequence_row':
        return _expandSequenceRow(raw, canvasWidth, canvasHeight);
      case 'force_diagram':
        return _expandForceDiagram(raw, canvasWidth, canvasHeight);
      case 'story_scene':
        return _expandStoryScene(raw, canvasWidth, canvasHeight);
      case 'easy_stage':
        return _expandEasyStage(raw, canvasWidth, canvasHeight);
      case 'custom_draw':
        return _expandCustomDraw(raw, canvasWidth, canvasHeight);
      case 'tool_companion_strip':
        return _expandToolCompanionStrip(raw, canvasWidth, canvasHeight);
      case 'tool_object_strip':
        return _expandToolObjectStrip(raw, canvasWidth, canvasHeight);
      default:
        return [
          CanvasElement.fromJson(
            raw,
            maxWidth: canvasWidth,
            maxHeight: canvasHeight,
          ),
        ];
    }
  }

  /// Macro ultra-simple `easy_stage`: permite que una IA muy básica solo liste
  /// personajes y objetos (`items`/`show`) sin coordenadas y con diálogos (`say`),
  /// distribuyéndolos limpiamente con globos de diálogo y flechas automáticas.
  static List<CanvasElement> _expandEasyStage(
    Map<String, dynamic> raw,
    double w,
    double h,
  ) {
    final rawItems = (raw['items'] ?? raw['show'] ?? const []) as List;
    final normalized = <Map<String, dynamic>>[];
    for (final item in rawItems) {
      if (item is Map<String, dynamic>) {
        normalized.add(EasyJsonNormalizer.normalizeElementMap(item));
      } else if (item is String && item.trim().isNotEmpty) {
        normalized.add({'type': 'svg', 'asset': item.trim(), 'label': item.trim()});
      }
    }
    if (normalized.isEmpty) return const [];

    final out = <CanvasElement>[];
    final hasTopBadge = raw['topBadge'] != null && raw['topBadge'].toString().trim().isNotEmpty;
    final hasResultBadge = raw['resultBadge'] != null && raw['resultBadge'].toString().trim().isNotEmpty;
    final topY = hasTopBadge ? 44.0 : 28.0;
    final bottomY = hasResultBadge ? h - 38.0 : h - 20.0;
    final count = normalized.length.clamp(1, 8);
    final positions = EasyJsonNormalizer.computeAutoPositions(
      count,
      canvasWidth: w,
      canvasHeight: h,
      topPadding: topY + 14,
      bottomPadding: h - bottomY + 8,
    );

    for (int i = 0; i < count; i++) {
      final item = normalized[i];
      final pos = positions[i];
      final type = (item['type'] ?? 'svg').toString();
      final color = parseHexColor(
        item['color'],
        EasyJsonNormalizer.harmonicPalette[i % EasyJsonNormalizer.harmonicPalette.length],
      );
      final label = item['label']?.toString();
      final say = item['say']?.toString();

      if (type == 'character') {
        final cw = _toDouble(item['w'] ?? item['width'], count <= 3 ? 58.0 : 48.0);
        final ch = _toDouble(item['h'] ?? item['height'], count <= 3 ? 86.0 : 72.0);
        final cx = (pos.dx - cw / 2).clamp(10.0, w - cw - 10.0);
        final cy = (pos.dy - ch / 2 + (say != null ? 14 : 0)).clamp(20.0, bottomY - ch);
        out.add(
          CanvasElement(
            id: (item['id'] ?? 'easy_char_$i').toString(),
            type: 'character',
            x: cx,
            y: cy,
            width: cw,
            height: ch,
            color: color,
            label: EasyJsonNormalizer.normalizeCharacterLabel(label),
            role: item['role']?.toString() ?? 'student',
            action: item['action']?.toString() ?? (say != null ? 'talk' : 'wave'),
            gender: item['gender']?.toString(),
            hairStyle: item['hairStyle']?.toString(),
            prop: item['prop']?.toString(),
            flipX: item['flipX'] == true,
            highlighted: item['highlighted'] == true,
          ),
        );
        if (say != null && say.trim().isNotEmpty) {
          out.add(
            CanvasElement(
              type: 'speech_bubble',
              x: (cx + cw / 2 - 58).clamp(8.0, w - 124.0),
              y: math.max(12.0, cy - 34.0),
              width: 116,
              height: 30,
              color: color,
              label: say.trim(),
              fontSize: 10.0,
            ),
          );
        }
      } else {
        final ow = _toDouble(item['w'] ?? item['width'], count <= 3 ? 62.0 : 50.0);
        final oh = _toDouble(item['h'] ?? item['height'], count <= 3 ? 62.0 : 50.0);
        final ox = (pos.dx - ow / 2).clamp(10.0, w - ow - 10.0);
        final oy = (pos.dy - oh / 2).clamp(20.0, bottomY - oh);
        out.add(
          CanvasElement(
            id: (item['id'] ?? 'easy_obj_$i').toString(),
            type: 'svg',
            asset: (item['asset'] ?? label ?? 'star').toString(),
            x: ox,
            y: oy,
            width: ow,
            height: oh,
            color: color,
            label: label,
            badge: item['badge']?.toString(),
            state: item['state']?.toString(),
            frameStyle: item['frameStyle']?.toString(),
            highlighted: item['highlighted'] == true,
          ),
        );
      }

      // Flecha conectora opcional si se especifica `connect: true` o `arrangement: "flow"`
      if ((raw['arrangement'] == 'flow' || raw['connect'] == true) && i < count - 1) {
        final nextPos = positions[i + 1];
        if ((nextPos.dy - pos.dy).abs() < 25) {
          out.add(
            CanvasElement(
              type: 'arrow',
              x: pos.dx + 32,
              y: pos.dy,
              x2: nextPos.dx - 32,
              y2: nextPos.dy,
              color: const Color(0xFF64748B),
              strokeWidth: 2.2,
              animated: true,
            ),
          );
        }
      }
    }

    if (hasTopBadge) {
      out.add(
        CanvasElement(
          type: 'badge',
          x: w / 2,
          y: 20,
          color: const Color(0xFF4F46E5),
          label: raw['topBadge'].toString(),
        ),
      );
    }
    if (hasResultBadge) {
      out.add(
        CanvasElement(
          type: 'badge',
          x: w / 2,
          y: h - 18,
          color: const Color(0xFF10B981),
          label: raw['resultBadge'].toString(),
          isResultBadge: true,
        ),
      );
    }

    return out;
  }

  /// Franja inferior limpia reservada para personajes (`ch`) + globos de diálogo
  /// que acompañan una tabla o gráfica, evitando por completo cualquier choque
  /// con celdas, ejes o la píldora de resultado final.
  static List<CanvasElement> _expandToolCompanionStrip(
    Map<String, dynamic> raw,
    double w,
    double h,
  ) {
    final charsRaw = raw['characters'] is List
        ? (raw['characters'] as List).whereType<Map<String, dynamic>>().toList()
        : const <Map<String, dynamic>>[];
    if (charsRaw.isEmpty) return const [];

    final hasResult = raw['hasResult'] == true;
    final out = <CanvasElement>[];
    final isTallCanvas = h >= 320;
    final charH = isTallCanvas ? 62.0 : 52.0;
    final charW = isTallCanvas ? 44.0 : 38.0;
    // Deja espacio libre debajo de los pies del personaje para su etiqueta
    // de nombre ("KAI") y para la píldora de resultado final (incluso si
    // ocupa 2 líneas, evitando cualquier solapamiento con el nombre).
    final bottomReserve = hasResult ? 56.0 : 18.0;
    final charY = (h - bottomReserve - charH - 12.0).clamp(16.0, h - charH - 14.0);

    final count = math.min(2, charsRaw.length);
    for (int i = 0; i < count; i++) {
      final c = charsRaw[i];
      final isRight = i == 1 || c['side'] == 'right';
      final charX = isRight ? (w - charW - 18.0) : 18.0;
      final color = parseHexColor(
        c['color'],
        i == 0 ? const Color(0xFF4F46E5) : const Color(0xFF0EA5E9),
      );
      out.add(
        CanvasElement(
          id: (c['id'] ?? 'tool_ch_$i').toString(),
          type: 'character',
          x: charX,
          y: charY,
          width: charW,
          height: charH,
          color: color,
          label: EasyJsonNormalizer.normalizeCharacterLabel(c['label']),
          role: c['role']?.toString() ?? 'student',
          action: c['action']?.toString() ?? 'point',
          gender: c['gender']?.toString(),
          hairStyle: c['hairStyle']?.toString(),
          prop: c['prop']?.toString(),
          flipX: isRight,
          highlighted: c['highlighted'] == true,
        ),
      );

      final say = c['say']?.toString().trim();
      if (say != null && say.isNotEmpty) {
        final bubbleW = count == 1
            ? math.min(w - charW - 52.0, 240.0)
            : math.min((w - charW * 2 - 64.0) / 2, 136.0);
        final bubbleH = isTallCanvas ? 36.0 : 28.0;
        final bubbleX = isRight
            ? (charX - bubbleW - 10.0).clamp(12.0, w - bubbleW - 12.0)
            : (charX + charW + 10.0).clamp(12.0, w - bubbleW - 12.0);
        final bubbleY = (charY + (charH - bubbleH) * 0.35).clamp(12.0, h - bottomReserve - bubbleH - 4.0);
        out.add(
          CanvasElement(
            id: 'tool_ch_say_$i',
            type: 'speech_bubble',
            x: bubbleX,
            y: bubbleY,
            width: bubbleW,
            height: bubbleH,
            color: color,
            label: say,
            fontSize: isTallCanvas ? 10.0 : 9.0,
            meta: {'tailSide': isRight ? 'right' : 'left'},
          ),
        );
      }
    }
    return out;
  }

  /// Iconos/objetos SVG auxiliares colocados limpiamente en la esquina libre
  /// superior o lateral sin tapar gráficas ni badges.
  static List<CanvasElement> _expandToolObjectStrip(
    Map<String, dynamic> raw,
    double w,
    double h,
  ) {
    final objsRaw = raw['objects'] is List
        ? (raw['objects'] as List).whereType<Map<String, dynamic>>().toList()
        : const <Map<String, dynamic>>[];
    if (objsRaw.isEmpty) return const [];

    final hasTop = raw['hasTop'] == true;
    final out = <CanvasElement>[];
    final size = h >= 320 ? 44.0 : 38.0;
    final topY = hasTop ? 40.0 : 16.0;
    for (int i = 0; i < math.min(2, objsRaw.length); i++) {
      final o = objsRaw[i];
      final ox = i == 0 ? (w - size - 14.0) : 14.0;
      out.add(
        CanvasElement(
          id: (o['id'] ?? 'tool_obj_$i').toString(),
          type: 'svg',
          asset: (o['asset'] ?? o['label'] ?? 'star').toString(),
          x: ox,
          y: topY,
          width: size,
          height: size,
          color: parseHexColor(o['color'], const Color(0xFF4F46E5)),
          label: o['label']?.toString(),
          state: o['state']?.toString(),
          frameStyle: o['frameStyle']?.toString(),
        ),
      );
    }
    return out;
  }

  /// Macro `row_people`: Dibuja una fila ordenada de personas SVG con
  /// numeración, destacado opcional y llaves superior/inferior automáticas.
  static List<CanvasElement> _expandRowPeople(
    Map<String, dynamic> raw,
    double w,
    double h,
  ) {
    final count = _toInt(raw['count'], 7).clamp(2, 10);
    final highlightIndex = _toInt(raw['highlightIndex'], -1); // 1-based
    final highlightLabel = raw['highlightLabel']?.toString();
    final frontCount = _toInt(raw['frontCount'], 0).clamp(0, count);
    final backCount = _toInt(raw['backCount'], 0).clamp(0, count);
    final frontLabel = raw['frontLabel']?.toString();
    final backLabel = raw['backLabel']?.toString();
    final showNumbers = raw['showNumbers'] != false;
    final badgeText = raw['topBadge']?.toString();

    final hasChar = raw['hasChar'] == true;
    final marginX = 22.0;
    final usableW = w - marginX * 2;
    final step = usableW / count;
    final personW = math.min(42.0, step * 0.78);
    final personH = personW * 1.55;
    final safeCenterY = hasChar ? (h - 110.0) / 2 : h / 2;
    final personY = (safeCenterY - personH / 2 - 4).clamp(52.0, h - personH - 42.0);

    final out = <CanvasElement>[];

    if (frontCount > 0) {
      final startX = marginX + (step - personW) / 2;
      final endX = marginX + (frontCount - 1) * step + (step + personW) / 2;
      out.add(
        CanvasElement(
          id: 'bracket_front',
          type: 'bracket',
          x: startX,
          x2: endX,
          y: personY - 22,
          height: -1,
          color: const Color(0xFF2563EB),
          label: frontLabel ?? '$frontCount desde el frente',
        ),
      );
    }

    for (int i = 1; i <= count; i++) {
      final isHighlighted = i == highlightIndex;
      final inFront = frontCount > 0 && i <= frontCount;
      final inBack = backCount > 0 && i > (count - backCount);
      final isOverlap = inFront && inBack;

      Color color = const Color(0xFF64748B);
      if (isOverlap || isHighlighted) {
        color = const Color(0xFF2563EB);
      } else if (inFront) {
        color = const Color(0xFF3B82F6);
      } else if (inBack) {
        color = const Color(0xFFD97706);
      }

      final px = marginX + (i - 1) * step + (step - personW) / 2;
      final personLabel = isHighlighted ? (highlightLabel ?? '#$i') : null;
      final inferredGender = isHighlighted
          ? (raw['highlightGender']?.toString() ??
              UserAvatarPreferenceService.inferGenderFromNameOrRole(
                label: personLabel,
              ))
          : (i.isEven ? 'female' : 'male');
      final hairStylesFemale = const ['long', 'ponytail', 'bun'];
      final hairStylesMale = const ['short', 'cap'];
      final chosenHair = inferredGender == 'female'
          ? hairStylesFemale[i % hairStylesFemale.length]
          : hairStylesMale[i % hairStylesMale.length];
      out.add(
        CanvasElement(
          id: 'person_$i',
          type: 'character',
          role: isHighlighted ? 'student' : 'default',
          action: isHighlighted
              ? (badgeText != null && badgeText.isNotEmpty
                  ? 'celebrate'
                  : (isOverlap ? 'idea' : 'wave'))
              : 'idle',
          gender: inferredGender,
          hairStyle: chosenHair,
          x: px,
          y: isHighlighted ? personY - 5 : personY - 2,
          width: personW,
          height: personH,
          color: color,
          label: personLabel,
          badge: showNumbers ? '$i' : null,
          highlighted: isHighlighted || isOverlap,
          anim: isHighlighted ? 'pulse' : 'pop',
        ),
      );
    }

    if (backCount > 0) {
      final firstBackIdx = count - backCount;
      final startX = marginX + firstBackIdx * step + (step - personW) / 2;
      final endX = marginX + (count - 1) * step + (step + personW) / 2;
      out.add(
        CanvasElement(
          id: 'bracket_back',
          type: 'bracket',
          x: startX,
          x2: endX,
          y: personY + personH + 26,
          height: 1,
          color: const Color(0xFFD97706),
          label: backLabel ?? '$backCount desde atrás',
        ),
      );
    }

    if (badgeText != null && badgeText.isNotEmpty) {
      out.add(
        CanvasElement(
          type: 'badge',
          x: w - 68,
          y: 22,
          color: const Color(0xFF10B981),
          label: badgeText,
        ),
      );
    }

    return out;
  }

  /// Macro `custom_draw`: Herramienta de dibujo libre componible y combinable.
  /// Usa coordenadas normalizadas `0..100` (x, y, w, h, r, x2, y2) que se mapean
  /// automáticamente al área segura del lienzo sin tapar badges ni a Robo.
  /// Puede usarse sola (`"tool":"draw"`) o superpuesta sobre cualquier otra
  /// herramienta (`"draw":[...]`).
  static List<CanvasElement> _expandCustomDraw(
    Map<String, dynamic> raw,
    double w,
    double h,
  ) {
    final shapesRaw = raw['shapes'] ?? raw['draw'] ?? raw['figures'] ?? raw['items'];
    final shapes = shapesRaw is List
        ? shapesRaw.whereType<Map<String, dynamic>>().toList()
        : const <Map<String, dynamic>>[];

    final isOverlay = raw['isOverlay'] == true;
    final hasChar = raw['hasChar'] == true;
    final hasTop = raw['hasTop'] == true ||
        (raw['topBadge'] != null && raw['topBadge'].toString().trim().isNotEmpty);
    final hasRes = raw['hasResult'] == true ||
        (raw['resultBadge'] != null && raw['resultBadge'].toString().trim().isNotEmpty);

    const padX = 18.0;
    final topPad = hasTop ? 38.0 : 16.0;
    final charBandH = hasChar ? (h >= 320 ? 88.0 : 60.0) : 0.0;
    final botPad = (hasRes ? 52.0 : 16.0) + charBandH;

    final fullW = math.max(140.0, w - padX * 2);
    final fullH = math.max(110.0, h - topPad - botPad);

    final region = (raw['region'] ?? 'full').toString().trim().toLowerCase();
    double areaX = padX;
    double areaY = topPad;
    double areaW = fullW;
    double areaH = fullH;
    if (region == 'top') {
      areaH = math.max(90.0, fullH * 0.48);
    } else if (region == 'bottom') {
      areaY = topPad + fullH * 0.52;
      areaH = math.max(90.0, fullH * 0.48);
    } else if (region == 'left') {
      areaW = math.max(100.0, fullW * 0.48);
    } else if (region == 'right') {
      areaX = padX + fullW * 0.52;
      areaW = math.max(100.0, fullW * 0.48);
    }

    double mapX(num? v, double fallbackPct) =>
        areaX + (((v ?? fallbackPct).toDouble().clamp(0.0, 100.0)) / 100.0) * areaW;
    double mapY(num? v, double fallbackPct) =>
        areaY + (((v ?? fallbackPct).toDouble().clamp(0.0, 100.0)) / 100.0) * areaH;
    double mapW(num? v, double fallbackPct) =>
        (((v ?? fallbackPct).toDouble().clamp(2.0, 100.0)) / 100.0) * areaW;
    double mapH(num? v, double fallbackPct) =>
        (((v ?? fallbackPct).toDouble().clamp(2.0, 100.0)) / 100.0) * areaH;
    final minDim = math.min(areaW, areaH);

    final out = <CanvasElement>[];
    final palette = EasyJsonNormalizer.harmonicPalette;

    for (int i = 0; i < shapes.length; i++) {
      final s = shapes[i];
      final rawKind = (s['shape'] ?? s['type'] ?? s['primitive'] ?? 'rect')
          .toString()
          .trim()
          .toLowerCase();
      final color = parseHexColor(
        s['color'],
        palette[i % palette.length],
      );
      final strokeColor = s['strokeColor'] != null
          ? parseHexColor(s['strokeColor'], color)
          : null;
      final label = MathTextSanitizer.sanitizeNullable(
        (s['label'] ?? s['text'] ?? s['texto'])?.toString(),
      );
      final sublabel = MathTextSanitizer.sanitizeNullable(
        (s['sublabel'] ?? s['sub'])?.toString(),
      );
      final cx = mapX(s['x'] as num?, 50);
      final cy = mapY(s['y'] as num?, 50);
      final strokeW = _toDouble(s['strokeWidth'], 2.4).clamp(1.0, 6.0);
      final highlighted = s['highlighted'] == true || s['highlight'] == true;
      final id = (s['id'] ?? 'draw_${region}_$i').toString();

      switch (rawKind) {
        case 'square':
        case 'cuadrado':
        case 'rect':
        case 'rectangulo':
        case 'rectángulo':
        case 'box':
          final isSquare = rawKind == 'square' || rawKind == 'cuadrado';
          final sw = isSquare
              ? (((s['w'] ?? s['size'] ?? 46) as num).toDouble().clamp(6.0, 94.0) / 100.0) * minDim
              : mapW(s['w'] as num? ?? s['width'] as num?, 46);
          final sh = isSquare
              ? sw
              : mapH(s['h'] as num? ?? s['height'] as num?, 34);
          final left = (cx - sw / 2).clamp(areaX, areaX + areaW - sw);
          final top = (cy - sh / 2).clamp(areaY, areaY + areaH - sh);
          out.add(
            CanvasElement(
              id: id,
              type: 'rect',
              x: left,
              y: top,
              width: sw,
              height: sh,
              color: color,
              strokeColor: strokeColor,
              strokeWidth: strokeW,
              label: label,
              sublabel: sublabel,
              highlighted: highlighted,
            ),
          );
          _appendSideEdgeLabels(
            out,
            s,
            left: left,
            top: top,
            width: sw,
            height: sh,
            color: color,
            prefixId: id,
          );
          break;

        case 'circle':
        case 'circulo':
        case 'círculo':
        case 'inscribed_circle':
        case 'circulo_inscrito':
          final rPct = ((s['r'] ?? s['radius'] ?? 22) as num).toDouble().clamp(3.0, 48.0);
          final radius = (rPct / 100.0) * minDim;
          out.add(
            CanvasElement(
              id: id,
              type: 'circle',
              x: cx,
              y: cy,
              radius: radius,
              color: color,
              strokeColor: strokeColor,
              strokeWidth: strokeW,
              label: label,
              sublabel: sublabel,
              highlighted: highlighted,
            ),
          );
          break;

        case 'triangle':
        case 'triangulo':
        case 'triángulo':
        case 'right_triangle':
        case 'triangulo_rectangulo':
        case 'triángulo_rectángulo':
          final isRight = rawKind.contains('right') ||
              rawKind.contains('rectang') ||
              s['rightAngle'] == true;
          final tw = mapW(s['w'] as num? ?? s['width'] as num?, 44);
          final th = mapH(s['h'] as num? ?? s['height'] as num?, 38);
          final left = (cx - tw / 2).clamp(areaX, areaX + areaW - tw);
          final top = (cy - th / 2).clamp(areaY, areaY + areaH - th);
          out.add(
            CanvasElement(
              id: id,
              type: isRight ? 'right_triangle' : 'triangle',
              x: left,
              y: top,
              width: tw,
              height: th,
              color: color,
              strokeColor: strokeColor,
              strokeWidth: strokeW,
              label: label,
              sublabel: sublabel,
              highlighted: highlighted,
              meta: {
                if (s['bottomLabel'] != null) 'bottomLabel': s['bottomLabel'].toString(),
                if (s['leftLabel'] != null) 'leftLabel': s['leftLabel'].toString(),
                if (s['hypotenuseLabel'] != null) 'hypotenuseLabel': s['hypotenuseLabel'].toString(),
              },
            ),
          );
          _appendSideEdgeLabels(
            out,
            s,
            left: left,
            top: top,
            width: tw,
            height: th,
            color: color,
            prefixId: id,
          );
          break;

        case 'polygon':
        case 'poligono':
        case 'polígono':
          final rPct = ((s['r'] ?? s['radius'] ?? 22) as num).toDouble().clamp(5.0, 46.0);
          final sides = _toInt(s['sides'] ?? s['lados'], 6).clamp(3, 12);
          out.add(
            CanvasElement(
              id: id,
              type: 'regular_polygon',
              x: cx,
              y: cy,
              radius: (rPct / 100.0) * minDim,
              color: color,
              strokeColor: strokeColor,
              strokeWidth: strokeW,
              label: label,
              highlighted: highlighted,
              meta: {'sides': sides},
            ),
          );
          break;

        case 'line':
        case 'linea':
        case 'línea':
        case 'dashed_line':
        case 'linea_punteada':
        case 'segment':
          final isDashed = rawKind.contains('dashed') ||
              rawKind.contains('punteada') ||
              s['dashed'] == true;
          final x2 = mapX(s['x2'] as num?, 75);
          final y2 = mapY(s['y2'] as num?, 50);
          out.add(
            CanvasElement(
              id: id,
              type: isDashed ? 'dashed_line' : 'line',
              x: cx,
              y: cy,
              x2: x2,
              y2: y2,
              color: color,
              strokeWidth: strokeW,
              label: label,
            ),
          );
          break;

        case 'arrow':
        case 'flecha':
        case 'curved_arrow':
        case 'flecha_curva':
          final isCurved = rawKind.contains('curved') || rawKind.contains('curva');
          final x2 = mapX(s['x2'] as num?, 78);
          final y2 = mapY(s['y2'] as num?, 50);
          out.add(
            CanvasElement(
              id: id,
              type: isCurved ? 'curved_arrow' : 'arrow',
              x: cx,
              y: cy,
              x2: x2,
              y2: y2,
              color: color,
              strokeWidth: strokeW,
              doubleHead: s['doubleHead'] == true,
              label: label,
            ),
          );
          break;

        case 'angle':
        case 'angulo':
        case 'ángulo':
        case 'angle_arc':
          final rPct = ((s['r'] ?? s['radius'] ?? 12) as num).toDouble().clamp(4.0, 30.0);
          out.add(
            CanvasElement(
              id: id,
              type: 'angle_arc',
              x: cx,
              y: cy,
              radius: (rPct / 100.0) * minDim,
              color: color,
              label: label ?? '90°',
              meta: {
                'startDeg': _toDouble(s['start'] ?? s['startDeg'], 0),
                'sweepDeg': _toDouble(s['sweep'] ?? s['sweepDeg'] ?? s['deg'], 90),
              },
            ),
          );
          break;

        case 'dot':
        case 'point':
        case 'punto':
          out.add(
            CanvasElement(
              id: id,
              type: 'circle',
              x: cx,
              y: cy,
              radius: 5.5,
              color: color,
              highlighted: true,
            ),
          );
          if (label != null && label.isNotEmpty) {
            out.add(
              CanvasElement(
                id: '${id}_lbl',
                type: 'text',
                x: cx,
                y: (cy - 15).clamp(areaY + 8, areaY + areaH - 8),
                color: color,
                label: label,
                fontSize: 11.5,
                highlighted: true,
              ),
            );
          }
          break;

        case 'badge':
        case 'pill':
        case 'etiqueta':
          if (label != null && label.isNotEmpty) {
            out.add(
              CanvasElement(
                id: id,
                type: 'badge',
                x: cx,
                y: cy,
                color: color,
                label: label,
                fontSize: _toDouble(s['fontSize'], 11.0),
                highlighted: highlighted,
              ),
            );
          }
          break;

        case 'icon':
        case 'svg':
        case 'objeto':
          final sz = (((s['size'] ?? 16) as num).toDouble().clamp(8.0, 34.0) / 100.0) * minDim;
          out.add(
            CanvasElement(
              id: id,
              type: 'svg',
              asset: (s['asset'] ?? s['icon'] ?? label ?? 'star').toString(),
              x: (cx - sz / 2).clamp(areaX, areaX + areaW - sz),
              y: (cy - sz / 2).clamp(areaY, areaY + areaH - sz),
              width: sz,
              height: sz,
              color: color,
              label: label,
            ),
          );
          break;

        case 'label':
        case 'text':
        case 'texto':
        default:
          if (label != null && label.isNotEmpty) {
            out.add(
              CanvasElement(
                id: id,
                type: 'text',
                x: cx,
                y: cy,
                color: color,
                label: label,
                fontSize: _toDouble(s['fontSize'], 12.5),
                highlighted: highlighted,
              ),
            );
          }
          break;
      }
    }

    if (!isOverlay) {
      final topBadge = raw['topBadge']?.toString().trim();
      if (topBadge != null && topBadge.isNotEmpty) {
        out.add(
          CanvasElement(
            id: 'draw_top_badge',
            type: 'badge',
            x: w / 2,
            y: 16,
            color: const Color(0xFF0F172A),
            label: topBadge,
            fontSize: 10.5,
          ),
        );
      }
      final resultBadge = raw['resultBadge']?.toString().trim();
      if (resultBadge != null && resultBadge.isNotEmpty) {
        out.add(
          CanvasElement(
            id: 'draw_result_badge',
            type: 'badge',
            x: w / 2,
            y: h - 20,
            color: const Color(0xFF10B981),
            label: resultBadge,
            fontSize: 11.5,
            highlighted: true,
            isResultBadge: true,
          ),
        );
      }
    }

    return out;
  }

  static void _appendSideEdgeLabels(
    List<CanvasElement> out,
    Map<String, dynamic> s, {
    required double left,
    required double top,
    required double width,
    required double height,
    required Color color,
    required String prefixId,
  }) {
    void addSide(String key, double x, double y) {
      final txt = MathTextSanitizer.sanitizeNullable(s[key]?.toString());
      if (txt == null || txt.isEmpty) return;
      out.add(
        CanvasElement(
          id: '${prefixId}_$key',
          type: 'text',
          x: x,
          y: y,
          color: color,
          label: txt,
          fontSize: 11.5,
          highlighted: true,
        ),
      );
    }

    addSide('topLabel', left + width / 2, top - 12);
    addSide('bottomLabel', left + width / 2, top + height + 13);
    addSide('leftLabel', left - 14, top + height / 2);
    addSide('rightLabel', left + width + 14, top + height / 2);
  }

  /// Macro `sequence_row`: Dibuja casillas de secuencia lógica con saltos
  /// (flechas superiores) perfectamente alineadas sin solapamiento.
  static List<CanvasElement> _expandSequenceRow(
    Map<String, dynamic> raw,
    double w,
    double h,
  ) {
    final values = (raw['values'] is List)
        ? (raw['values'] as List).map((e) => e.toString()).toList()
        : const <String>['2', '6', '12', '20', '?'];
    final sublabels = (raw['sublabels'] is List)
        ? (raw['sublabels'] as List).map((e) => e.toString()).toList()
        : const <String>[];
    final jumps = (raw['jumps'] is List)
        ? (raw['jumps'] as List).map((e) => e.toString()).toList()
        : const <String>[];
    final highlightIndex = _toInt(raw['highlightIndex'], -1); // 0-based
    final topBadge = raw['topBadge']?.toString();

    final count = values.length.clamp(2, 7);
    final marginX = 18.0;
    final gap = 12.0;
    final slotW = ((w - marginX * 2) - gap * (count - 1)) / count;
    final slotH = math.min(58.0, slotW * 0.96);
    final slotY = h * 0.46;

    final out = <CanvasElement>[];

    if (topBadge != null && topBadge.isNotEmpty) {
      out.add(
        CanvasElement(
          type: 'badge',
          x: w / 2,
          y: 24,
          color: const Color(0xFF4F46E5),
          label: topBadge,
        ),
      );
    }

    for (int i = 0; i < count; i++) {
      final sx = marginX + i * (slotW + gap);
      final isHighlighted = i == highlightIndex;
      out.add(
        CanvasElement(
          id: 'slot_$i',
          type: 'slot',
          x: sx,
          y: slotY,
          width: slotW,
          height: slotH,
          color: isHighlighted
              ? const Color(0xFF10B981)
              : const Color(0xFF4F46E5),
          label: values[i],
          sublabel: i < sublabels.length ? sublabels[i] : null,
          highlighted: isHighlighted,
        ),
      );

      if (i < jumps.length && i < count - 1) {
        final fromX = sx + slotW * 0.55;
        final toX = sx + slotW + gap + slotW * 0.45;
        final isLastHighlight = (i + 1) == highlightIndex;
        out.add(
          CanvasElement(
            type: 'arrow',
            x: fromX,
            y: slotY - 18,
            x2: toX,
            y2: slotY - 18,
            color: isLastHighlight
                ? const Color(0xFF10B981)
                : const Color(0xFF2563EB),
            label: jumps[i],
          ),
        );
      }
    }

    return out;
  }

  /// Macro `force_diagram`: Dibuja un diagrama de cuerpo libre limpio
  /// (superficie, persona, bloque móvil con `shiftX` y vectores de fuerza).
  static List<CanvasElement> _expandForceDiagram(
    Map<String, dynamic> raw,
    double w,
    double h,
  ) {
    final shiftX = _toDouble(raw['shiftX'], 0).clamp(-30.0, 95.0);
    final massLabel = (raw['massLabel'] ?? 'm = 5 kg').toString();
    final pushLabel = raw['pushLabel']?.toString();
    final frictionLabel = raw['frictionLabel']?.toString();
    final accelLabel = raw['accelLabel']?.toString();
    final showNormal = raw['showNormal'] != false;
    final showWeight = raw['showWeight'] != false;
    final showPerson = raw['showPerson'] != false;
    final topBadge = raw['topBadge']?.toString();

    final groundY = h - 52;
    final boxW = 90.0;
    final boxH = 58.0;
    final boxX = (118.0 + shiftX).clamp(40.0, w - boxW - 40.0);
    final boxY = groundY - boxH;
    final centerX = boxX + boxW / 2;

    final out = <CanvasElement>[
      // Superficie horizontal
      CanvasElement(
        type: 'line',
        x: 20,
        y: groundY,
        x2: w - 20,
        y2: groundY,
        color: const Color(0xFF475569),
        strokeWidth: 3,
      ),
    ];

    if (showPerson) {
      out.add(
        CanvasElement(
          id: 'force_person',
          type: 'character',
          role: 'student',
          action: (pushLabel != null && pushLabel.isNotEmpty) ? 'push' : 'think',
          gender: raw['personGender']?.toString(),
          hairStyle: raw['personHairStyle']?.toString(),
          label: raw['personLabel']?.toString(),
          x: math.max(14.0, boxX - 58),
          y: groundY - 76,
          width: 52,
          height: 76,
          color: const Color(0xFF4F46E5),
          anim: 'slide_left',
        ),
      );
    }

    out.add(
      CanvasElement(
        id: 'force_box',
        type: 'rect',
        x: boxX,
        y: boxY,
        width: boxW,
        height: boxH,
        color: const Color(0xFF2563EB),
        strokeColor: const Color(0xFF1E3A8A),
        label: massLabel,
        fontSize: 13.5,
      ),
    );

    if (showNormal) {
      out.add(
        CanvasElement(
          type: 'arrow',
          x: centerX,
          y: boxY,
          x2: centerX,
          y2: math.max(24.0, boxY - 64),
          color: const Color(0xFF10B981),
          strokeWidth: 2.8,
          label: 'N (Normal)',
        ),
      );
    }

    if (showWeight) {
      out.add(
        CanvasElement(
          type: 'arrow',
          x: centerX,
          y: groundY,
          x2: centerX,
          y2: math.min(h - 10, groundY + 42),
          color: const Color(0xFF7C3AED),
          strokeWidth: 2.8,
          label: 'P = m·g',
        ),
      );
    }

    if (pushLabel != null && pushLabel.isNotEmpty) {
      final arrowEnd = math.min(w - 22, boxX + boxW + 106);
      out.add(
        CanvasElement(
          type: 'arrow',
          x: boxX + boxW,
          y: boxY + boxH / 2,
          x2: arrowEnd,
          y2: boxY + boxH / 2,
          color: const Color(0xFFEF4444),
          strokeWidth: 3.2,
          label: pushLabel,
          animated: true,
        ),
      );
    }

    if (frictionLabel != null && frictionLabel.isNotEmpty) {
      final arrowEnd = math.max(24.0, boxX - 72);
      out.add(
        CanvasElement(
          type: 'arrow',
          x: boxX,
          y: groundY - 12,
          x2: arrowEnd,
          y2: groundY - 12,
          color: const Color(0xFFF97316),
          strokeWidth: 2.6,
          label: frictionLabel,
        ),
      );
    }

    if (accelLabel != null && accelLabel.isNotEmpty) {
      final aStart = math.min(w - 110, boxX + boxW + 12);
      final aEnd = math.min(w - 22, aStart + 82);
      out.add(
        CanvasElement(
          type: 'arrow',
          x: aStart,
          y: math.max(54.0, boxY - 22),
          x2: aEnd,
          y2: math.max(54.0, boxY - 22),
          color: const Color(0xFFF59E0B),
          strokeWidth: 2.6,
          label: accelLabel,
        ),
      );
    }

    if (topBadge != null && topBadge.isNotEmpty) {
      out.add(
        CanvasElement(
          type: 'badge',
          x: w - 76,
          y: 22,
          color: const Color(0xFF0F172A),
          label: topBadge,
        ),
      );
    }

    return out;
  }

  /// Macro `story_scene`: Dibuja una escena narrativa SVG con cielo, sol,
  /// nubes, suelo y actores posicionados por porcentaje horizontal (`pos`: 0..1).
  static List<CanvasElement> _expandStoryScene(
    Map<String, dynamic> raw,
    double w,
    double h,
  ) {
    final groundColor = parseHexColor(
      raw['groundColor'],
      const Color(0xFFDCFCE7),
    );
    final groundY = h - 46;
    final out = <CanvasElement>[
      CanvasElement(
        id: 'story_sun',
        type: 'svg',
        asset: 'sun',
        x: w - 66,
        y: 12,
        width: 44,
        height: 44,
        color: const Color(0xFFF59E0B),
        anim: 'fade',
      ),
      CanvasElement(
        id: 'story_cloud_1',
        type: 'svg',
        asset: 'cloud',
        x: 24,
        y: 16,
        width: 64,
        height: 36,
        color: const Color(0xFFFFFFFF),
        anim: 'fade',
      ),
      CanvasElement(
        id: 'story_cloud_2',
        type: 'svg',
        asset: 'cloud',
        x: w * 0.46,
        y: 22,
        width: 56,
        height: 30,
        color: const Color(0xFFFFFFFF),
        anim: 'fade',
      ),
      CanvasElement(
        type: 'rect',
        x: 0,
        y: groundY,
        width: w,
        height: h - groundY,
        color: groundColor,
      ),
    ];

    if (raw['actors'] is List) {
      final actors = (raw['actors'] as List).whereType<Map<String, dynamic>>();
      int idx = 0;
      for (final a in actors) {
        final asset = (a['asset'] ?? 'student').toString();
        final role = a['role']?.toString();
        final action = a['action']?.toString();
        final isChar = role != null ||
            action != null ||
            asset == 'person' ||
            asset == 'student' ||
            asset == 'teacher' ||
            asset == 'scientist';
        final pos = _toDouble(a['pos'], 0.2 + idx * 0.25).clamp(0.06, 0.90);
        final isBuilding = asset == 'school' || asset == 'house';
        final aw = _toDouble(
          a['w'],
          isBuilding ? 108 : (isChar ? 52 : 46),
        ).clamp(24.0, 140.0);
        final ah = _toDouble(
          a['h'],
          isBuilding ? 84 : (isChar ? 76 : 68),
        ).clamp(24.0, 120.0);
        final ax = (w * pos - aw / 2).clamp(8.0, w - aw - 8.0);
        final ay = (groundY - ah + 6).clamp(16.0, h - ah);

        out.add(
          CanvasElement(
            id: (a['id'] ?? 'actor_${asset}_$idx').toString(),
            type: isChar ? 'character' : 'svg',
            asset: isChar ? null : asset,
            role: role ?? (asset == 'person' ? 'default' : asset),
            action: action ?? (a['highlighted'] == true ? 'walk' : 'idle'),
            gender: a['gender']?.toString().trim().toLowerCase(),
            hairStyle: a['hairStyle']?.toString().trim().toLowerCase(),
            x: ax,
            y: ay,
            width: aw,
            height: ah,
            color: parseHexColor(a['color'], const Color(0xFF2563EB)),
            label: a['label']?.toString(),
            badge: a['badge']?.toString(),
            highlighted: a['highlighted'] == true,
            flipX: a['flipX'] == true,
            anim: (a['anim'] ?? 'pop').toString(),
          ),
        );
        idx++;
      }
    }

    final arrowLabel = raw['arrowLabel']?.toString();
    if (arrowLabel != null && arrowLabel.isNotEmpty) {
      out.add(
        CanvasElement(
          type: 'arrow',
          x: w * 0.34,
          y: groundY - 72,
          x2: w * 0.64,
          y2: groundY - 72,
          color: const Color(0xFF2563EB),
          label: arrowLabel,
        ),
      );
    }

    return out;
  }
}

double _toDouble(dynamic value, double fallback) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

int _toInt(dynamic value, int fallback) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

Color parseHexColor(dynamic value, Color fallback) {
  return EasyJsonNormalizer.parseFlexibleColor(value, fallback);
}
