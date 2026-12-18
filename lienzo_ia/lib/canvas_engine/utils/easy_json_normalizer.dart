import 'dart:math' as math;
import 'dart:ui';
import '../library/reusable_chart_toolkit.dart';

/// Normalizador y reparador inteligente de JSON para el Lienzo IA.
///
/// Diseñado para que **incluso una IA muy básica o pequeña** pueda generar
/// escenas visuales ricas sin errores:
/// - Limpia comas finales, comentarios, comillas tipográficas y fences markdown.
/// - Acepta nombres de colores en español e inglés (`"rojo"`, `"azul"`, `"gold"`),
///   hex de 3, 6 u 8 dígitos y `rgb(...)`.
/// - Traduce alias en español/inglés para claves (`escenas` -> `frames`,
///   `texto` -> `caption`, `tema`/`estilo` -> `theme`, `transicion` -> `transition`,
///   `mostrar`/`show`/`objetos` -> layout automático sin coordenadas).
/// - Traduce roles, acciones, géneros, peinados y accesorios (props) de personajes.
/// - Si una IA devuelve elementos crudos sin `x`/`y`, los distribuye
///   automáticamente para evitar que se apilen en `(0, 0)`.
class EasyJsonNormalizer {
  EasyJsonNormalizer._();

  static const Map<String, Color> namedColors = {
    // Español
    'azul': Color(0xFF2563EB),
    'celeste': Color(0xFF0EA5E9),
    'cian': Color(0xFF06B6D4),
    'turquesa': Color(0xFF14B8A6),
    'verde': Color(0xFF10B981),
    'esmeralda': Color(0xFF10B981),
    'lima': Color(0xFF84CC16),
    'amarillo': Color(0xFFF59E0B),
    'dorado': Color(0xFFEAB308),
    'oro': Color(0xFFEAB308),
    'naranja': Color(0xFFF97316),
    'rojo': Color(0xFFEF4444),
    'coral': Color(0xFFF43F5E),
    'rosa': Color(0xFFEC4899),
    'rosado': Color(0xFFEC4899),
    'magenta': Color(0xFFD946EF),
    'morado': Color(0xFF7C3AED),
    'violeta': Color(0xFF7C3AED),
    'purpura': Color(0xFF9333EA),
    'púrpura': Color(0xFF9333EA),
    'indigo': Color(0xFF4F46E5),
    'índigo': Color(0xFF4F46E5),
    'marron': Color(0xFF92400E),
    'marrón': Color(0xFF92400E),
    'cafe': Color(0xFF92400E),
    'café': Color(0xFF92400E),
    'gris': Color(0xFF64748B),
    'plata': Color(0xFF94A3B8),
    'plateado': Color(0xFF94A3B8),
    'negro': Color(0xFF0F172A),
    'oscuro': Color(0xFF1E293B),
    'blanco': Color(0xFFFFFFFF),
    'crema': Color(0xFFFFFBEB),
    'beige': Color(0xFFFEF3C7),
    // English
    'blue': Color(0xFF2563EB),
    'sky': Color(0xFF0EA5E9),
    'lightblue': Color(0xFF38BDF8),
    'cyan': Color(0xFF06B6D4),
    'teal': Color(0xFF14B8A6),
    'green': Color(0xFF10B981),
    'emerald': Color(0xFF10B981),
    'lime': Color(0xFF84CC16),
    'yellow': Color(0xFFF59E0B),
    'amber': Color(0xFFF59E0B),
    'gold': Color(0xFFEAB308),
    'orange': Color(0xFFF97316),
    'red': Color(0xFFEF4444),
    'rose': Color(0xFFF43F5E),
    'pink': Color(0xFFEC4899),
    'magenta_en': Color(0xFFD946EF),
    'purple': Color(0xFF7C3AED),
    'violet': Color(0xFF7C3AED),
    'brown': Color(0xFF92400E),
    'gray': Color(0xFF64748B),
    'grey': Color(0xFF64748B),
    'slate': Color(0xFF475569),
    'silver': Color(0xFF94A3B8),
    'black': Color(0xFF0F172A),
    'dark': Color(0xFF1E293B),
    'white': Color(0xFFFFFFFF),
    'cream': Color(0xFFFFFBEB),
  };

  static const List<Color> harmonicPalette = [
    Color(0xFF2563EB), // Azul eléctrico
    Color(0xFF10B981), // Esmeralda
    Color(0xFF7C3AED), // Violeta
    Color(0xFFF59E0B), // Ámbar
    Color(0xFFF43F5E), // Coral / Rosa fuerte
    Color(0xFF06B6D4), // Cian
    Color(0xFF4F46E5), // Índigo
    Color(0xFF0D9488), // Verde azulado (Teal)
    Color(0xFFF97316), // Naranja vibrante
    Color(0xFFEC4899), // Magenta / Rosa
  ];

  /// Limpia errores comunes de JSON generados por IAs básicas antes de `jsonDecode`.
  static String cleanJsonText(String raw) {
    var text = raw.trim();
    // Normaliza comillas tipográficas
    text = text
        .replaceAll('“', '"')
        .replaceAll('”', '"')
        .replaceAll('‘', "'")
        .replaceAll('’', "'");

    // Elimina comentarios de línea // ... fuera de strings (heurística segura)
    text = text.replaceAll(RegExp(r'^\s*//.*$', multiLine: true), '');

    // Elimina comas colgantes antes de } o ]
    text = text.replaceAllMapped(RegExp(r',\s*([}\]])'), (m) => m.group(1)!);

    return text.trim();
  }

  /// Parsea color flexible: nombres en español/inglés, `#RGB`, `#RRGGBB`,
  /// `#AARRGGBB`, `0xFF...` o `rgb(r, g, b)`.
  static Color parseFlexibleColor(dynamic value, Color fallback) {
    if (value == null) return fallback;
    if (value is Color) return value;
    final raw = value.toString().trim().toLowerCase();
    if (raw.isEmpty) return fallback;

    final named = namedColors[raw];
    if (named != null) return named;

    // rgb(r, g, b)
    final rgbMatch = RegExp(r'^rgb\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*\)$')
        .firstMatch(raw);
    if (rgbMatch != null) {
      final r = int.tryParse(rgbMatch.group(1)!)?.clamp(0, 255) ?? 0;
      final g = int.tryParse(rgbMatch.group(2)!)?.clamp(0, 255) ?? 0;
      final b = int.tryParse(rgbMatch.group(3)!)?.clamp(0, 255) ?? 0;
      return Color.fromARGB(255, r, g, b);
    }

    var hex = raw.replaceAll('#', '').replaceAll('0x', '');
    if (hex.length == 3) {
      hex = '${hex[0]}${hex[0]}${hex[1]}${hex[1]}${hex[2]}${hex[2]}';
    }
    if (hex.length == 6) {
      hex = 'ff$hex';
    }
    if (hex.length == 8) {
      final parsed = int.tryParse(hex, radix: 16);
      if (parsed != null) return Color(parsed);
    }

    // Coincidencia parcial por nombre de color (ej. "azul oscuro", "light green")
    for (final entry in namedColors.entries) {
      if (raw.contains(entry.key)) {
        return entry.value;
      }
    }
    return fallback;
  }

  /// Normaliza el JSON raíz completo para aceptar tanto el formato estándar
  /// `{ "blocks": [...] }` como formatos ultracompactos de bajo consumo de tokens
  /// (`t`, `th`, `tr`, `i`, `f`, `c`, `eq`, `r`, `tip`, `s`, `tool`, `edit`, `templates`)
  /// y formatos en español (`scenes`, `escenas`, `slides`, `frames`, `show`).
  static Map<String, dynamic> normalizeRoot(Map<String, dynamic> decoded) {
    // Si ya tiene `blocks`, normaliza cada bloque internamente
    if (decoded['blocks'] is List) {
      final normalizedBlocks = <Map<String, dynamic>>[];
      for (final b in (decoded['blocks'] as List)) {
        if (b is Map<String, dynamic>) {
          normalizedBlocks.add(_normalizeBlock(b));
        } else if (b is String && b.trim().isNotEmpty) {
          normalizedBlocks.add({'type': 'text', 'text': b.trim()});
        }
      }
      return {...decoded, 'blocks': normalizedBlocks};
    }

    // Formato ultra-fácil y ultracompacto (mínimo consumo de tokens):
    // { "t": "...", "th": "notebook", "i": "...", "f": [ {"c":"...", "tool":"cartesian", ...}, {"c":"...", "edit":{...}} ], "eq": "...", "s": [...], "tip": "..." }
    final rawScenes = decoded['f'] ??
        decoded['scenes'] ??
        decoded['escenas'] ??
        decoded['slides'] ??
        decoded['frames'] ??
        decoded['pasos_visuales'];

    if (rawScenes is List && rawScenes.isNotEmpty) {
      final blocks = <Map<String, dynamic>>[];
      final intro = decoded['i'] ??
          decoded['intro'] ??
          decoded['summary'] ??
          decoded['resumen'] ??
          decoded['explanation'] ??
          decoded['explicacion'];
      if (intro != null && intro.toString().trim().isNotEmpty) {
        blocks.add({'type': 'text', 'text': intro.toString().trim()});
      }

      blocks.add({
        'type': 'canvas',
        'scene': normalizeSceneMap({
          ...decoded,
          'frames': rawScenes,
        }),
      });

      final formula = decoded['eq'] ?? decoded['formula'];
      if (formula != null && formula.toString().trim().isNotEmpty) {
        blocks.add({
          'type': 'formula',
          'title': (decoded['formulaTitle'] ?? 'Fórmula clave').toString(),
          'formula': formula.toString(),
        });
      }

      final steps = decoded['s'] ?? decoded['steps'] ?? decoded['pasos'];
      if (steps is List && steps.isNotEmpty) {
        blocks.add({
          'type': 'steps',
          'title': (decoded['stepsTitle'] ?? 'Paso a paso').toString(),
          'items': steps.map((e) => e.toString()).toList(),
        });
      }

      final tip = decoded['tip'] ?? decoded['consejo'] ?? decoded['truco'];
      if (tip != null && tip.toString().trim().isNotEmpty) {
        blocks.add({'type': 'tip', 'text': tip.toString().trim()});
      }

      return {'blocks': blocks};
    }

    // Si devolvió directamente una sola escena con `tool`, `show`, `elements`, `layout` o `objects`
    if (decoded['tool'] != null ||
        decoded['g'] != null ||
        decoded['show'] is List ||
        decoded['elements'] is List ||
        decoded['elementos'] is List ||
        decoded['objects'] is List ||
        decoded['objetos'] is List ||
        decoded['layout'] != null ||
        decoded['family'] != null) {
      return {
        'blocks': [
          {
            'type': 'canvas',
            'scene': normalizeSceneMap(decoded),
          },
        ],
      };
    }

    return decoded;
  }

  static Map<String, dynamic> _normalizeBlock(Map<String, dynamic> block) {
    final type = (block['type'] ?? block['tipo'] ?? 'text')
        .toString()
        .trim()
        .toLowerCase();
    final mappedType = switch (type) {
      'texto' || 'paragraph' || 'intro' => 'text',
      'lienzo' || 'scene' || 'escena' || 'video' || 'animacion' || 'animation' => 'canvas',
      'pasos' || 'list' || 'lista' => 'steps',
      'consejo' || 'truco' || 'note' || 'nota' => 'tip',
      'fórmula' || 'equation' || 'ecuacion' => 'formula',
      _ => type,
    };

    if (mappedType == 'canvas') {
      final sceneRaw = block['scene'] is Map<String, dynamic>
          ? block['scene'] as Map<String, dynamic>
          : block;
      return {
        ...block,
        'type': 'canvas',
        'scene': normalizeSceneMap(sceneRaw),
      };
    }

    return {
      ...block,
      'type': mappedType,
      if (block['text'] == null && block['texto'] != null) 'text': block['texto'],
      if (block['title'] == null && block['titulo'] != null) 'title': block['titulo'],
      if (block['items'] == null && block['pasos'] != null) 'items': block['pasos'],
    };
  }

  /// Normaliza un mapa de escena (acepta claves compactas `t`/`th`/`tr`/`f`,
  /// `templates` reutilizables y `edit`/`e` incremental entre frames).
  static Map<String, dynamic> normalizeSceneMap(Map<String, dynamic> raw) {
    final out = Map<String, dynamic>.from(raw);
    out['title'] ??= raw['t'] ?? raw['titulo'] ?? raw['name'] ?? raw['nombre'] ?? 'Escena Interactiva IA';
    out['theme'] ??= raw['th'] ?? raw['style'] ?? raw['estilo'] ?? raw['tema'];
    out['transition'] ??= raw['tr'] ?? raw['transicion'];
    out['background'] ??= raw['fondo'] ?? raw['bg'];

    final templates = raw['templates'] is Map<String, dynamic>
        ? raw['templates'] as Map<String, dynamic>
        : (raw['tpl'] is Map<String, dynamic> ? raw['tpl'] as Map<String, dynamic> : null);

    final rawFrames = raw['frames'] ?? raw['f'] ?? raw['scenes'] ?? raw['escenas'] ?? raw['slides'];
    if (rawFrames is List) {
      final frameMaps = rawFrames.whereType<Map<String, dynamic>>().toList();
      final withEdits = ReusableChartToolkit.resolveEditableFrames(
        frameMaps,
        namedTemplates: templates,
      );
      out['frames'] = withEdits.map(normalizeFrameMap).toList();
    } else if (raw['tool'] != null ||
        raw['g'] != null ||
        raw['show'] is List ||
        raw['elements'] is List ||
        raw['elementos'] is List ||
        raw['objects'] is List ||
        raw['objetos'] is List) {
      final resolvedSingle = ReusableChartToolkit.resolveEditableFrames(
        [raw],
        namedTemplates: templates,
      );
      out['frames'] = resolvedSingle.map(normalizeFrameMap).toList();
    }

    return out;
  }

  /// Normaliza un frame individual, soportando claves ultracompactas (`c`, `eq`,
  /// `th`, `tr`), el formato `show` y herramientas reutilizables (`tool`).
  static Map<String, dynamic> normalizeFrameMap(Map<String, dynamic> raw) {
    final out = Map<String, dynamic>.from(raw);
    out['caption'] ??= raw['c'] ??
        raw['text'] ??
        raw['texto'] ??
        raw['narration'] ??
        raw['narracion'] ??
        raw['descripcion'] ??
        raw['description'] ??
        '';
    out['formula'] ??= raw['eq'];
    out['theme'] ??= raw['th'] ?? raw['style'] ?? raw['estilo'] ?? raw['tema'];
    out['transition'] ??= raw['tr'] ?? raw['transicion'];
    out['background'] ??= raw['fondo'] ?? raw['bg'];
    out['layout'] ??= raw['family'] ?? raw['familia'] ?? raw['plantilla'];

    final showList = raw['show'] ?? raw['mostrar'] ?? raw['objects'] ?? raw['objetos'];
    final elemList = raw['elements'] ?? raw['elementos'];

    if (showList is List && (elemList == null || (elemList is List && elemList.isEmpty))) {
      out['elements'] = [
        {
          'type': 'easy_stage',
          'items': showList,
          if (raw['topBadge'] != null) 'topBadge': raw['topBadge'],
          if (raw['resultBadge'] != null) 'resultBadge': raw['resultBadge'],
          if (raw['theme'] != null) 'theme': raw['theme'],
          if (raw['style'] != null) 'theme': raw['style'],
          if (raw['arrangement'] != null) 'arrangement': raw['arrangement'],
        },
      ];
    } else if (elemList is List) {
      out['elements'] = elemList.map((item) {
        if (item is Map<String, dynamic>) {
          return normalizeElementMap(item);
        }
        if (item is String && item.trim().isNotEmpty) {
          return <String, dynamic>{
            'type': 'svg',
            'asset': item.trim(),
            'label': item.trim(),
          };
        }
        return item;
      }).toList();
    }

    return out;
  }

  /// Normaliza alias de un elemento individual (español/inglés).
  static Map<String, dynamic> normalizeElementMap(Map<String, dynamic> raw) {
    final out = Map<String, dynamic>.from(raw);

    // Shorthand: { "character": "Ana", "action": "saltar", "say": "¡Hola!" }
    if (out['type'] == null) {
      if (out['character'] != null || out['personaje'] != null) {
        out['type'] = 'character';
        out['label'] ??= (out['character'] ?? out['personaje']).toString();
      } else if (out['object'] != null || out['objeto'] != null || out['icon'] != null || out['icono'] != null || out['asset'] != null) {
        out['type'] = 'svg';
        out['asset'] ??= (out['object'] ?? out['objeto'] ?? out['icon'] ?? out['icono']).toString();
      } else if (out['bubble'] != null || out['globo'] != null || out['say'] != null || out['dice'] != null) {
        out['type'] = 'speech_bubble';
        out['label'] ??= (out['bubble'] ?? out['globo'] ?? out['say'] ?? out['dice']).toString();
      } else if (out['layout'] != null) {
        out['type'] = out['layout'];
      }
    }

    if (out['type'] != null) {
      out['type'] = normalizeElementType(out['type'].toString());
    }

    out['label'] ??= raw['etiqueta'] ?? raw['texto'] ?? raw['nombre'] ?? raw['name'] ?? raw['title'];
    out['sublabel'] ??= raw['subtitulo'] ?? raw['subtitle'];
    out['role'] = normalizeRole(raw['role'] ?? raw['rol']);
    out['action'] = normalizeAction(raw['action'] ?? raw['accion'] ?? raw['acción'] ?? raw['pose']);
    out['gender'] = normalizeGender(raw['gender'] ?? raw['genero'] ?? raw['género']);
    out['hairStyle'] = normalizeHairStyle(raw['hairStyle'] ?? raw['hair'] ?? raw['cabello'] ?? raw['peinado']);
    out['prop'] = normalizeProp(raw['prop'] ?? raw['item'] ?? raw['holding'] ?? raw['sostiene'] ?? raw['accesorio']);
    out['say'] ??= raw['dice'] ?? raw['habla'] ?? raw['speech'] ?? raw['dialogue'];
    out['anim'] ??= raw['animation'] ?? raw['animacion'] ?? raw['animación'];

    if (out['type'] == 'character') {
      out['label'] = normalizeCharacterLabel(out['label']);
    } else if (out['label'] is String) {
      out['label'] = normalizeTutorBrandText(out['label'] as String);
    }
    if (out['say'] is String) {
      out['say'] = normalizeTutorBrandText(out['say'] as String);
    }

    return out;
  }

  static final RegExp _legacyRoboCharacterRegex = RegExp(
    r'^(?:robo[\s\-_]?bot|robo[\s\-_]?nova|robo|robobot|robot)$',
    caseSensitive: false,
  );

  static final RegExp _legacyRoboBrandRegex = RegExp(
    r'\b(?:robo[\s\-_]?bot|robo[\s\-_]?nova|robobot)\b',
    caseSensitive: false,
  );

  /// Normaliza cualquier nombre legado del tutor (`Robo`, `Robo-Bot`, etc.) a `KAI`.
  static String? normalizeCharacterLabel(dynamic raw) {
    if (raw == null) return null;
    final clean = raw.toString().trim();
    if (clean.isEmpty) return null;
    if (_legacyRoboCharacterRegex.hasMatch(clean)) {
      return 'KAI';
    }
    return normalizeTutorBrandText(clean);
  }

  /// Reemplaza menciones legadas a `Robo-Bot` / `RoboBot` dentro de textos o globos por `KAI`.
  static String normalizeTutorBrandText(String raw) {
    if (raw.isEmpty) return raw;
    return raw.replaceAll(_legacyRoboBrandRegex, 'KAI');
  }

  /// Elimina referencias a letras de incisos (`Opción A`, `(B)`, `A) ...`,
  /// `Respuesta correcta: A (48)`, `Inciso D`, `⇒ B`) para que las explicaciones
  /// y tarjetas muestren únicamente el resultado real y nunca letras de incisos.
  static String stripHardcodedOptionLetters(
    String raw, {
    String? verifiedResultText,
  }) {
    if (raw.trim().isEmpty) return raw;
    var text = normalizeTutorBrandText(raw);

    // 0. Shorthand de personaje: "Robo|tutor|m|..." -> "KAI|tutor|m|..."
    if (text.contains('|')) {
      final parts = text.split('|');
      if (parts.length >= 2 && _legacyRoboCharacterRegex.hasMatch(parts[0].trim())) {
        parts[0] = 'KAI';
        // Sanitizar solo el diálogo final si existe (índice 5)
        if (parts.length > 5 && parts[5].trim().isNotEmpty) {
          parts[5] = stripHardcodedOptionLetters(
            parts[5],
            verifiedResultText: verifiedResultText,
          );
        }
        return parts.join('|');
      }
    }

    final resultFallback =
        (verifiedResultText != null && verifiedResultText.trim().isNotEmpty)
            ? 'Resultado: ${verifiedResultText.trim()}'
            : 'Resultado verificado';

    // 1. "Respuesta correcta: A (48)" o "Opción correcta: Opción B (12 m/s)" -> "Resultado: 48"
    text = text.replaceAllMapped(
      RegExp(
        r'\b(?:la\s+)?(?:respuesta|opci[oó]n|alternativa|clave)\s+correcta\s*[:\-]?\s*(?:es\s*(?:la\s*)?)?(?:(?:opci[oó]n|inciso|alternativa|literal)\s+)?[A-E]\s*\(([^)]+)\)',
        caseSensitive: false,
      ),
      (m) => 'Resultado: ${m.group(1)!.trim()}',
    );

    // 2. "Respuesta correcta: Opción B" / "La respuesta correcta es B" -> resultFallback
    text = text.replaceAll(
      RegExp(
        r'\b(?:la\s+)?(?:respuesta|opci[oó]n|alternativa|clave)\s+correcta\s*[:\-]?\s*(?:es\s*(?:la\s*)?)?(?:(?:opci[oó]n|inciso|alternativa|literal)\s+)?[A-E]\b(?:\s*[.)])?',
        caseSensitive: false,
      ),
      resultFallback,
    );

    // 3. "¡Opción B confirmada!" -> "¡Resultado confirmado!"
    text = text.replaceAll(
      RegExp(
        r'¡\s*(?:la\s+)?(?:opci[oó]n|inciso|alternativa|literal)\s+[A-E]\s+confirmad[ao]\s*!',
        caseSensitive: false,
      ),
      '¡Resultado confirmado!',
    );

    // 4. Prefijo de inciso al inicio de línea/título: "A) 10% igual" -> "10% igual"
    text = text.replaceAll(
      RegExp(r'^\s*[A-E]\)\s+'),
      '',
    );

    // 5. Flecha final hacia letra aislada: "20% > 15% ⇒ B" -> "20% > 15%"
    text = text.replaceAll(
      RegExp(r'\s*(?:⇒|→|->)\s*[A-E]\s*$'),
      '',
    );

    // 6. "Opción A", "Inciso B", "Alternativa C", "Literal D"
    text = text.replaceAll(
      RegExp(
        r'(?:[·•\-—–|,:]\s*)?\b(?:la\s+)?(?:opci[oó]n|inciso|alternativa|literal)\s+[A-E]\b(?:\s*[:\-])?',
        caseSensitive: false,
      ),
      '',
    );

    // 7. Sufijo parentetizado "(A)".."(E)" precedido por espacio (preserva "P(A)", "f(x)")
    text = text.replaceAll(
      RegExp(r'\s+\([A-E]\)(?=$|[\s.,;:!?])'),
      '',
    );

    // 8. Limpieza de espacios y puntuación sobrante
    text = text
        .replaceAll(RegExp(r'¡\s+'), '¡')
        .replaceAll(RegExp(r'¿\s+'), '¿')
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .replaceAllMapped(RegExp(r'\s+([.,;:!?])'), (m) => m.group(1)!)
        .replaceAll(RegExp(r'^[·•\-—–|,:]+\s*'), '')
        .replaceAll(RegExp(r'\s*[·•\-—–|,]+$'), '')
        .trim();

    if (text.isEmpty) {
      return (verifiedResultText != null && verifiedResultText.trim().isNotEmpty)
          ? verifiedResultText.trim()
          : 'Resultado verificado';
    }
    return text;
  }

  static String normalizeElementType(String raw) {
    final t = raw.trim().toLowerCase();
    switch (t) {
      case 'personaje':
      case 'persona':
      case 'actor':
      case 'avatar':
        return 'character';
      case 'objeto':
      case 'icono':
      case 'ícono':
      case 'icon':
      case 'object':
      case 'item':
      case 'imagen':
      case 'ilustracion':
        return 'svg';
      case 'globo':
      case 'dialogo':
      case 'diálogo':
      case 'bubble':
        return 'speech_bubble';
      case 'pensamiento':
      case 'nube_pensamiento':
        return 'thought_bubble';
      case 'circulo':
      case 'círculo':
        return 'circle';
      case 'rectangulo':
      case 'rectángulo':
      case 'cuadro':
      case 'caja':
        return 'rect';
      case 'triangulo':
      case 'triángulo':
        return 'triangle';
      case 'flecha':
        return 'arrow';
      case 'flecha_curva':
        return 'curved_arrow';
      case 'linea':
      case 'línea':
        return 'line';
      case 'texto':
        return 'text';
      case 'tarjeta':
        return 'card';
      case 'etiqueta':
      case 'insignia':
        return 'badge';
      case 'escena_facil':
      case 'escena_simple':
      case 'simple_scene':
      case 'stage':
      case 'story_stage':
        return 'easy_stage';
      case 'mapa_mental':
      case 'mindmap':
      case 'radial':
        return 'radial_mindmap';
      case 'ciclo':
      case 'cycle':
      case 'diagrama_ciclo':
        return 'cycle_diagram';
      case 'piramide':
      case 'pirámide':
      case 'pyramid':
      case 'funnel':
        return 'funnel_pyramid';
      default:
        return t;
    }
  }

  static String? normalizeRole(dynamic raw) {
    if (raw == null) return null;
    final r = raw.toString().trim().toLowerCase();
    if (r.isEmpty) return null;
    const map = {
      'estudiante': 'student',
      'alumno': 'student',
      'alumna': 'student',
      'postulante': 'student',
      'profesor': 'teacher',
      'profesora': 'teacher',
      'maestro': 'teacher',
      'maestra': 'teacher',
      'docente': 'teacher',
      'cientifico': 'scientist',
      'científico': 'scientist',
      'cientifica': 'scientist',
      'científica': 'scientist',
      'quimico': 'scientist',
      'graduado': 'graduate',
      'egresado': 'graduate',
      'lider': 'leader',
      'líder': 'leader',
      'libertador': 'leader',
      'bolivar': 'leader',
      'medico': 'doctor',
      'médico': 'doctor',
      'doctora': 'doctor',
      'enfermera': 'nurse',
      'enfermero': 'nurse',
      'astronauta': 'astronaut',
      'rey': 'king',
      'reina': 'king',
      'constructor': 'builder',
      'ingeniero': 'engineer',
      'ingeniera': 'engineer',
      'musico': 'musician',
      'músico': 'musician',
      'heroe': 'hero',
      'héroe': 'hero',
      'superheroe': 'hero',
      'cocinero': 'chef',
      'cocinera': 'chef',
      'artista': 'artist',
      'pintor': 'artist',
      'pintora': 'artist',
      'locutor': 'speaker',
      'presentador': 'speaker',
      'explorador': 'explorer',
      'exploradora': 'explorer',
      'granjero': 'farmer',
      'agricultor': 'farmer',
      'bombero': 'firefighter',
      'policia': 'police',
      'policía': 'police',
      'piloto': 'pilot',
      'atleta': 'athlete',
      'deportista': 'athlete',
      'detective': 'detective',
      'investigador': 'detective',
      'mago': 'wizard',
      'maga': 'wizard',
      'hechicero': 'wizard',
      'pirata': 'pirate',
      'caballero': 'knight',
      'guerrero': 'knight',
      'gamer': 'gamer',
      'programador': 'gamer',
    };
    return map[r] ?? r;
  }

  static String? normalizeAction(dynamic raw) {
    if (raw == null) return null;
    final a = raw.toString().trim().toLowerCase();
    if (a.isEmpty) return null;
    const map = {
      'quieto': 'idle',
      'esperar': 'idle',
      'caminar': 'walk',
      'camina': 'walk',
      'correr': 'run',
      'corre': 'run',
      'hablar': 'talk',
      'habla': 'talk',
      'explicar': 'explain',
      'explica': 'explain',
      'saludar': 'wave',
      'saluda': 'wave',
      'pensar': 'think',
      'piensa': 'think',
      'duda': 'think',
      'eureka': 'idea',
      'celebrar': 'celebrate',
      'festejar': 'celebrate',
      'feliz': 'celebrate',
      'ganar': 'celebrate',
      'empujar': 'push',
      'empuja': 'push',
      'leer': 'read',
      'lee': 'read',
      'estudiar': 'read',
      'escribir': 'write',
      'escribe': 'write',
      'apuntar': 'point',
      'señalar': 'point',
      'senalar': 'point',
      'saludo_militar': 'salute',
      'volar': 'fly',
      'vuela': 'fly',
      'triste': 'sad',
      'llorar': 'sad',
      // Nuevas acciones
      'saltar': 'jump',
      'salta': 'jump',
      'brincar': 'jump',
      'bailar': 'dance',
      'baila': 'dance',
      'sentado': 'sit',
      'sentarse': 'sit',
      'dormir': 'sleep',
      'duerme': 'sleep',
      'comer': 'eat',
      'come': 'eat',
      'beber': 'drink',
      'tomar': 'drink',
      'cocinar': 'cook',
      'cocina': 'cook',
      'pintar': 'paint',
      'pinta': 'paint',
      'dibujar': 'paint',
      'tocar': 'play_music',
      'musica': 'play_music',
      'guitarra': 'play_music',
      'ejercicio': 'exercise',
      'entrenar': 'exercise',
      'nadar': 'swim',
      'nada': 'swim',
      'escalar': 'climb',
      'trepar': 'climb',
      'medir': 'measure',
      'inspeccionar': 'measure',
      'observar': 'measure',
      'experimentar': 'experiment',
      'experimento': 'experiment',
      'mezclar': 'experiment',
      'sorpresa': 'surprised',
      'sorprendido': 'surprised',
      'asombrado': 'surprised',
      'reir': 'laugh',
      'reír': 'laugh',
      'risa': 'laugh',
      'enojado': 'angry',
      'molesto': 'angry',
      'furioso': 'angry',
      'amor': 'love',
      'enamorado': 'love',
      'presentar': 'present',
      'exponer': 'present',
      'cargar': 'carry',
      'llevar': 'carry',
      'patear': 'kick',
      'futbol': 'kick',
      'aplaudir': 'clap',
      'aplaude': 'clap',
      'pulgar': 'thumbs_up',
      'bien': 'thumbs_up',
      'dudar': 'shrug',
      'no_se': 'shrug',
      'pizarra': 'draw_board',
      'mirar_arriba': 'look_up',
      'animar': 'cheer',
    };
    return map[a] ?? a;
  }

  static String? normalizeGender(dynamic raw) {
    if (raw == null) return null;
    final g = raw.toString().trim().toLowerCase();
    if (g.isEmpty) return null;
    const map = {
      'f': 'female',
      'mujer': 'female',
      'femenino': 'female',
      'chica': 'female',
      'niña': 'female',
      'nina': 'female',
      'girl': 'female',
      'woman': 'female',
      'm': 'male',
      'hombre': 'male',
      'masculino': 'male',
      'chico': 'male',
      'niño': 'male',
      'nino': 'male',
      'boy': 'male',
      'man': 'male',
      'neutro': 'neutral',
      'bot': 'robot',
      'ia': 'robot',
    };
    return map[g] ?? g;
  }

  static String? normalizeHairStyle(dynamic raw) {
    if (raw == null) return null;
    final h = raw.toString().trim().toLowerCase();
    if (h.isEmpty) return null;
    const map = {
      'largo': 'long',
      'coleta': 'ponytail',
      'cola': 'ponytail',
      'moño': 'bun',
      'mono': 'bun',
      'corto': 'short',
      'gorra': 'cap',
      'rizado': 'curly',
      'rulos': 'curly',
      'trenzas': 'braids',
      'cresta': 'mohawk',
      'calvo': 'bald',
      'melena': 'bob',
    };
    return map[h] ?? h;
  }

  static String? normalizeProp(dynamic raw) {
    if (raw == null) return null;
    final p = raw.toString().trim().toLowerCase();
    if (p.isEmpty) return null;
    const map = {
      'libro': 'book',
      'matraz': 'flask',
      'pocion': 'flask',
      'guitarra': 'guitar',
      'espada': 'sword',
      'escudo': 'shield',
      'microfono': 'microphone',
      'micrófono': 'microphone',
      'tablet': 'tablet',
      'celular': 'phone',
      'telefono': 'phone',
      'cafe': 'coffee',
      'café': 'coffee',
      'taza': 'coffee',
      'manzana': 'apple',
      'bandera': 'flag',
      'linterna': 'lantern',
      'lupa': 'magnifier',
      'pelota': 'ball',
      'balon': 'ball',
      'lapiz': 'pencil',
      'lápiz': 'pencil',
      'trofeo': 'trophy',
      'paraguas': 'umbrella',
      'flor': 'flower',
      'camara': 'camera',
      'cámara': 'camera',
      'llave': 'wrench',
      'varita': 'wand',
      'pincel': 'brush',
      'sarten': 'pan',
      'pesa': 'dumbbell',
      'caja': 'box',
      'regla': 'ruler',
    };
    return map[p] ?? p;
  }

  /// Normaliza el nombre de transición entre escenas.
  static String normalizeTransition(dynamic raw) {
    if (raw == null) return 'auto';
    final t = raw.toString().trim().toLowerCase();
    const map = {
      'desvanecer': 'fade',
      'fundido': 'fade',
      'deslizar': 'slide',
      'izquierda': 'slide',
      'subir': 'slide_up',
      'arriba': 'slide_up',
      'acercar': 'zoom',
      'escala': 'zoom',
      'cortina': 'curtain',
      'barrido': 'wipe',
      'girar': 'flip',
      'voltear': 'flip',
      'rebote': 'bounce',
      'ninguna': 'none',
    };
    return map[t] ?? t;
  }

  /// Normaliza el tema visual de la escena.
  static String normalizeTheme(dynamic raw) {
    if (raw == null) return 'default';
    final t = raw.toString().trim().toLowerCase();
    const map = {
      'cuaderno': 'notebook',
      'papel': 'notebook',
      'pizarra': 'chalkboard',
      'pizarron': 'chalkboard',
      'plano': 'blueprint',
      'tecnico': 'blueprint',
      'naturaleza': 'nature',
      'campo': 'nature',
      'parque': 'nature',
      'bosque': 'nature',
      'espacio': 'space',
      'cosmos': 'space',
      'galaxia': 'space',
      'noche': 'space',
      'atardecer': 'sunset',
      'calido': 'sunset',
      'laboratorio': 'laboratory',
      'ciencia': 'laboratory',
      'limpio': 'minimal',
      'minimalista': 'minimal',
      'comic': 'comic',
      'cómic': 'comic',
      'oceano': 'ocean',
      'océano': 'ocean',
      'mar': 'ocean',
      'agua': 'ocean',
    };
    return map[t] ?? t;
  }

  /// Verifica si una lista de elementos crudos tiene coordenadas faltantes
  /// (ej. una IA básica olvidó poner `x` e `y`) y devuelve posiciones limpias.
  static List<Offset> computeAutoPositions(
    int count, {
    required double canvasWidth,
    required double canvasHeight,
    double topPadding = 34,
    double bottomPadding = 32,
  }) {
    if (count <= 0) return const [];
    final usableW = canvasWidth - 36;
    final usableH = math.max(80.0, canvasHeight - topPadding - bottomPadding);
    final cols = count <= 3 ? count : (count <= 6 ? 3 : 4);
    final rows = (count / cols).ceil();
    final cellW = usableW / cols;
    final cellH = usableH / rows;

    final positions = <Offset>[];
    for (int i = 0; i < count; i++) {
      final row = i ~/ cols;
      final col = i % cols;
      final itemsInRow = row == rows - 1 ? count - row * cols : cols;
      final rowOffset = (cols - itemsInRow) * cellW * 0.5;
      positions.add(
        Offset(
          18 + rowOffset + col * cellW + cellW * 0.5,
          topPadding + row * cellH + cellH * 0.5,
        ),
      );
    }
    return positions;
  }
}
