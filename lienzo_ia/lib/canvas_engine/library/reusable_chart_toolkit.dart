import 'dart:math' as math;
import 'dart:ui';
import '../models/ai_response_model.dart';
import '../painters/extended_vector_tool_painter.dart';
import '../painters/stem_tool_painter.dart';
import '../utils/easy_json_normalizer.dart';
import 'vector_tool_catalog.dart';

/// Biblioteca reutilizable y editable de **48 herramientas gráficas y STEM de alto nivel**
/// diseñadas para que **cualquier IA (incluso los modelos más básicos de Gemini)**
/// arme gráficas, diagramas científicos y escenas 1:1 consumiendo **60-75% menos tokens**.
///
/// Características clave:
/// 1. **Invocación en 1 línea**: `{"tool":"cartesian","fn":"x^2-4","points":[[-2,0],[2,0]]}`
/// 2. **Reutilización y edición incremental entre escenas (`edit` / `e` / `reuse`)**:
///    - El frame 1 define la gráfica base una sola vez.
///    - Los frames 2, 3, 4 solo envían `"edit": {...}` con lo que cambia
///      (ej. resaltar un punto, agregar una curva, mover una flecha o mostrar el resultado),
///      ahorrando cientos de tokens por respuesta y evitando errores de repetición.
/// 3. **Atajos compactos** para personajes (`ch: "Ana|teacher|f|explain|book|¡Mira!"`),
///    objetos (`obj: "rocket|gold|flying|Cohete"`) y diccionarios de datos (`data: {"A":30,"B":50}`),
///    ubicados en franjas limpias sin solapar nunca tablas ni gráficas.
class ReusableChartToolkit {
  ReusableChartToolkit._();

  static const Set<String> supportedTools = {
    // Gráficas estadísticas y matemáticas base
    'cartesian',
    'cartesian_plot',
    'function',
    'funcion',
    'line_chart',
    'line',
    'lineas',
    'bar_chart',
    'bars',
    'barras',
    'pie_chart',
    'pie',
    'pastel',
    'donut',
    'donut_chart',
    'dona',
    'number_line',
    'recta',
    'radar',
    'radar_chart',
    'scatter',
    'scatter_plot',
    'dispersion',
    'gauge',
    'meter',
    'velocimetro',
    'progress',
    'progress_bars',
    'ranking',
    'progreso',
    // Diagramas universales
    'venn',
    'timeline',
    'linea_tiempo',
    'mindmap',
    'mapa_mental',
    'cycle',
    'ciclo',
    'pyramid',
    'piramide',
    'funnel',
    'embudo',
    'flow',
    'compare',
    'comparar',
    'balance',
    'balanza',
    'fraction',
    'fraccion',
    'table',
    'tabla',
    'geometry',
    'geometria',
    'stage',
    'escena',
    'physics',
    'fisica',
    'row_people',
    'fila_personas',
    'lineup',
    'sequence_row',
    'secuencia',
    // Dibujo libre componible y combinable con cualquier herramienta
    'draw',
    'sketch',
    'dibujar',
    'dibujo',
    'shapes',
    'custom_draw',
    // 25 nuevas herramientas vectoriales STEM, lógica y ciencias
    'matrix',
    'matriz',
    'matrix_math',
    'equation_steps',
    'steps_math',
    'pasos',
    'despeje',
    'unit_circle',
    'trig',
    'trigonometria',
    'box_plot',
    'caja',
    'boxplot',
    'histogram',
    'histograma',
    'probability_tree',
    'tree',
    'arbol',
    'fraction_bars',
    'fraction_ops',
    'fracciones',
    'abacus',
    'abaco',
    'place_value',
    'clock',
    'reloj',
    'clock_angle',
    'free_body',
    'fbd',
    'dcl',
    'fuerzas',
    'circuit',
    'circuito',
    'circuit_diagram',
    'wave',
    'onda',
    'wave_plot',
    'optics',
    'lens',
    'lente',
    'optica',
    'optics_lens',
    'projectile',
    'proyectil',
    'parabola_motion',
    'projectile_motion',
    'energy_bars',
    'energy',
    'energia',
    'atom',
    'atomo',
    'bohr',
    'bohr_atom',
    'molecule',
    'molecula',
    'lewis',
    'molecule_view',
    'ph_scale',
    'ph',
    'beaker',
    'lab_beaker',
    'vaso',
    'dilucion',
    'dilution',
    'punnett',
    'punnett_square',
    'genetica',
    'cell',
    'celula',
    'cell_diagram',
    'flowchart',
    'flujograma',
    'flowchart_diagram',
    'swot',
    'foda',
    'swot_matrix',
    'memory',
    'memoria',
    'array',
    'memory_array',
    'aspa',
    'aspa_table',
    'edades',
  };

  static const Map<String, String> _stemToolKindMap = {
    'matrix': 'matrix_math',
    'matriz': 'matrix_math',
    'matrix_math': 'matrix_math',
    'equation_steps': 'equation_steps',
    'steps_math': 'equation_steps',
    'pasos': 'equation_steps',
    'despeje': 'equation_steps',
    'unit_circle': 'unit_circle',
    'trig': 'unit_circle',
    'trigonometria': 'unit_circle',
    'box_plot': 'box_plot',
    'caja': 'box_plot',
    'boxplot': 'box_plot',
    'histogram': 'histogram',
    'histograma': 'histogram',
    'probability_tree': 'probability_tree',
    'tree': 'probability_tree',
    'arbol': 'probability_tree',
    'fraction_bars': 'fraction_bars',
    'fraction_ops': 'fraction_bars',
    'fracciones': 'fraction_bars',
    'abacus': 'abacus',
    'abaco': 'abacus',
    'place_value': 'abacus',
    'clock': 'clock_angle',
    'reloj': 'clock_angle',
    'clock_angle': 'clock_angle',
    'free_body': 'free_body',
    'fbd': 'free_body',
    'dcl': 'free_body',
    'fuerzas': 'free_body',
    'circuit': 'circuit_diagram',
    'circuito': 'circuit_diagram',
    'circuit_diagram': 'circuit_diagram',
    'wave': 'wave_plot',
    'onda': 'wave_plot',
    'wave_plot': 'wave_plot',
    'optics': 'optics_lens',
    'lens': 'optics_lens',
    'lente': 'optics_lens',
    'optica': 'optics_lens',
    'optics_lens': 'optics_lens',
    'projectile': 'projectile_motion',
    'proyectil': 'projectile_motion',
    'parabola_motion': 'projectile_motion',
    'projectile_motion': 'projectile_motion',
    'energy_bars': 'energy_bars',
    'energy': 'energy_bars',
    'energia': 'energy_bars',
    'atom': 'bohr_atom',
    'atomo': 'bohr_atom',
    'bohr': 'bohr_atom',
    'bohr_atom': 'bohr_atom',
    'molecule': 'molecule_view',
    'molecula': 'molecule_view',
    'lewis': 'molecule_view',
    'molecule_view': 'molecule_view',
    'ph_scale': 'ph_scale',
    'ph': 'ph_scale',
    'beaker': 'lab_beaker',
    'lab_beaker': 'lab_beaker',
    'vaso': 'lab_beaker',
    'dilucion': 'lab_beaker',
    'dilution': 'lab_beaker',
    'punnett': 'punnett_square',
    'punnett_square': 'punnett_square',
    'genetica': 'punnett_square',
    'cell': 'cell_diagram',
    'celula': 'cell_diagram',
    'cell_diagram': 'cell_diagram',
    'flowchart': 'flowchart_diagram',
    'flujograma': 'flowchart_diagram',
    'flowchart_diagram': 'flowchart_diagram',
    'swot': 'swot_matrix',
    'foda': 'swot_matrix',
    'swot_matrix': 'swot_matrix',
    'memory': 'memory_array',
    'memoria': 'memory_array',
    'array': 'memory_array',
    'memory_array': 'memory_array',
    'aspa': 'aspa_table',
    'aspa_table': 'aspa_table',
    'edades': 'aspa_table',
  };

  static bool isTool(String? name) {
    if (name == null) return false;
    final clean = name.trim().toLowerCase();
    return supportedTools.contains(clean) || VectorToolCatalog.contains(clean);
  }

  /// Cantidad total de herramientas vectoriales registradas (base + catálogo extendido).
  static int get totalAvailableTools =>
      supportedTools.length + VectorToolCatalog.count;

  /// Resuelve una secuencia completa de frames aplicando reutilización y
  /// parches incrementales (`edit` / `e` / `reuse`) sobre plantillas previas.
  static List<Map<String, dynamic>> resolveEditableFrames(
    List<Map<String, dynamic>> rawFrames, {
    Map<String, dynamic>? namedTemplates,
  }) {
    final resolved = <Map<String, dynamic>>[];
    final historyById = <String, Map<String, dynamic>>{};
    Map<String, dynamic>? prevToolSpec;

    for (int i = 0; i < rawFrames.length; i++) {
      final raw = Map<String, dynamic>.from(rawFrames[i]);
      final frameId = (raw['id'] ?? 'f${i + 1}').toString();

      final explicitToolRaw = (raw['tool'] ?? raw['g'] ?? raw['graph'] ?? raw['chart'])
          ?.toString()
          .trim()
          .toLowerCase();
      final explicitTool = (explicitToolRaw != null && explicitToolRaw.isNotEmpty)
          ? _resolveOrInferToolName(explicitToolRaw, raw)
          : null;
      final reuseId = (raw['reuse'] ?? raw['base'] ?? raw['template'])?.toString().trim();
      final editRaw = raw['edit'] ?? raw['e'] ?? raw['patch'];
      final editMap = editRaw is Map<String, dynamic>
          ? Map<String, dynamic>.from(editRaw)
          : null;
      final hasExistingElems =
          (raw['elements'] is List && (raw['elements'] as List).isNotEmpty) ||
          (raw['show'] is List && (raw['show'] as List).isNotEmpty);

      Map<String, dynamic>? activeToolSpec;

      if (explicitTool != null && isTool(explicitTool)) {
        // Frame define una herramienta nueva (o basada en un template)
        final baseTemplate = (reuseId != null && namedTemplates?[reuseId] is Map<String, dynamic>)
            ? _deepCopyMap(namedTemplates![reuseId] as Map<String, dynamic>)
            : <String, dynamic>{};
        activeToolSpec = _deepMerge(baseTemplate, _extractToolPayload(raw, explicitTool));
      } else if (reuseId != null && (historyById.containsKey(reuseId) || namedTemplates?.containsKey(reuseId) == true)) {
        final base = historyById[reuseId] ?? (namedTemplates![reuseId] as Map<String, dynamic>);
        activeToolSpec = _deepCopyMap(base);
        if (editMap != null) {
          activeToolSpec = _deepMerge(activeToolSpec, editMap);
        }
        // Permite también overrides directos al nivel del frame (ej. r, ch, fn, points)
        activeToolSpec = _mergeDirectOverrides(activeToolSpec, raw);
      } else if (editMap != null && prevToolSpec != null) {
        // Edición directa sobre la gráfica del frame anterior (ahorro masivo de tokens!)
        activeToolSpec = _deepMerge(_deepCopyMap(prevToolSpec), editMap);
        activeToolSpec = _mergeDirectOverrides(activeToolSpec, raw);
      } else if ((raw['same'] == true || raw['inherit'] == true) && prevToolSpec != null) {
        activeToolSpec = _mergeDirectOverrides(_deepCopyMap(prevToolSpec), raw);
      } else if (!hasExistingElems && (raw['draw'] is List || raw['shapes'] is List)) {
        // Dibujo libre directo sin necesidad de escribir "tool":"draw"
        activeToolSpec = _extractToolPayload(raw, 'draw');
      } else if (!hasExistingElems && prevToolSpec != null && _hasDirectDataOverride(raw)) {
        // Si la IA omitió "edit" pero envió nuevos datos (events, data, cards, etc.),
        // hereda el tool anterior con esos datos para no dejar escenas en blanco.
        activeToolSpec = _mergeDirectOverrides(_deepCopyMap(prevToolSpec), raw);
      } else if (!hasExistingElems) {
        // Red de seguridad anti-escena-en-blanco: nunca renderizar solo fondo + Robo.
        final captionText = (raw['caption'] ?? raw['c'] ?? raw['text'] ?? '').toString().trim();
        final eqText = (raw['formula'] ?? raw['eq'] ?? '').toString().trim();
        if (captionText.isNotEmpty || eqText.isNotEmpty) {
          activeToolSpec = {
            'tool': 'grammar_cards',
            'cards': [
              {
                'title': eqText.isNotEmpty ? eqText : 'Punto clave',
                'body': captionText.isNotEmpty ? captionText : eqText,
              },
            ],
            if (raw['ch'] != null) 'ch': raw['ch'],
            if (raw['r'] != null) 'r': raw['r'],
            if (raw['result'] != null) 'result': raw['result'],
            if (raw['resultBadge'] != null) 'resultBadge': raw['resultBadge'],
            if (raw['top'] != null) 'top': raw['top'],
            if (raw['topBadge'] != null) 'topBadge': raw['topBadge'],
          };
        }
      }

      if (activeToolSpec != null) {
        prevToolSpec = _deepCopyMap(activeToolSpec);
        historyById[frameId] = _deepCopyMap(activeToolSpec);

        final enrichedSpec = _enrichToolSpecForDemoQuality(
          activeToolSpec,
          rawFrame: raw,
          frameIndex: i,
          totalFrames: rawFrames.length,
        );
        final compiledElement = compileToolToElementSpec(enrichedSpec);
        final existingElems = raw['elements'] is List
            ? List<dynamic>.from(raw['elements'] as List)
            : <dynamic>[];
        raw['elements'] = [...compiledElement, ...existingElems];
        // Marca las directivas de tool/edit como consumidas para que
        // resolveEditableFrames sea idempotente si normalizeSceneMap se llama 2 veces.
        for (final k in const [
          'tool', 'g', 'graph', 'chart',
          'edit', 'e', 'patch',
          'reuse', 'base', 'template',
          'same', 'inherit',
          'draw', 'overlay', 'combine', 'secondaryTool',
        ]) {
          raw.remove(k);
        }
      }

      resolved.add(raw);
    }

    return resolved;
  }

  static const List<String> _demoGradeHexPalette = [
    '#2563EB', // Azul eléctrico
    '#10B981', // Esmeralda
    '#7C3AED', // Violeta
    '#F59E0B', // Ámbar
    '#F43F5E', // Coral
    '#06B6D4', // Cian
    '#4F46E5', // Índigo
    '#0D9488', // Teal
    '#F97316', // Naranja
    '#EC4899', // Rosa
  ];

  /// Enriquecedor automático en cliente (0 tokens extra para la IA):
  /// - Asigna paletas vibrantes multicolor por escena y por ítem (cards, bars,
  ///   events, steps, shapes, beakers, layers, branches, compare) cuando un
  ///   modelo ligero omite colores.
  /// - Agrega badges de progresión (`Paso X de N`) y resalta el resultado final
  ///   para igualar o superar la calidad visual de las demos integradas.
  static Map<String, dynamic> _enrichToolSpecForDemoQuality(
    Map<String, dynamic> spec, {
    required Map<String, dynamic> rawFrame,
    required int frameIndex,
    required int totalFrames,
  }) {
    final out = _deepCopyMap(spec);
    final isLastFrame = totalFrames >= 2 && frameIndex == totalFrames - 1;

    // 1. Color de acento vibrante por escena si el modelo no especificó uno
    final rawColor = out['color']?.toString().trim() ?? '';
    if (rawColor.isEmpty) {
      out['color'] =
          _demoGradeHexPalette[frameIndex % _demoGradeHexPalette.length];
    }

    // 2. Multicolor automático en colecciones de ítems (tarjetas, barras, hitos, etc.)
    const listKeys = [
      'cards',
      'bars',
      'events',
      'steps',
      'shapes',
      'beakers',
      'items',
      'nodes',
      'layers',
      'branches',
      'children',
      'slices',
      'segments',
    ];
    for (final key in listKeys) {
      final list = out[key];
      if (list is! List || list.isEmpty) continue;
      final hasAnyHighlight = list.any(
        (item) => item is Map && item['highlighted'] == true,
      );
      final updated = <dynamic>[];
      for (int j = 0; j < list.length; j++) {
        final item = list[j];
        if (item is Map) {
          final m = Map<String, dynamic>.from(item);
          final itemColor = m['color']?.toString().trim() ?? '';
          if (itemColor.isEmpty) {
            m['color'] = _demoGradeHexPalette[
                (j + frameIndex) % _demoGradeHexPalette.length];
          }
          if (!hasAnyHighlight &&
              isLastFrame &&
              j == list.length - 1 &&
              (key == 'bars' ||
                  key == 'events' ||
                  key == 'cards' ||
                  key == 'steps')) {
            m['highlighted'] = true;
          }
          updated.add(m);
        } else {
          updated.add(item);
        }
      }
      out[key] = updated;
    }

    // 3. Contraste dual automático en tarjetas comparativas (`compare`)
    if (out['left'] is Map) {
      final left = Map<String, dynamic>.from(out['left'] as Map);
      left['color'] ??= '#2563EB';
      out['left'] = left;
    }
    if (out['right'] is Map) {
      final right = Map<String, dynamic>.from(out['right'] as Map);
      right['color'] ??= '#10B981';
      out['right'] = right;
    }

    // 4. Badges automáticos de progreso y cierre visual estilo demo
    final hasTop = out['topBadge'] != null || out['top'] != null;
    final hasResult = out['resultBadge'] != null ||
        out['result'] != null ||
        out['r'] != null;

    if (totalFrames >= 2 && !hasTop && !isLastFrame) {
      out['topBadge'] = 'Paso ${frameIndex + 1} de $totalFrames';
    }
    if (isLastFrame && !hasResult) {
      final eq = (rawFrame['formula'] ?? rawFrame['eq'] ?? '').toString().trim();
      if (eq.isNotEmpty && eq.length <= 28) {
        out['resultBadge'] = eq;
      }
    }

    return out;
  }

  static String _resolveOrInferToolName(
    String rawName,
    Map<String, dynamic> frame,
  ) {
    if (isTool(rawName)) return rawName;
    final clean = rawName.replaceAll('-', '_').replaceAll(' ', '_');
    if (isTool(clean)) return clean;

    // Coincidencia semántica para nombres que las IAs suelen inventar
    if (clean.contains('draw') ||
        clean.contains('dibuj') ||
        clean.contains('sketch') ||
        clean.contains('shape') ||
        clean.contains('figur')) {
      return 'draw';
    }
    if (clean.contains('hist') ||
        clean.contains('crono') ||
        clean.contains('hito') ||
        clean.contains('time')) {
      return 'timeline';
    }
    if (clean.contains('geo') ||
        clean.contains('triang') ||
        clean.contains('cuadr') ||
        clean.contains('circul') ||
        clean.contains('polig')) {
      return 'geometry';
    }
    if (clean.contains('fila') || clean.contains('lineup') || clean.contains('people')) {
      return 'row_people';
    }
    if (clean.contains('secuen') || clean.contains('serie') || clean.contains('patron')) {
      return 'sequence_row';
    }
    if (clean.contains('cripto') ||
        clean.contains('crypto') ||
        clean.contains('wallet') ||
        clean.contains('block')) {
      return 'crypto_blockchain';
    }
    if (clean.contains('map') || clean.contains('region')) {
      return 'bolivia_regions';
    }
    if (clean.contains('card') || clean.contains('tarjet') || clean.contains('resum')) {
      return 'grammar_cards';
    }
    if (clean.contains('compar') || clean.contains('vs')) {
      return 'compare';
    }
    if (clean.contains('flujo') || clean.contains('flow') || clean.contains('proceso')) {
      return 'flow';
    }

    // Inferencia por estructura de datos del frame
    if (frame['shapes'] is List || frame['draw'] is List) return 'draw';
    if (frame['events'] is List) return 'timeline';
    if (frame['cards'] is List) return 'grammar_cards';
    if (frame['steps'] is List) return 'equation_steps';
    if (frame['headers'] is List || frame['rows'] is List) return 'table';
    if (frame['left'] != null && frame['right'] != null) return 'compare';
    if (frame['data'] is Map && (frame['data'] as Map).values.any((v) => v is num)) {
      return 'bar_chart';
    }
    return 'grammar_cards';
  }

  static bool _hasDirectDataOverride(Map<String, dynamic> frame) {
    const dataKeys = [
      'events', 'data', 'bars', 'points', 'cards', 'steps', 'shapes',
      'draw', 'frontCount', 'backCount', 'values', 'fn', 'items', 'stages',
      'headers', 'rows', 'branches', 'layers', 'reactants', 'products',
      'beakers', 'voltage', 'current', 'resistors',
    ];
    return dataKeys.any(frame.containsKey);
  }

  static Map<String, dynamic> _extractToolPayload(
    Map<String, dynamic> frame,
    String toolName,
  ) {
    final payload = <String, dynamic>{'tool': toolName};
    for (final entry in frame.entries) {
      if (const {
        'id', 'caption', 'c', 'text', 'texto', 'formula', 'eq', 'durationMs',
        'theme', 'th', 'style', 'transition', 'tr', 'elements', 'edit', 'e',
        'reuse', 'base', 'tool', 'g', 'graph', 'chart',
      }.contains(entry.key)) {
        continue;
      }
      payload[entry.key] = entry.value;
    }
    if (toolName == 'grammar_cards' && payload['cards'] == null) {
      final captionText = (frame['caption'] ?? frame['c'] ?? frame['text'] ?? '').toString().trim();
      final eqText = (frame['formula'] ?? frame['eq'] ?? '').toString().trim();
      if (captionText.isNotEmpty || eqText.isNotEmpty) {
        payload['cards'] = [
          {
            'title': eqText.isNotEmpty ? eqText : 'Punto clave',
            'body': captionText.isNotEmpty ? captionText : eqText,
          },
        ];
      }
    }
    return payload;
  }

  static Map<String, dynamic> _mergeDirectOverrides(
    Map<String, dynamic> spec,
    Map<String, dynamic> frame,
  ) {
    const overrideKeys = [
      'r', 'result', 'resultBadge', 'top', 'topBadge',
      'ch', 'character', 'characters', 'obj', 'object',
      'color', 'highlight', 'fn', 'fns', 'points', 'data', 'values', 'value',
      'bars', 'events', 'stages', 'items', 'cards', 'steps', 'labels',
      'count', 'frontCount', 'backCount', 'highlightIndex', 'highlightLabel',
      'frontLabel', 'backLabel', 'min', 'max', 'jumps', 'range', 'sublabels',
      'voltage', 'current', 'resistors', 'unit', 'mode',
      'shapes', 'draw', 'overlay', 'combine', 'secondaryTool',
    ];
    final out = _deepCopyMap(spec);
    for (final k in overrideKeys) {
      if (frame.containsKey(k)) {
        out[k] = frame[k];
      }
    }
    return out;
  }

  /// Compila una especificación compacta de herramienta en uno o más elementos
  /// listos para [CanvasFrame] / [UniversalLayoutEngine] / [CanvasScenePainter].
  static List<Map<String, dynamic>> compileToolToElementSpec(
    Map<String, dynamic> spec,
  ) {
    final tool = (spec['tool'] ?? spec['g'] ?? '').toString().trim().toLowerCase();
    final resultBadge = spec['resultBadge'] ?? spec['result'] ?? spec['r'];
    final topBadge = spec['topBadge'] ?? spec['top'];
    final hasChar = spec['ch'] != null;
    final out = <Map<String, dynamic>>[];

    final stemKind = _stemToolKindMap[tool];
    final catalogPreset = stemKind == null ? VectorToolCatalog.resolve(tool) : null;
    if (stemKind != null) {
      out.add({
        'type': 'chart_tool',
        'chartKind': stemKind,
        'color': spec['color'] ?? '#4F46E5',
        'hasChar': hasChar,
        'meta': Map<String, dynamic>.from(spec),
        'topBadge': ?topBadge,
        'resultBadge': ?resultBadge,
      });
    } else if (catalogPreset != null) {
      final mergedMeta = <String, dynamic>{
        ...catalogPreset.defaults,
        ...spec,
      };
      out.add({
        'type': 'chart_tool',
        'chartKind': catalogPreset.engine,
        'color': spec['color'] ?? catalogPreset.defaultColor,
        'hasChar': hasChar,
        'meta': mergedMeta,
        'topBadge': ?topBadge,
        'resultBadge': ?resultBadge,
      });
    } else {
      switch (tool) {
        case 'cartesian':
        case 'cartesian_plot':
        case 'function':
        case 'funcion':
          out.add(_buildCartesianSpec(spec, topBadge: topBadge, resultBadge: resultBadge));
          break;

        case 'line_chart':
        case 'line':
        case 'lineas':
          out.add(_buildLineChartSpec(spec, topBadge: topBadge, resultBadge: resultBadge));
          break;

        case 'bar_chart':
        case 'bars':
        case 'barras':
          out.add(_buildBarChartSpec(spec, topBadge: topBadge, resultBadge: resultBadge));
          break;

        case 'pie_chart':
        case 'pie':
        case 'pastel':
          out.add(_buildPieSpec(spec, topBadge: topBadge, resultBadge: resultBadge));
          break;

        case 'donut':
        case 'donut_chart':
        case 'dona':
          out.add(_buildDonutSpec(spec, topBadge: topBadge, resultBadge: resultBadge));
          break;

        case 'number_line':
        case 'recta':
          out.add(_buildNumberLineSpec(spec, topBadge: topBadge, resultBadge: resultBadge));
          break;

        case 'radar':
        case 'radar_chart':
          out.add(_buildRadarSpec(spec, topBadge: topBadge, resultBadge: resultBadge));
          break;

        case 'scatter':
        case 'scatter_plot':
        case 'dispersion':
          out.add(_buildScatterSpec(spec, topBadge: topBadge, resultBadge: resultBadge));
          break;

        case 'gauge':
        case 'meter':
        case 'velocimetro':
          out.add(_buildGaugeSpec(spec, topBadge: topBadge, resultBadge: resultBadge));
          break;

        case 'progress':
        case 'progress_bars':
        case 'ranking':
        case 'progreso':
          out.add(_buildProgressBarsSpec(spec, topBadge: topBadge, resultBadge: resultBadge));
          break;

        case 'venn':
          out.add(_buildVennSpec(spec, topBadge: topBadge, resultBadge: resultBadge));
          break;

        case 'timeline':
        case 'linea_tiempo':
          out.add(_buildTimelineSpec(spec, topBadge: topBadge, resultBadge: resultBadge));
          break;

        case 'mindmap':
        case 'mapa_mental':
          out.add(_buildMindmapSpec(spec, topBadge: topBadge, resultBadge: resultBadge));
          break;

        case 'cycle':
        case 'ciclo':
          out.add(_buildCycleSpec(spec, topBadge: topBadge, resultBadge: resultBadge));
          break;

        case 'pyramid':
        case 'piramide':
        case 'funnel':
        case 'embudo':
          out.add(_buildPyramidSpec(spec, topBadge: topBadge, resultBadge: resultBadge));
          break;

        case 'flow':
          out.add(_buildFlowSpec(spec, topBadge: topBadge, resultBadge: resultBadge));
          break;

        case 'compare':
        case 'comparar':
          out.add(_buildCompareSpec(spec, topBadge: topBadge, resultBadge: resultBadge));
          break;

        case 'balance':
        case 'balanza':
          out.add({
            'type': 'quantitative_scene',
            'mode': 'equation_balance',
            'leftLabel': (spec['left'] ?? spec['leftLabel'] ?? 'x').toString(),
            'rightLabel': (spec['right'] ?? spec['rightLabel'] ?? '10').toString(),
            'operator': (spec['operator'] ?? '=').toString(),
            'tilt': (spec['tilt'] ?? 'balanced').toString(),
            if (spec['op'] != null || spec['operationLabel'] != null)
              'operationLabel': (spec['op'] ?? spec['operationLabel']).toString(),
            'topBadge': ?topBadge,
            'resultBadge': ?resultBadge,
          });
          break;

        case 'fraction':
        case 'fraccion':
          final numVal = _toInt(spec['num'] ?? spec['filled'], 1);
          final denVal = _toInt(spec['den'] ?? spec['total'], 4).clamp(1, 20);
          final cols = denVal <= 5 ? denVal : (denVal <= 10 ? 5 : 4);
          final rows = (denVal / cols).ceil();
          out.add({
            'type': 'quantitative_scene',
            'mode': 'fraction_grid',
            'gridRows': rows,
            'gridCols': cols,
            'filled': numVal,
            'fractionLabel': (spec['label'] ?? '$numVal/$denVal').toString(),
            'topBadge': ?topBadge,
            'resultBadge': ?resultBadge,
          });
          break;

        case 'table':
        case 'tabla':
          out.add({
            'type': 'quantitative_scene',
            'mode': 'matrix_table',
            ...spec,
            'topBadge': ?topBadge,
            'resultBadge': ?resultBadge,
          });
          break;

        case 'geometry':
        case 'geometria':
          out.add({
            'type': 'geometry_scene',
            ...spec,
            'topBadge': ?topBadge,
            'resultBadge': ?resultBadge,
          });
          break;

        case 'physics':
        case 'fisica':
          if (spec['nodes'] is List) {
            out.add({
              'type': 'track_timeline_scene',
              'mode': 'track',
              ...spec,
              'topBadge': ?topBadge,
              'resultBadge': ?resultBadge,
            });
          } else {
            out.add({
              'type': 'force_diagram',
              ...spec,
              if (topBadge != null) 'topBadge': topBadge.toString(),
            });
          }
          break;

        case 'row_people':
        case 'fila_personas':
        case 'lineup':
          out.add({
            'type': 'row_people',
            ...spec,
            if (topBadge != null) 'topBadge': topBadge.toString(),
          });
          if (resultBadge != null && resultBadge.toString().trim().isNotEmpty) {
            out.add({
              'type': 'badge',
              'x': 200,
              'y': 376,
              'color': '#059669',
              'label': resultBadge.toString(),
              'highlight': true,
            });
          }
          break;

        case 'sequence_row':
        case 'secuencia':
          out.add({
            'type': 'sequence_row',
            ...spec,
            if (topBadge != null) 'topBadge': topBadge.toString(),
          });
          if (resultBadge != null && resultBadge.toString().trim().isNotEmpty) {
            out.add({
              'type': 'badge',
              'x': 200,
              'y': 376,
              'color': '#059669',
              'label': resultBadge.toString(),
              'highlight': true,
            });
          }
          break;

        case 'draw':
        case 'sketch':
        case 'dibujar':
        case 'dibujo':
        case 'shapes':
        case 'custom_draw':
          final drawShapes = spec['shapes'] ??
              spec['draw'] ??
              spec['figures'] ??
              spec['items'] ??
              const [];
          out.add({
            'type': 'custom_draw',
            'shapes': drawShapes,
            if (spec['color'] != null) 'color': spec['color'],
            if (spec['region'] != null) 'region': spec['region'],
            'topBadge': ?topBadge,
            'resultBadge': ?resultBadge,
          });
          break;

        case 'stage':
        case 'escena':
        default:
          final stageItems = <dynamic>[
            if (spec['items'] is List) ...(spec['items'] as List),
            if (spec['show'] is List) ...(spec['show'] as List),
          ];
          if (spec['ch'] != null) {
            stageItems.addAll(_parseCharacterShorthands(spec['ch']));
          }
          if (spec['obj'] != null) {
            stageItems.addAll(_parseObjectShorthands(spec['obj']));
          }
          out.add({
            'type': 'easy_stage',
            'items': stageItems,
            if (spec['arrangement'] != null) 'arrangement': spec['arrangement'],
            if (spec['connect'] == true) 'connect': true,
            'topBadge': ?topBadge,
            'resultBadge': ?resultBadge,
          });
          return out;
      }
    }

    // Propagar `hasChar` a la gráfica principal para que reserve la franja inferior
    // limpia del personaje + globo sin solapar nunca tablas ni ejes.
    if (hasChar && out.isNotEmpty) {
      out.first['hasChar'] = true;
    }

    // Combinación de herramientas (`combine` / `secondaryTool`):
    // Permite unir dos herramientas en una misma escena (ej. gráfica + dibujo,
    // o dos herramientas apiladas en franja superior/inferior).
    final combineRaw = spec['combine'] ?? spec['secondaryTool'];
    if (combineRaw is Map<String, dynamic>) {
      final secToolRaw =
          (combineRaw['tool'] ?? combineRaw['g'] ?? (combineRaw['shapes'] != null ? 'draw' : null))
              ?.toString()
              .trim()
              .toLowerCase();
      if (secToolRaw != null && secToolRaw.isNotEmpty) {
        final secTool = _resolveOrInferToolName(secToolRaw, combineRaw);
        final secSpec = <String, dynamic>{
          ...combineRaw,
          'tool': secTool,
        }
          ..remove('ch')
          ..remove('r')
          ..remove('result')
          ..remove('resultBadge')
          ..remove('top')
          ..remove('topBadge')
          ..remove('combine')
          ..remove('secondaryTool');
        final secCompiled = compileToolToElementSpec(secSpec);
        if (secCompiled.isNotEmpty) {
          // Si la primera y la segunda son gráficos/dibujos, divide arriba/abajo
          // salvo que se especifique `overlay: true`.
          final asOverlay = combineRaw['overlay'] == true || secTool == 'draw';
          if (!asOverlay && out.isNotEmpty) {
            out.first['region'] ??= 'top';
            secCompiled.first['region'] ??= 'bottom';
          }
          if (hasChar) {
            secCompiled.first['hasChar'] = true;
          }
          if (resultBadge != null && resultBadge.toString().trim().isNotEmpty) {
            secCompiled.first['hasResult'] = true;
          }
          if (asOverlay && secCompiled.first['type'] == 'custom_draw') {
            secCompiled.first['isOverlay'] = true;
          }
          out.addAll(secCompiled);
        }
      }
    }

    // Capa de dibujo libre superpuesta (`draw: [...]` / `overlay: [...]`) sobre
    // CUALQUIER herramienta principal (flechas, círculos de énfasis, ángulos, etiquetas).
    final isPrimaryDraw = const {
      'draw', 'sketch', 'dibujar', 'dibujo', 'shapes', 'custom_draw',
    }.contains(tool);
    final overlayDraw = !isPrimaryDraw ? (spec['draw'] ?? spec['overlay']) : null;
    if (overlayDraw is List && overlayDraw.isNotEmpty) {
      out.add({
        'type': 'custom_draw',
        'shapes': overlayDraw,
        'isOverlay': true,
        'hasChar': hasChar,
        'hasTop': topBadge != null && topBadge.toString().trim().isNotEmpty,
        'hasResult': resultBadge != null && resultBadge.toString().trim().isNotEmpty,
      });
    }

    // Personaje u objeto compacto colocado en franja dedicada adaptada al lienzo 1:1
    if (hasChar) {
      final chars = _parseCharacterShorthands(spec['ch']);
      if (chars.isNotEmpty) {
        out.add({
          'type': 'tool_companion_strip',
          'characters': chars,
          'hasResult': resultBadge != null && resultBadge.toString().trim().isNotEmpty,
        });
      }
    }

    if (spec['obj'] != null) {
      final objs = _parseObjectShorthands(spec['obj']);
      if (objs.isNotEmpty) {
        out.add({
          'type': 'tool_object_strip',
          'objects': objs,
          'hasTop': topBadge != null && topBadge.toString().trim().isNotEmpty,
        });
      }
    }

    return out;
  }

  /// Expande herramientas vectoriales nativas directamente a [CanvasElement]s
  /// (usado por [UniversalLayoutEngine] para `chart_tool`).
  static List<CanvasElement> expandVectorChartTool(
    Map<String, dynamic> raw, {
    required double canvasWidth,
    required double canvasHeight,
  }) {
    final kind = (raw['chartKind'] ?? '').toString().toLowerCase();
    final out = <CanvasElement>[];
    final hasTop = raw['topBadge'] != null && raw['topBadge'].toString().trim().isNotEmpty;
    final hasRes = raw['resultBadge'] != null && raw['resultBadge'].toString().trim().isNotEmpty;
    final hasChar = raw['hasChar'] == true;

    final leftPad = 16.0;
    final rightPad = 16.0;
    final topPad = hasTop ? 36.0 : 14.0;
    final charBandH = hasChar ? (canvasHeight >= 320 ? 86.0 : 60.0) : 0.0;
    final botPad = (hasRes ? 48.0 : 14.0) + charBandH;
    final fullW = math.max(160.0, canvasWidth - leftPad - rightPad);
    final fullH = math.max(110.0, canvasHeight - topPad - botPad);

    final region = (raw['region'] ?? 'full').toString().trim().toLowerCase();
    double areaX = leftPad;
    double areaY = topPad;
    double w = fullW;
    double h = fullH;
    if (region == 'top') {
      h = math.max(90.0, fullH * 0.48);
    } else if (region == 'bottom') {
      areaY = topPad + fullH * 0.52;
      h = math.max(90.0, fullH * 0.48);
    } else if (region == 'left') {
      w = math.max(110.0, fullW * 0.48);
    } else if (region == 'right') {
      areaX = leftPad + fullW * 0.52;
      w = math.max(110.0, fullW * 0.48);
    }
    final color = parseHexColor(raw['color'], const Color(0xFF2563EB));

    if (StemToolPainter.handles(kind) || ExtendedVectorToolPainter.handles(kind)) {
      out.add(
        CanvasElement(
          id: 'stem_${kind}_$region',
          type: kind,
          x: areaX,
          y: areaY,
          width: w,
          height: h,
          color: color,
          label: raw['label']?.toString(),
          meta: Map<String, dynamic>.from(raw['meta'] as Map? ?? const {}),
        ),
      );
    } else {
      switch (kind) {
        case 'cartesian_plot':
        case 'line_chart':
        case 'number_line':
        case 'scatter_plot':
        case 'progress_bars':
          out.add(
            CanvasElement(
              id: 'vec_${kind}_$region',
              type: kind,
              x: areaX,
              y: areaY,
              width: w,
              height: h,
              color: color,
              label: raw['label']?.toString(),
              meta: Map<String, dynamic>.from(raw['meta'] as Map? ?? const {}),
            ),
          );
          break;
        case 'radar_chart':
        case 'gauge_meter':
        case 'donut_chart':
          final cx = kind == 'donut_chart'
              ? areaX + w * 0.34
              : areaX + w * 0.5;
          final cy = areaY + h * 0.52;
          final r = math.min(w * (kind == 'donut_chart' ? 0.28 : 0.42), h * 0.44);
          out.add(
            CanvasElement(
              id: 'vec_${kind}_$region',
              type: kind,
              x: cx,
              y: cy,
              radius: r,
              color: color,
              label: raw['label']?.toString(),
              meta: Map<String, dynamic>.from(raw['meta'] as Map? ?? const {}),
            ),
          );
          break;
      }
    }

    if (hasTop) {
      out.add(
        CanvasElement(
          id: 'tool_top_badge',
          type: 'badge',
          x: canvasWidth / 2,
          y: 16,
          color: const Color(0xFF0F172A),
          label: raw['topBadge'].toString(),
          fontSize: 10.5,
        ),
      );
    }
    if (hasRes) {
      out.add(
        CanvasElement(
          id: 'tool_result_badge',
          type: 'badge',
          x: canvasWidth / 2,
          y: canvasHeight - 16,
          color: const Color(0xFF10B981),
          label: raw['resultBadge'].toString(),
          fontSize: 11.5,
          highlighted: true,
          isResultBadge: true,
        ),
      );
    }

    return out;
  }

  // ===========================================================================
  // CONSTRUCTORES COMPACTOS POR HERRAMIENTA
  // ===========================================================================
  static Map<String, dynamic> _buildCartesianSpec(
    Map<String, dynamic> spec, {
    dynamic topBadge,
    dynamic resultBadge,
  }) {
    final fns = <dynamic>[];
    if (spec['fn'] != null) {
      fns.add({
        'expr': spec['fn'].toString(),
        if (spec['color'] != null) 'color': spec['color'],
        if (spec['shade'] == true) 'shade': true,
      });
    }
    if (spec['fns'] is List) {
      fns.addAll(spec['fns'] as List);
    }
    if (spec['functions'] is List) {
      fns.addAll(spec['functions'] as List);
    }
    final xRange = spec['xRange'] is List ? spec['xRange'] as List : null;
    final yRange = spec['yRange'] is List ? spec['yRange'] as List : null;

    return {
      'type': 'chart_tool',
      'chartKind': 'cartesian_plot',
      'hasChar': spec['ch'] != null,
      if (spec['color'] != null) 'color': spec['color'],
      'topBadge': ?topBadge,
      'resultBadge': ?resultBadge,
      'meta': {
        'xMin': xRange != null && xRange.isNotEmpty ? xRange[0] : (spec['xMin'] ?? -6),
        'xMax': xRange != null && xRange.length > 1 ? xRange[1] : (spec['xMax'] ?? 6),
        'yMin': yRange != null && yRange.isNotEmpty ? yRange[0] : (spec['yMin'] ?? -5),
        'yMax': yRange != null && yRange.length > 1 ? yRange[1] : (spec['yMax'] ?? 5),
        'functions': fns,
        'points': spec['points'] ?? const [],
      },
    };
  }

  static Map<String, dynamic> _buildLineChartSpec(
    Map<String, dynamic> spec, {
    dynamic topBadge,
    dynamic resultBadge,
  }) {
    List<String> labels = [];
    List<Map<String, dynamic>> series = [];

    if (spec['data'] is Map) {
      final map = spec['data'] as Map;
      labels = map.keys.map((e) => e.toString()).toList();
      series = [
        {
          'values': map.values.map((v) => _toDouble(v, 0)).toList(),
          if (spec['color'] != null) 'color': spec['color'],
        },
      ];
    } else if (spec['series'] is List) {
      labels = (spec['labels'] as List?)?.map((e) => e.toString()).toList() ?? [];
      series = (spec['series'] as List).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
    } else if (spec['values'] is List) {
      final vals = (spec['values'] as List).map((v) => _toDouble(v, 0)).toList();
      labels = (spec['labels'] as List?)?.map((e) => e.toString()).toList() ??
          List.generate(vals.length, (i) => '${i + 1}');
      series = [
        {
          'values': vals,
          if (spec['color'] != null) 'color': spec['color'],
        },
      ];
    }

    return {
      'type': 'chart_tool',
      'chartKind': 'line_chart',
      'hasChar': spec['ch'] != null,
      if (spec['color'] != null) 'color': spec['color'],
      'topBadge': ?topBadge,
      'resultBadge': ?resultBadge,
      'meta': {
        'labels': labels,
        'series': series,
        'smooth': spec['smooth'] != false,
        'area': spec['area'] != false,
      },
    };
  }

  static Map<String, dynamic> _buildBarChartSpec(
    Map<String, dynamic> spec, {
    dynamic topBadge,
    dynamic resultBadge,
  }) {
    final bars = <Map<String, dynamic>>[];
    final highlight = spec['highlight']?.toString().toLowerCase();

    if (spec['data'] is Map) {
      for (final entry in (spec['data'] as Map).entries) {
        final lbl = entry.key.toString();
        bars.add({
          'label': lbl,
          'value': _toDouble(entry.value, 0),
          if (highlight != null && lbl.toLowerCase() == highlight) 'highlighted': true,
        });
      }
    } else if (spec['bars'] is List) {
      for (final b in (spec['bars'] as List).whereType<Map>()) {
        final m = Map<String, dynamic>.from(b);
        if (highlight != null && (m['label'] ?? '').toString().toLowerCase() == highlight) {
          m['highlighted'] = true;
        }
        bars.add(m);
      }
    }

    final transfers = <Map<String, dynamic>>[];
    if (spec['transfers'] is List) {
      transfers.addAll((spec['transfers'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)));
    }
    if (spec['arrow'] is String) {
      // Shorthand: "Ana->Luis:+6"
      final parts = (spec['arrow'] as String).split(':');
      final endpoints = parts.first.split('->');
      if (endpoints.length == 2) {
        final fromIdx = bars.indexWhere((b) => b['label'].toString().toLowerCase() == endpoints[0].trim().toLowerCase());
        final toIdx = bars.indexWhere((b) => b['label'].toString().toLowerCase() == endpoints[1].trim().toLowerCase());
        if (fromIdx >= 0 && toIdx >= 0) {
          transfers.add({
            'from': fromIdx,
            'to': toIdx,
            'label': parts.length > 1 ? parts[1].trim() : '',
          });
        }
      }
    }

    return {
      'type': 'quantitative_scene',
      'mode': 'comparison_bars',
      'bars': bars,
      if (transfers.isNotEmpty) 'transfers': transfers,
      'topBadge': ?topBadge,
      'resultBadge': ?resultBadge,
    };
  }

  static Map<String, dynamic> _buildPieSpec(
    Map<String, dynamic> spec, {
    dynamic topBadge,
    dynamic resultBadge,
  }) {
    final slices = _extractSlices(spec);
    return {
      'type': 'quantitative_scene',
      'mode': 'pie_chart',
      'slices': slices,
      'topBadge': ?topBadge,
      'resultBadge': ?resultBadge,
    };
  }

  static Map<String, dynamic> _buildDonutSpec(
    Map<String, dynamic> spec, {
    dynamic topBadge,
    dynamic resultBadge,
  }) {
    final slices = _extractSlices(spec);
    return {
      'type': 'chart_tool',
      'chartKind': 'donut_chart',
      'hasChar': spec['ch'] != null,
      'topBadge': ?topBadge,
      'resultBadge': ?resultBadge,
      'meta': {
        'slices': slices,
        'centerLabel': (spec['center'] ?? spec['centerLabel'] ?? '100%').toString(),
      },
    };
  }

  static List<Map<String, dynamic>> _extractSlices(Map<String, dynamic> spec) {
    final highlight = spec['highlight']?.toString().toLowerCase();
    if (spec['slices'] is List) {
      return (spec['slices'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (spec['data'] is Map) {
      return (spec['data'] as Map).entries.map((e) {
        final lbl = e.key.toString();
        return <String, dynamic>{
          'label': lbl,
          'value': _toDouble(e.value, 0),
          if (highlight != null && lbl.toLowerCase() == highlight) 'highlighted': true,
        };
      }).toList();
    }
    return const [];
  }

  static Map<String, dynamic> _buildNumberLineSpec(
    Map<String, dynamic> spec, {
    dynamic topBadge,
    dynamic resultBadge,
  }) {
    final range = spec['range'] is List ? spec['range'] as List : null;
    final rawJumps = (spec['jumps'] as List?) ?? const [];
    final jumps = rawJumps.map((j) {
      if (j is List && j.length >= 2) {
        return <String, dynamic>{
          'from': j[0],
          'to': j[1],
          if (j.length >= 3) 'label': j[2].toString(),
        };
      }
      return j;
    }).toList();

    return {
      'type': 'chart_tool',
      'chartKind': 'number_line',
      'hasChar': spec['ch'] != null,
      if (spec['color'] != null) 'color': spec['color'],
      'topBadge': ?topBadge,
      'resultBadge': ?resultBadge,
      'meta': {
        'min': spec['min'] ?? -5,
        'max': spec['max'] ?? 5,
        if (spec['step'] != null) 'step': spec['step'],
        if (range != null && range.length >= 2) 'rangeFrom': range[0],
        if (range != null && range.length >= 2) 'rangeTo': range[1],
        'openStart': spec['openStart'] == true,
        'openEnd': spec['openEnd'] == true,
        'jumps': jumps,
        'points': spec['points'] ?? const [],
      },
    };
  }

  static Map<String, dynamic> _buildRadarSpec(
    Map<String, dynamic> spec, {
    dynamic topBadge,
    dynamic resultBadge,
  }) {
    List<String> axes = [];
    List<double> values = [];
    if (spec['data'] is Map) {
      for (final e in (spec['data'] as Map).entries) {
        axes.add(e.key.toString());
        values.add(_toDouble(e.value, 50));
      }
    } else {
      axes = (spec['axes'] as List?)?.map((e) => e.toString()).toList() ?? [];
      values = (spec['values'] as List?)?.map((e) => _toDouble(e, 50)).toList() ?? [];
    }
    return {
      'type': 'chart_tool',
      'chartKind': 'radar_chart',
      'hasChar': spec['ch'] != null,
      if (spec['color'] != null) 'color': spec['color'],
      'topBadge': ?topBadge,
      'resultBadge': ?resultBadge,
      'meta': {
        'axes': axes,
        'values': values,
        'max': spec['max'] ?? 100,
      },
    };
  }

  static Map<String, dynamic> _buildScatterSpec(
    Map<String, dynamic> spec, {
    dynamic topBadge,
    dynamic resultBadge,
  }) {
    return {
      'type': 'chart_tool',
      'chartKind': 'scatter_plot',
      'hasChar': spec['ch'] != null,
      if (spec['color'] != null) 'color': spec['color'],
      'topBadge': ?topBadge,
      'resultBadge': ?resultBadge,
      'meta': {
        'points': spec['points'] ?? spec['data'] ?? const [],
        'trendline': spec['trendline'] != false,
      },
    };
  }

  static Map<String, dynamic> _buildGaugeSpec(
    Map<String, dynamic> spec, {
    dynamic topBadge,
    dynamic resultBadge,
  }) {
    return {
      'type': 'chart_tool',
      'chartKind': 'gauge_meter',
      'hasChar': spec['ch'] != null,
      if (spec['color'] != null) 'color': spec['color'],
      'label': spec['label']?.toString(),
      'topBadge': ?topBadge,
      'resultBadge': ?resultBadge,
      'meta': {
        'value': _toDouble(spec['value'] ?? spec['v'], 75),
        'max': _toDouble(spec['max'], 100),
        'unit': (spec['unit'] ?? '%').toString(),
      },
    };
  }

  static Map<String, dynamic> _buildProgressBarsSpec(
    Map<String, dynamic> spec, {
    dynamic topBadge,
    dynamic resultBadge,
  }) {
    final items = <Map<String, dynamic>>[];
    final highlight = spec['highlight']?.toString().toLowerCase();
    if (spec['data'] is Map) {
      for (final e in (spec['data'] as Map).entries) {
        final lbl = e.key.toString();
        items.add({
          'label': lbl,
          'value': _toDouble(e.value, 0),
          if (highlight != null && lbl.toLowerCase() == highlight) 'highlighted': true,
        });
      }
    } else if (spec['items'] is List) {
      items.addAll((spec['items'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)));
    }
    return {
      'type': 'chart_tool',
      'chartKind': 'progress_bars',
      'hasChar': spec['ch'] != null,
      'topBadge': ?topBadge,
      'resultBadge': ?resultBadge,
      'meta': {
        'items': items,
        if (spec['max'] != null) 'max': spec['max'],
        'unit': (spec['unit'] ?? '%').toString(),
      },
    };
  }

  static Map<String, dynamic> _buildVennSpec(
    Map<String, dynamic> spec, {
    dynamic topBadge,
    dynamic resultBadge,
  }) {
    if (spec['sets'] is List) {
      return {
        'type': 'logic_set_scene',
        'mode': 'venn_diagram',
        ...spec,
        'topBadge': ?topBadge,
        'resultBadge': ?resultBadge,
      };
    }
    // Ultra-compacto: a: "Mate:15", b: "Fís:12", c: "Quím:9", ab: "8", u: "40", out: "5"
    final sets = <Map<String, dynamic>>[];
    for (final key in const ['a', 'b', 'c']) {
      if (spec[key] != null) {
        final parts = spec[key].toString().split(':');
        sets.add({
          'label': parts[0].trim(),
          'onlyValue': parts.length > 1 ? parts[1].trim() : '',
        });
      }
    }
    final inter = <String, dynamic>{};
    for (final k in const ['ab', 'bc', 'ac', 'abc']) {
      if (spec[k] != null) inter[k] = spec[k].toString();
    }
    return {
      'type': 'logic_set_scene',
      'mode': 'venn_diagram',
      if (spec['u'] != null || spec['universe'] != null)
        'universe': (spec['u'] ?? spec['universe']).toString(),
      if (spec['out'] != null || spec['outsideValue'] != null)
        'outsideValue': (spec['out'] ?? spec['outsideValue']).toString(),
      'sets': sets,
      'intersections': inter,
      'topBadge': ?topBadge,
      'resultBadge': ?resultBadge,
    };
  }

  static Map<String, dynamic> _buildTimelineSpec(
    Map<String, dynamic> spec, {
    dynamic topBadge,
    dynamic resultBadge,
  }) {
    final dataMap = spec['data'] is Map ? spec['data'] as Map : null;
    final rawEvents = (spec['events'] ??
            spec['items'] ??
            dataMap?['events'] ??
            dataMap?['items'] ??
            const []) as List;
    final events = rawEvents.map((e) {
      if (e is Map) {
        final map = Map<String, dynamic>.from(e);
        if (map['title'] == null && map['label'] != null) {
          map['title'] = map['label'];
        }
        return map;
      }
      final parts = e.toString().split('|');
      return <String, dynamic>{
        'year': parts.isNotEmpty ? parts[0].trim() : '',
        'title': parts.length > 1 ? parts[1].trim() : parts[0].trim(),
        if (parts.length > 2) 'asset': parts[2].trim(),
      };
    }).toList();

    return {
      'type': 'track_timeline_scene',
      'mode': 'timeline',
      'events': events,
      'topBadge': ?topBadge,
      'resultBadge': ?resultBadge,
    };
  }

  static Map<String, dynamic> _buildMindmapSpec(
    Map<String, dynamic> spec, {
    dynamic topBadge,
    dynamic resultBadge,
  }) {
    final rawBranches = (spec['branches'] ?? spec['items'] ?? const []) as List;
    final branches = rawBranches.map((b) {
      if (b is Map<String, dynamic>) return b;
      final parts = b.toString().split('|');
      return <String, dynamic>{
        'label': parts[0].trim(),
        if (parts.length > 1 && parts[1].trim().isNotEmpty) 'asset': parts[1].trim(),
        if (parts.length > 2 && parts[2].trim().isNotEmpty) 'color': parts[2].trim(),
      };
    }).toList();
    return {
      'type': 'radial_mindmap',
      'center': spec['center'] is Map ? spec['center'] : {'label': (spec['center'] ?? 'Centro').toString()},
      'branches': branches,
      'topBadge': ?topBadge,
      'resultBadge': ?resultBadge,
    };
  }

  static Map<String, dynamic> _buildCycleSpec(
    Map<String, dynamic> spec, {
    dynamic topBadge,
    dynamic resultBadge,
  }) {
    final rawSteps = (spec['steps'] ?? spec['items'] ?? const []) as List;
    final steps = rawSteps.map((s) {
      if (s is Map<String, dynamic>) return s;
      final parts = s.toString().split('|');
      return <String, dynamic>{
        'label': parts[0].trim(),
        if (parts.length > 1 && parts[1].trim().isNotEmpty) 'asset': parts[1].trim(),
        if (parts.length > 2 && parts[2].trim().isNotEmpty) 'color': parts[2].trim(),
      };
    }).toList();
    return {
      'type': 'cycle_diagram',
      if (spec['center'] != null || spec['centerLabel'] != null)
        'centerLabel': (spec['center'] ?? spec['centerLabel']).toString(),
      'steps': steps,
      'topBadge': ?topBadge,
      'resultBadge': ?resultBadge,
    };
  }

  static Map<String, dynamic> _buildPyramidSpec(
    Map<String, dynamic> spec, {
    dynamic topBadge,
    dynamic resultBadge,
  }) {
    final rawLevels = (spec['levels'] ?? spec['items'] ?? const []) as List;
    final levels = rawLevels.map((l) {
      if (l is Map<String, dynamic>) return l;
      final parts = l.toString().split('|');
      return <String, dynamic>{
        'label': parts[0].trim(),
        if (parts.length > 1 && parts[1].trim().isNotEmpty) 'color': parts[1].trim(),
      };
    }).toList();
    return {
      'type': 'funnel_pyramid',
      'levels': levels,
      'topBadge': ?topBadge,
      'resultBadge': ?resultBadge,
    };
  }

  static Map<String, dynamic> _buildFlowSpec(
    Map<String, dynamic> spec, {
    dynamic topBadge,
    dynamic resultBadge,
  }) {
    final rawSteps = (spec['steps'] ?? spec['items'] ?? const []) as List;
    final steps = rawSteps.map((s) {
      if (s is Map<String, dynamic>) return s;
      final parts = s.toString().split('|');
      return <String, dynamic>{
        'title': parts[0].trim(),
        if (parts.length > 1 && parts[1].trim().isNotEmpty) 'asset': parts[1].trim(),
        if (parts.length > 2 && parts[2].trim().isNotEmpty) 'subtitle': parts[2].trim(),
      };
    }).toList();
    return {
      'type': 'conceptual_scene',
      'mode': 'process_steps',
      'steps': steps,
      'topBadge': ?topBadge,
      'resultBadge': ?resultBadge,
    };
  }

  static Map<String, dynamic> _buildCompareSpec(
    Map<String, dynamic> spec, {
    dynamic topBadge,
    dynamic resultBadge,
  }) {
    if (spec['cards'] is List) {
      return {
        'type': 'conceptual_scene',
        'mode': 'comparison_cards',
        ...spec,
        'topBadge': ?topBadge,
        'resultBadge': ?resultBadge,
      };
    }
    Map<String, dynamic> parseSide(dynamic raw) {
      if (raw is Map<String, dynamic>) return raw;
      final parts = raw.toString().split('|');
      return {
        'title': parts[0].trim(),
        'points': parts.length > 1
            ? parts[1].split(';').map((e) => e.trim()).where((e) => e.isNotEmpty).toList()
            : const <String>[],
        if (parts.length > 2 && parts[2].trim().isNotEmpty) 'asset': parts[2].trim(),
      };
    }

    return {
      'type': 'conceptual_scene',
      'mode': 'comparison_cards',
      'dividerLabel': (spec['vs'] ?? 'VS').toString(),
      'cards': [
        if (spec['left'] != null) parseSide(spec['left']),
        if (spec['right'] != null) parseSide(spec['right']),
      ],
      'topBadge': ?topBadge,
      'resultBadge': ?resultBadge,
    };
  }

  /// Parsea notación ultracompacta de personaje:
  /// `"Ana|teacher|f|explain|book|¡Mira la curva!"`
  static List<Map<String, dynamic>> _parseCharacterShorthands(dynamic raw) {
    final list = raw is List ? raw : [raw];
    final out = <Map<String, dynamic>>[];
    for (final item in list) {
      if (item is Map<String, dynamic>) {
        out.add(EasyJsonNormalizer.normalizeElementMap({'type': 'character', ...item}));
      } else if (item is String && item.trim().isNotEmpty) {
        final p = item.split('|').map((s) => s.trim()).toList();
        out.add(
          EasyJsonNormalizer.normalizeElementMap({
            'type': 'character',
            'label': EasyJsonNormalizer.normalizeCharacterLabel(p[0]) ?? 'KAI',
            if (p.length > 1 && p[1].isNotEmpty) 'role': p[1],
            if (p.length > 2 && p[2].isNotEmpty) 'gender': p[2],
            if (p.length > 3 && p[3].isNotEmpty) 'action': p[3],
            if (p.length > 4 && p[4].isNotEmpty) 'prop': p[4],
            if (p.length > 5 && p[5].isNotEmpty)
              'say': EasyJsonNormalizer.normalizeTutorBrandText(p[5]),
          }),
        );
      }
    }
    return out;
  }

  /// Parsea notación ultracompacta de objeto:
  /// `"rocket|gold|flying|Cohete"`
  static List<Map<String, dynamic>> _parseObjectShorthands(dynamic raw) {
    final list = raw is List ? raw : [raw];
    final out = <Map<String, dynamic>>[];
    for (final item in list) {
      if (item is Map<String, dynamic>) {
        out.add(EasyJsonNormalizer.normalizeElementMap({'type': 'svg', ...item}));
      } else if (item is String && item.trim().isNotEmpty) {
        final p = item.split('|').map((s) => s.trim()).toList();
        out.add({
          'type': 'svg',
          'asset': p[0],
          if (p.length > 1 && p[1].isNotEmpty) 'color': p[1],
          if (p.length > 2 && p[2].isNotEmpty) 'state': p[2],
          if (p.length > 3 && p[3].isNotEmpty) 'label': p[3],
        });
      }
    }
    return out;
  }

  static Map<String, dynamic> _deepCopyMap(Map<String, dynamic> src) {
    return src.map((k, v) {
      if (v is Map<String, dynamic>) return MapEntry(k, _deepCopyMap(v));
      if (v is List) return MapEntry(k, List<dynamic>.from(v));
      return MapEntry(k, v);
    });
  }

  static Map<String, dynamic> _deepMerge(
    Map<String, dynamic> base,
    Map<String, dynamic> patch,
  ) {
    final out = _deepCopyMap(base);
    for (final entry in patch.entries) {
      if (entry.value is Map<String, dynamic> && out[entry.key] is Map<String, dynamic>) {
        out[entry.key] = _deepMerge(
          out[entry.key] as Map<String, dynamic>,
          entry.value as Map<String, dynamic>,
        );
      } else {
        out[entry.key] = entry.value;
      }
    }
    return out;
  }

  static double _toDouble(dynamic v, double fallback) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v) ?? fallback;
    return fallback;
  }

  static int _toInt(dynamic v, int fallback) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? fallback;
    return fallback;
  }
}
