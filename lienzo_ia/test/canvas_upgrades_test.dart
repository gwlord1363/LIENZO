import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lienzo_ia/canvas_engine/library/reusable_chart_toolkit.dart';
import 'package:lienzo_ia/canvas_engine/library/vector_tool_catalog.dart';
import 'package:lienzo_ia/canvas_engine/models/ai_response_model.dart';
import 'package:lienzo_ia/canvas_engine/painters/chart_vector_painter.dart';
import 'package:lienzo_ia/canvas_engine/registry/procedural_object_composer.dart';
import 'package:lienzo_ia/canvas_engine/registry/svg_asset_registry.dart';
import 'package:lienzo_ia/canvas_engine/widgets/ai_canvas_widget.dart';
import 'package:lienzo_ia/canvas_engine/widgets/ai_rich_message_view.dart';
import 'package:lienzo_ia/canvas_engine/widgets/animated_character_widget.dart';

void main() {
  group('1000+ Composable Objects & Smooth SVGs', () {
    test('catalog supports well over 1,000 distinct composable objects', () {
      expect(SvgAssetRegistry.availableAssets.length, greaterThanOrEqualTo(120));
      expect(SvgAssetRegistry.totalComposableCombinations, greaterThan(10000));
    });

    test('compound Spanish/English names compose smooth geometricPrecision SVGs', () {
      final svg1 = SvgAssetRegistry.getSvgString(
        'cohete_dorado_volando',
        primaryColor: const Color(0xFF2563EB),
      );
      expect(svg1, isNotNull);
      expect(svg1, contains('shape-rendering="geometricPrecision"'));

      final svg2 = SvgAssetRegistry.getSvgString(
        'volcano',
        primaryColor: const Color(0xFFEF4444),
        state: 'burning',
        frameStyle: 'soft_blob',
      );
      expect(svg2, isNotNull);
      expect(svg2, contains('shape-rendering="geometricPrecision"'));

      // Unknown object falls back to clean semantic badge (never null or crash)
      final svgUnknown = SvgAssetRegistry.getSvgString(
        'objeto_inventado_ia',
        primaryColor: const Color(0xFF10B981),
      );
      expect(svgUnknown, isNotNull);
      expect(svgUnknown, contains('shape-rendering="geometricPrecision"'));
    });

    test('ProceduralObjectComposer exposes rich states and frames', () {
      expect(ProceduralObjectComposer.availableStates.length, greaterThanOrEqualTo(14));
      expect(ProceduralObjectComposer.availableFrames.length, greaterThanOrEqualTo(8));
    });
  });

  group('EasyJsonNormalizer for Basic AIs', () {
    test('parses ultra-simple Spanish JSON with trailing commas, named colors, and no coordinates', () {
      const messyBasicAiJson = '''
      Aquí tienes la escena:
      ```json
      {
        "titulo": "El Ciclo del Agua",
        "tema": "naturaleza",
        "transicion": "deslizar",
        "intro": "Veamos cómo viaja el agua en la naturaleza.",
        "escenas": [
          {
            "texto": "Ana explica cómo el sol evapora el océano.",
            "transicion": "acercar",
            "mostrar": [
              { "personaje": "Ana", "rol": "cientifica", "accion": "experimentar", "sostiene": "matraz", "color": "morado", "dice": "¡Se evapora!" },
              { "objeto": "sol_brillante", "color": "amarillo", "etiqueta": "Sol" },
              { "objeto": "oceano", "color": "azul", "etiqueta": "Océano" },
            ]
          },
          {
            "texto": "Todo forma un ciclo continuo.",
            "transicion": "rebote",
            "elementos": [
              {
                "type": "ciclo",
                "centerLabel": "Agua",
                "steps": [
                  { "label": "Evaporación", "asset": "sun", "color": "naranja" },
                  { "label": "Nubes", "asset": "cloud", "color": "celeste" },
                  { "label": "Lluvia", "asset": "rain", "color": "azul" }
                ]
              }
            ]
          }
        ],
        "truco": "Recuerda las 3 fases clave.",
      }
      ```
      ''';

      final msg = AiRichMessage.fromAiJson(messyBasicAiJson, id: 'basic_1');
      expect(msg.blocks.any((b) => b.type == 'text'), isTrue);
      expect(msg.blocks.any((b) => b.type == 'canvas'), isTrue);
      expect(msg.blocks.any((b) => b.type == 'tip'), isTrue);

      final scene = msg.blocks.firstWhere((b) => b.type == 'canvas').scene!;
      expect(scene.theme, 'nature');
      expect(scene.frames.length, 2);
      expect(scene.frames[0].transition, 'zoom');
      expect(scene.frames[1].transition, 'bounce');

      // Scene 1: character + speech bubble + 2 SVG objects
      final f0 = scene.frames[0];
      expect(f0.elements.any((e) => e.type == 'character' && e.action == 'experiment' && e.prop == 'flask'), isTrue);
      expect(f0.elements.any((e) => e.type == 'speech_bubble' && e.label == '¡Se evapora!'), isTrue);
      expect(f0.elements.where((e) => e.type == 'svg').length, 2);

      // Scene 2: cycle_diagram with curved arrows and pill nodes
      final f1 = scene.frames[1];
      expect(f1.elements.any((e) => e.type == 'curved_arrow'), isTrue);
      expect(f1.elements.any((e) => e.type == 'pill_node'), isTrue);
    });

    test('auto-positions raw elements when a basic AI omits x and y', () {
      const rawNoCoords = '''
      {
        "title": "Sin coordenadas",
        "elements": [
          { "type": "personaje", "label": "Juan", "accion": "saltar", "color": "azul" },
          { "type": "objeto", "asset": "apple", "label": "Manzana", "color": "rojo" }
        ]
      }
      ''';
      final msg = AiRichMessage.fromAiJson(rawNoCoords, id: 'no_coords');
      final elements = msg.blocks.first.scene!.frames.first.elements;
      expect(elements.length, 2);
      expect(elements[0].x, isNot(equals(elements[1].x)));
      expect(elements[0].action, 'jump');
    });
  });

  group('Characters & Non-Boxy Layouts Render Cleanly', () {
    test('character supports 35+ actions, 25+ roles, and 20+ props', () {
      expect(AnimatedCharacterWidget.availableActions.length, greaterThanOrEqualTo(35));
      expect(AnimatedCharacterWidget.availableRoles.length, greaterThanOrEqualTo(25));
      expect(AnimatedCharacterWidget.availableProps.length, greaterThanOrEqualTo(20));
    });

    testWidgets('renders radial_mindmap, funnel_pyramid, themes, and transitions without errors', (tester) async {
      const jsonStr = '''
      {
        "title": "Demo Orgánico",
        "theme": "space",
        "frames": [
          {
            "id": "m1",
            "theme": "space",
            "transition": "zoom",
            "caption": "Mapa mental orgánico en el espacio.",
            "elements": [
              {
                "type": "radial_mindmap",
                "center": { "label": "Sistema Solar", "color": "morado" },
                "branches": [
                  { "label": "Saturno", "asset": "saturn", "color": "dorado" },
                  { "label": "Cohete", "asset": "rocket", "color": "rojo" },
                  { "label": "Cometa", "asset": "comet", "color": "celeste" }
                ]
              }
            ]
          },
          {
            "id": "m2",
            "theme": "ocean",
            "transition": "slide",
            "caption": "Pirámide escalonada en el océano.",
            "elements": [
              {
                "type": "funnel_pyramid",
                "levels": [
                  { "label": "Superficie", "color": "celeste" },
                  { "label": "Zona Media", "color": "azul" },
                  { "label": "Profundidad", "color": "indigo" }
                ]
              }
            ]
          }
        ]
      }
      ''';
      final msg = AiRichMessage.fromAiJson(jsonStr, id: 'organic_demo');
      final scene = msg.blocks.first.scene!;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: AiCanvasWidget(scene: scene, allowFullscreen: false),
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(AiCanvasWidget), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 500));
    });
  });

  group('ReusableChartToolkit, MathEvaluator & Ultra-Low-Token Deltas', () {
    test('MathExpressionEvaluator safely evaluates real functions', () {
      expect(MathExpressionEvaluator.evaluate('x^2 - 4', 2), closeTo(0.0, 0.001));
      expect(MathExpressionEvaluator.evaluate('2x + 1', 3), closeTo(7.0, 0.001));
      expect(MathExpressionEvaluator.evaluate('y = x² + 3', -2), closeTo(7.0, 0.001));
      expect(MathExpressionEvaluator.evaluate('sin(0)', 0), closeTo(0.0, 0.001));
      expect(MathExpressionEvaluator.evaluate('1/x', 0), isNull);
    });

    test('compiles ultra-compact JSON with incremental edit deltas between frames', () {
      const compactJson = '''
      {
        "t": "Función Cuadrática",
        "th": "notebook",
        "i": "Analicemos y = x² − 4 en 3 pasos.",
        "f": [
          {
            "c": "Parábola base y = x².",
            "eq": "y = x²",
            "tool": "cartesian",
            "fn": "x^2",
            "xRange": [-5, 5],
            "yRange": [-5, 6],
            "ch": "Ana|teacher|f|explain|ruler|¡Mira!"
          },
          {
            "c": "Bajamos 4 unidades.",
            "eq": "y = x² − 4",
            "edit": { "fn": "x^2 - 4", "color": "morado", "shade": true }
          },
          {
            "c": "Marcamos las raíces.",
            "edit": {
              "points": [[-2, 0, "x=-2"], [2, 0, "x=2"]],
              "r": "Raíces: -2 y 2",
              "ch": "Ana|teacher|f|clap|trophy|¡Exacto!"
            }
          }
        ],
        "s": ["Paso 1", "Paso 2"],
        "tip": "El término independiente mueve la curva en Y."
      }
      ''';

      final msg = AiRichMessage.fromAiJson(compactJson, id: 'compact_delta');
      final scene = msg.blocks.firstWhere((b) => b.type == 'canvas').scene!;
      expect(scene.title, 'Función Cuadrática');
      expect(scene.theme, 'notebook');
      expect(scene.frames.length, 3);

      // Frame 2 heredó xRange/yRange/tool de Frame 1 y solo cambió fn/color/shade
      final f2Plot = scene.frames[1].elements.firstWhere((e) => e.type == 'cartesian_plot');
      expect((f2Plot.meta['functions'] as List).first['expr'], 'x^2 - 4');
      expect(f2Plot.meta['xMin'], -5);

      // Frame 3 heredó fn de Frame 2 y añadió points + resultBadge + character clap
      final f3Plot = scene.frames[2].elements.firstWhere((e) => e.type == 'cartesian_plot');
      expect((f3Plot.meta['points'] as List).length, 2);
      expect(scene.frames[2].elements.any((e) => e.isResultBadge && e.label == 'Raíces: -2 y 2'), isTrue);
      expect(scene.frames[2].elements.any((e) => e.type == 'character' && e.action == 'clap'), isTrue);
    });

    test('supports 20+ reusable chart tools and renders all vector chart types', () {
      expect(ReusableChartToolkit.supportedTools.length, greaterThanOrEqualTo(25));
      expect(AnimatedCharacterWidget.availableActions.length, greaterThanOrEqualTo(42));
    });

    testWidgets('renders all new vector chart tools cleanly in AiCanvasWidget', (tester) async {
      const multiChartsJson = '''
      {
        "t": "Suite de Gráficas Vectoriales",
        "f": [
          {"c": "Líneas", "tool": "line_chart", "data": {"Ene": 10, "Feb": 28, "Mar": 42, "Abr": 35}},
          {"c": "Recta", "tool": "number_line", "min": -4, "max": 6, "range": [-1, 4], "openStart": true, "jumps": [[0, 3, "+3"]]},
          {"c": "Radar", "tool": "radar", "data": {"Mate": 90, "Física": 80, "Química": 85, "Lógica": 95}},
          {"c": "Velocímetro", "tool": "gauge", "value": 88, "max": 100, "unit": "%", "label": "Puntaje"},
          {"c": "Dispersión", "tool": "scatter", "points": [[1, 2], [2, 4.1], [3, 5.9], [4, 8.2]]},
          {"c": "Progreso", "tool": "progress", "data": {"Álgebra": 92, "Física": 78, "Historia": 85}},
          {"c": "Dona", "tool": "donut", "data": {"Aprobados": 76, "Resto": 24}, "center": "76%"}
        ]
      }
      ''';
      final msg = AiRichMessage.fromAiJson(multiChartsJson, id: 'charts_suite');
      final scene = msg.blocks.first.scene!;
      expect(scene.frames.length, 7);

      for (int i = 0; i < scene.frames.length; i++) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: AiCanvasWidget(
                  scene: scene,
                  initialFrameIndex: i,
                  allowFullscreen: false,
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(AiCanvasWidget), findsOneWidget);
      }
    });

    testWidgets('handles duplicate element IDs (e.g. multiple radial_mindmap) without Duplicate keys error', (tester) async {
      const duplicateMindmapJson = '''
      {
        "t": "¿Cómo funcionan las Criptomonedas?",
        "f": [
          {
            "c": "Los mineros validan operaciones resolviendo retos matemáticos.",
            "layout": "radial_mindmap",
            "center": {"label": "Blockchain", "asset": "coin"},
            "branches": [
              {"label": "Mineros", "asset": "coin"},
              {"label": "Seguridad", "asset": "shield"}
            ],
            "elements": [
              {
                "type": "radial_mindmap",
                "center": {"label": "Red P2P", "asset": "globe"},
                "branches": [
                  {"label": "Nodos", "asset": "computer"},
                  {"label": "Consenso", "asset": "key"}
                ]
              }
            ]
          }
        ]
      }
      ''';
      final msg = AiRichMessage.fromAiJson(duplicateMindmapJson, id: 'dup_keys_reg');
      final scene = msg.blocks.first.scene!;
      final mindAsset0Count = scene.frames.first.elements
          .where((e) => e.id == 'mind_asset_0')
          .length;
      expect(mindAsset0Count, greaterThan(1));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: AiCanvasWidget(
                scene: scene,
                initialFrameIndex: 0,
                allowFullscreen: false,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull);
      expect(find.byType(AiCanvasWidget), findsOneWidget);
    });

    test('defaults to 1:1 square canvas, deduplicates result badges, and separates table from character strip', () {
      const agesJson = '''
      {
        "t": "Problema de Edades: Método del Aspa",
        "th": "chalkboard",
        "f": [
          {
            "c": "Hallamos k = 10 y multiplicamos por mi proporción presente (4k).",
            "eq": "k = 10 => Yo = 4 × 10 = 40",
            "tool": "table",
            "headers": ["Pasado (-k)", "Presente", "Futuro (+k)"],
            "rows": ["Yo", "Tú"],
            "cells": [["30", "40", "50"], ["20", "30", "40"]],
            "ch": "Robo|default|m|celebrate||¡Resuelto con éxito!",
            "r": "Yo tengo 40 años actualmente",
            "elements": [
              {"type": "badge", "label": "Yo tengo 40 años actualmente", "color": "#10B981"}
            ]
          }
        ]
      }
      ''';
      final msg = AiRichMessage.fromAiJson(agesJson, id: 'ages_1_1_check');
      final scene = msg.blocks.first.scene!;

      // Lienzo 1:1 por defecto
      expect(scene.width, 400.0);
      expect(scene.height, 400.0);

      final elems = scene.frames.first.elements;
      // Solo 1 píldora de resultado (sin duplicado)
      final resultBadges = elems
          .where((e) => e.type == 'badge' && e.label == 'Yo tengo 40 años actualmente')
          .toList();
      expect(resultBadges.length, 1);
      expect(resultBadges.first.isResultBadge, isTrue);

      // La tabla termina estrictamente ENCIMA de Robo y de su globo (CERO solapamiento)
      final table = elems.firstWhere((e) => e.type == 'matrix_table');
      final robo = elems.firstWhere((e) => e.type == 'character');
      final bubble = elems.firstWhere((e) => e.type == 'speech_bubble');
      expect(table.y + table.height, lessThanOrEqualTo(robo.y));
      expect(table.y + table.height, lessThanOrEqualTo(bubble.y));
      expect(bubble.x, greaterThan(robo.x + robo.width));
    });

    testWidgets('renders all 25 new STEM vector tools cleanly on 1:1 canvas', (tester) async {
      expect(ReusableChartToolkit.supportedTools.length, greaterThanOrEqualTo(90));
      const stemSuiteJson = '''
      {
        "t": "Suite Completa STEM 1:1",
        "f": [
          {"c": "Matrices", "tool": "matrix", "rows": [[2, 1], [3, 4]], "op": "×", "b": [[1, 0], [2, 1]], "highlightDiagonal": true},
          {"c": "Despeje", "tool": "equation_steps", "steps": [{"eq": "2x+6=14", "op": "-6"}, {"eq": "2x=8", "op": "÷2"}, {"eq": "x=4", "op": "Fin"}]},
          {"c": "Círculo unitario", "tool": "unit_circle", "angle": 60},
          {"c": "Caja y bigotes", "tool": "box_plot", "min": 10, "q1": 25, "median": 42, "q3": 68, "max": 90},
          {"c": "Histograma", "tool": "histogram", "bins": [{"label": "0-10", "value": 4}, {"label": "10-20", "value": 9}, {"label": "20-30", "value": 6}], "polygon": true},
          {"c": "Árbol", "tool": "probability_tree", "root": "Moneda", "branches": [{"label": "Cara", "prob": "1/2", "children": [{"label": "C", "prob": "1/2"}, {"label": "S", "prob": "1/2"}]}]},
          {"c": "Fracciones", "tool": "fraction_bars", "bars": [{"num": 1, "den": 2, "label": "1/2"}, {"num": 3, "den": 4, "label": "3/4"}]},
          {"c": "Ábaco", "tool": "abacus", "number": 2345},
          {"c": "Reloj", "tool": "clock", "hour": 3, "minute": 20},
          {"c": "DCL", "tool": "free_body", "mass": "5 kg", "incline": 25},
          {"c": "Circuito", "tool": "circuit", "mode": "parallel", "voltage": "12 V", "resistors": ["R1=4Ω", "R2=2Ω"]},
          {"c": "Onda", "tool": "wave", "amplitude": 0.35, "cycles": 2},
          {"c": "Óptica", "tool": "optics", "lens": "converging"},
          {"c": "Proyectil", "tool": "projectile", "v0": "20 m/s", "hMax": "h=10 m", "range": "R=40 m"},
          {"c": "Energía", "tool": "energy_bars", "ec": 40, "ep": 60, "em": 100},
          {"c": "Átomo Bohr", "tool": "atom", "symbol": "Na", "shells": [2, 8, 1]},
          {"c": "Molécula", "tool": "molecule"},
          {"c": "pH", "tool": "ph_scale", "value": 2.5, "substance": "Limón"},
          {"c": "Dilución", "tool": "beaker", "beakers": [{"label": "Inicial", "level": 0.4, "sub": "4M"}, {"label": "Final", "level": 0.8, "sub": "2M"}]},
          {"c": "Punnett", "tool": "punnett", "top": ["A", "a"], "left": ["A", "a"]},
          {"c": "Célula", "tool": "cell", "kind": "vegetal"},
          {"c": "Flujo", "tool": "flowchart"},
          {"c": "FODA", "tool": "swot", "f": ["Rápido"], "o": ["Mercado"], "d": ["Costo"], "a": ["Riesgo"]},
          {"c": "Memoria", "tool": "memory", "values": [4, 7, 12, 19], "pointer": 2},
          {"c": "Método del Aspa", "tool": "aspa", "headers": ["Pasado", "Presente", "Futuro"], "rows": ["Yo", "Tú"], "cells": [["30", "40", "50"], ["20", "30", "40"]], "ch": "Robo|default|m|celebrate||¡Listo!", "r": "Yo tengo 40 años"}
        ]
      }
      ''';
      final msg = AiRichMessage.fromAiJson(stemSuiteJson, id: 'stem_25_suite');
      final scene = msg.blocks.first.scene!;
      expect(scene.frames.length, 25);
      expect(scene.width, 400.0);
      expect(scene.height, 400.0);

      for (int i = 0; i < scene.frames.length; i++) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: AiCanvasWidget(
                  scene: scene,
                  initialFrameIndex: i,
                  allowFullscreen: false,
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 120));
        expect(tester.takeException(), isNull);
        expect(find.byType(AiCanvasWidget), findsOneWidget);
      }
    });

    test('exposes 200+ additional domain vector tools with Spanish aliases', () {
      expect(VectorToolCatalog.count, greaterThanOrEqualTo(200));
      expect(ReusableChartToolkit.totalAvailableTools, greaterThanOrEqualTo(300));
      expect(ReusableChartToolkit.isTool('ley_de_ohm'), isTrue);
      expect(ReusableChartToolkit.isTool('fotosintesis'), isTrue);
      expect(ReusableChartToolkit.isTool('campana_gauss'), isTrue);
      expect(ReusableChartToolkit.isTool('regiones_bolivia'), isTrue);
      expect(ReusableChartToolkit.isTool('espina_pescado'), isTrue);
      expect(ReusableChartToolkit.isTool('compuerta_xor'), isTrue);
    });

    testWidgets('renders all 30 extended vector engines cleanly on 1:1 canvas', (tester) async {
      const extSuiteJson = '''
      {
        "t": "Suite 30 Motores Vectoriales",
        "f": [
          {"c": "Polar", "tool": "polar_rose"},
          {"c": "Vectores", "tool": "vector_addition"},
          {"c": "Conjuntos", "tool": "set_intersection"},
          {"c": "Compuerta", "tool": "logic_xor"},
          {"c": "Verdad", "tool": "truth_table"},
          {"c": "Periódica", "tool": "periodic_compare"},
          {"c": "Reacción", "tool": "photosynthesis"},
          {"c": "Fases", "tool": "heating_curve"},
          {"c": "Polea", "tool": "pulley_fixed"},
          {"c": "Palanca", "tool": "lever_first"},
          {"c": "Órbitas", "tool": "solar_system"},
          {"c": "Capas", "tool": "earth_layers"},
          {"c": "ADN", "tool": "dna_helix"},
          {"c": "Bio", "tool": "heart_circulation"},
          {"c": "Bolivia", "tool": "bolivia_regions"},
          {"c": "Brújula", "tool": "compass_rose"},
          {"c": "Música", "tool": "music_scale"},
          {"c": "Sintaxis", "tool": "syntax_tree"},
          {"c": "Arco", "tool": "story_arc"},
          {"c": "Gramática", "tool": "verb_conjugation"},
          {"c": "Kanban", "tool": "kanban"},
          {"c": "Gantt", "tool": "gantt"},
          {"c": "Grafo", "tool": "weighted_graph"},
          {"c": "Árbol", "tool": "bst_tree"},
          {"c": "Gauss", "tool": "normal_dist"},
          {"c": "Economía", "tool": "supply_demand"},
          {"c": "Dados", "tool": "dice_prob"},
          {"c": "Urna", "tool": "urn_prob"},
          {"c": "Transformación", "tool": "translation_grid"},
          {"c": "Transportador", "tool": "protractor_angle"},
          {"c": "Termómetro", "tool": "thermometer"},
          {"c": "Venn 3", "tool": "venn_3"},
          {"c": "Ishikawa", "tool": "ishikawa"},
          {"c": "KPI", "tool": "kpi"}
        ]
      }
      ''';
      final msg = AiRichMessage.fromAiJson(extSuiteJson, id: 'ext_30_engines');
      final scene = msg.blocks.first.scene!;
      expect(scene.frames.length, 34);

      for (int i = 0; i < scene.frames.length; i++) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: AiCanvasWidget(
                  scene: scene,
                  initialFrameIndex: i,
                  allowFullscreen: false,
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 80));
        expect(tester.takeException(), isNull);
        expect(find.byType(AiCanvasWidget), findsOneWidget);
      }
    });

    testWidgets('Comercial: repara JSON malformado (\\"ch\\" y llave extra) y renderiza row_people + joule_law + energy_bars con data', (tester) async {
      // 1. JSON real roto como el devuelto por flash-lite en Historia de Bolivia
      const brokenBoliviaJson = r'''
      {"t":"Hitos Clave de la Historia de Bolivia","th":"nature","tr":"auto","i":"¡Hola! Repasemos los momentos clave.","f":[
        {"c":"Iniciamos en el periodo colonial.","tool":"bolivia_history","data":{"events":[{"year":"1545","label":"Potosí"},{"year":"1809","label":"Grito Libertario"}]}},\"ch\":\"Robo|tutor|m|explain||La riqueza minera marcó la colonia!\"},
        {"c":"El 6 de agosto de 1825 nace Bolivia.","edit":{"data":{"events":[{"year":"1809","label":"Grito Libertario"},{"year":"1825","label":"República"}]}},\"ch\":\"Robo|tutor|m|point||Bolívar y Sucre fundan la nación!\"},
        {"c":"En 2009 se promulga la nueva CPE.","edit":{"data":{"events":[{"year":"1952","label":"Revolución"},{"year":"2009","label":"Estado Plurinacional"}]}},\"ch\":\"Robo|tutor|m|celebrate||¡Hito fundamental!\",\"r\":\"Resumen: 1825-2009\"}
      ],"eq":"1825: Fundación de Bolivia","s":["Colonia","Independencia","CPE 2009"],"tip":"Memoriza 1825, 1952 y 2009."}
      ''';

      final repairedMsg = AiRichMessage.fromAiJson(brokenBoliviaJson, id: 'broken_bolivia');
      final canvasBlock = repairedMsg.blocks.firstWhere((b) => b.type == 'canvas');
      expect(canvasBlock.scene, isNotNull);
      expect(canvasBlock.scene!.frames.length, 3);

      // 2. La fila de Juan usando tool: row_people con progresión visual real
      const rowPeopleJson = '''
      {
        "t": "La Fila de Juan",
        "th": "notebook",
        "i": "Resolvamos la fila paso a paso.",
        "f": [
          {"c": "Juan está en una fila de 7 personas.", "tool": "row_people", "count": 7, "highlightIndex": 3, "highlightLabel": "Juan"},
          {"c": "Contamos 3 desde el frente.", "edit": {"frontCount": 3, "frontLabel": "3 desde el frente"}},
          {"c": "Y 5 desde atrás; restamos 1.", "edit": {"backCount": 5, "backLabel": "5 desde atrás", "r": "Total = 3 + 5 - 1 = 7"}}
        ]
      }
      ''';
      final rowMsg = AiRichMessage.fromAiJson(rowPeopleJson, id: 'row_people_test');
      final rowScene = rowMsg.blocks.firstWhere((b) => b.type == 'canvas').scene!;
      expect(rowScene.frames.length, 3);
      // Debe expandir a múltiples personajes SVG (no una recta numérica)
      expect(rowScene.frames.first.elements.where((e) => e.type == 'character').length, 7);

      // 3. Ley de Joule cambiando de tool por escena y usando energy_bars con data propio
      const jouleJson = '''
      {
        "t": "Ley de Joule",
        "th": "blueprint",
        "i": "Cómo la corriente genera calor.",
        "f": [
          {"c": "La corriente atraviesa una resistencia.", "tool": "joule_law", "voltage": "12 V", "current": "I = 2 A", "resistors": ["R = 3 Ω"]},
          {"c": "Al duplicar I, el calor se cuadruplica.", "tool": "energy_bars", "data": {"I=1A": 10, "I=2A": 40, "I=3A": 90}, "unit": "J"},
          {"c": "Aplicaciones térmicas diarias.", "tool": "heat_transfer", "r": "Q = I²Rt"}
        ]
      }
      ''';
      final jouleMsg = AiRichMessage.fromAiJson(jouleJson, id: 'joule_test');
      final jouleScene = jouleMsg.blocks.firstWhere((b) => b.type == 'canvas').scene!;
      expect(jouleScene.frames.length, 3);

      // Renderiza todas las escenas sin excepciones
      for (final scene in [canvasBlock.scene!, rowScene, jouleScene]) {
        for (int i = 0; i < scene.frames.length; i++) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: AiCanvasWidget(
                    scene: scene,
                    initialFrameIndex: i,
                    allowFullscreen: false,
                  ),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 60));
          expect(tester.takeException(), isNull);
        }
      }
    });

    testWidgets('composable draw tool, tool+draw overlay, combine, non-blank fallbacks, and token usage footer', (tester) async {
      // 1. Dibujo libre (`tool: "draw"`) + superposición (`draw: [...]`) + combinación (`combine`)
      const drawAndCombineJson = '''
      {
        "t": "Geometría y Funciones",
        "th": "notebook",
        "i": "Dibujamos figuras geométricas exactas y combinamos herramientas.",
        "f": [
          {
            "c": "Cuadrado de lado L con círculo inscrito y triángulo rectángulo 90°.",
            "eq": "d = L",
            "tool": "draw",
            "shapes": [
              {"shape": "square", "x": 30, "y": 50, "w": 36, "color": "#2563EB", "bottomLabel": "L", "leftLabel": "L"},
              {"shape": "circle", "x": 30, "y": 50, "r": 18, "color": "#10B981", "label": "d = L"},
              {"shape": "right_triangle", "x": 74, "y": 52, "w": 32, "h": 32, "color": "#7C3AED", "bottomLabel": "a", "leftLabel": "b", "hypotenuseLabel": "c"}
            ],
            "ch": "Robo|tutor|m|explain||¡Figuras dibujadas!"
          },
          {
            "c": "Combinamos plano cartesiano con anotación de dibujo libre encima.",
            "tool": "cartesian",
            "fn": "x^2 - 4",
            "points": [[-2, 0], [2, 0]],
            "draw": [
              {"shape": "arrow", "x": 20, "y": 25, "x2": 50, "y2": 65, "color": "#EF4444", "label": "Vértice"},
              {"shape": "badge", "x": 78, "y": 22, "color": "#10B981", "label": "x = ±2"}
            ],
            "ch": "Robo|tutor|m|point||¡Anotación encima!"
          },
          {
            "c": "Combinamos dos herramientas en la misma escena.",
            "tool": "bar_chart",
            "data": {"A": 20, "B": 50},
            "combine": {
              "tool": "equation_steps",
              "steps": [{"eq": "Total = 70", "op": "Sumar"}]
            },
            "r": "Total: 70",
            "ch": "Robo|tutor|m|celebrate||¡Combinado!"
          }
        ]
      }
      ''';

      const usage = AiTokenUsage(
        promptTokens: 610,
        outputTokens: 320,
        totalTokens: 930,
        model: 'gemini-3.5-flash-lite',
      );
      final drawMsg = AiRichMessage.fromAiJson(
        drawAndCombineJson,
        id: 'draw_combine_test',
        tokenUsage: usage,
      );
      expect(drawMsg.tokenUsage?.totalTokens, 930);
      final drawScene = drawMsg.blocks.firstWhere((b) => b.type == 'canvas').scene!;
      expect(drawScene.frames.length, 3);
      // Frame 0 tiene cuadrado, círculo y triángulo rectángulo
      final f0Types = drawScene.frames[0].elements.map((e) => e.type).toSet();
      expect(f0Types, containsAll(['rect', 'circle', 'right_triangle']));
      // Frame 1 tiene cartesian_plot + flecha superpuesta de `draw`
      final f1Types = drawScene.frames[1].elements.map((e) => e.type).toSet();
      expect(f1Types, containsAll(['cartesian_plot', 'arrow']));
      // Frame 2 combina bar_chart + equation_steps
      final f2Types = drawScene.frames[2].elements.map((e) => e.type).toSet();
      expect(f2Types, contains('equation_steps'));

      // 2. Red de seguridad anti-escenas-en-blanco: `geometry` sin `shapes` y `tool` desconocido
      const nonBlankJson = '''
      {
        "t": "Pruebas Anti-Blanco",
        "f": [
          {"c": "Geometría sin shapes explícitos.", "eq": "d = L", "tool": "geometry", "ch": "Robo|tutor|m|explain||¡Mira!"},
          {"c": "Herramienta inventada por la IA.", "tool": "herramienta_inventada_xyz", "ch": "Robo|tutor|m|point||¡Nunca vacío!"},
          {"c": "Escena sin tool ni edit.", "ch": "Robo|tutor|m|celebrate||¡Con tarjeta!", "r": "Completado"}
        ]
      }
      ''';
      final nonBlankMsg = AiRichMessage.fromAiJson(nonBlankJson, id: 'non_blank');
      final nonBlankScene = nonBlankMsg.blocks.firstWhere((b) => b.type == 'canvas').scene!;
      for (final frame in nonBlankScene.frames) {
        final nonCharElements = frame.elements
            .where((e) => e.type != 'character' && e.type != 'speech_bubble')
            .toList();
        expect(nonCharElements, isNotEmpty, reason: 'Frame "${frame.caption}" no debe quedar en blanco');
      }

      // 3. Deduplicación de llaves en `row_people`
      const dupBracketJson = '''
      {
        "t": "Fila de Juan",
        "f": [
          {
            "c": "Conteo completo.",
            "tool": "row_people",
            "count": 7,
            "highlightIndex": 3,
            "highlightLabel": "Juan",
            "frontCount": 3,
            "frontLabel": "3 desde el frente",
            "backCount": 5,
            "backLabel": "5 desde atrás",
            "ch": "Robo|tutor|m|celebrate||¡Listo!"
          }
        ]
      }
      ''';
      final dupMsg = AiRichMessage.fromAiJson(dupBracketJson, id: 'dup_brackets');
      final dupFrame = dupMsg.blocks.firstWhere((b) => b.type == 'canvas').scene!.frames.first;
      final brackets = dupFrame.elements.where((e) => e.type == 'bracket').toList();
      expect(brackets.length, 2);

      // 4. Renderiza AiRichMessageView y verifica la píldora de tokens al pie
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: AiRichMessageView(message: drawMsg),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.takeException(), isNull);
      expect(find.textContaining('930 tokens'), findsOneWidget);
      expect(find.textContaining('In: 610'), findsOneWidget);
      expect(find.textContaining('Out: 320'), findsOneWidget);
    });
  });
}
