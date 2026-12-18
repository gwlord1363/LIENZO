import 'package:flutter_test/flutter_test.dart';
import 'package:lienzo_ia/canvas_engine/layouts/universal_layout_engine.dart';
import 'package:lienzo_ia/canvas_engine/models/ai_response_model.dart';
import 'package:lienzo_ia/canvas_engine/registry/svg_asset_registry.dart';
import 'package:lienzo_ia/canvas_engine/services/canvas_sfx_service.dart';
import 'package:lienzo_ia/canvas_engine/services/user_avatar_preference_service.dart';
import 'package:lienzo_ia/canvas_engine/utils/collision_resolver.dart';
import 'package:lienzo_ia/canvas_engine/widgets/ai_canvas_widget.dart';
import 'package:lienzo_ia/canvas_engine/widgets/animated_character_widget.dart';
import 'package:lienzo_ia/core/services/ai_chat_service.dart';
import 'package:flutter/material.dart';

void main() {
  group('UniversalLayoutEngine - 6 Familias de Layouts', () {
    test('Familia A (geometry_scene): anida figuras, desplaza etiqueta del contenedor y soporta right_triangle 90°', () {
      final elements = UniversalLayoutEngine.expand(
        {
          'type': 'geometry_scene',
          'shapes': [
            {
              'type': 'square',
              'bottomLabel': '6 cm',
              'centerLabel': 'Cuadrado',
              'shadedRegion': 'all',
              'nested': {
                'type': 'circle',
                'radiusLabel': 'r = 3',
                'centerLabel': 'Círculo',
              },
            },
            {
              'type': 'right_triangle',
              'rightAngleCorner': 'bl',
              'bottomLabel': '3 cm',
              'leftLabel': '4 cm',
              'hypotenuseLabel': '5 cm',
            },
            {
              'type': 'angle_arc',
              'x': 0.5,
              'y': 0.5,
              'startAngle': 0,
              'sweepAngle': 90,
              'label': '90°',
            },
          ],
          'resultBadge': 'A = 7,74 cm²',
        },
        canvasWidth: 400,
        canvasHeight: 230,
      );

      final rect = elements.firstWhere((e) => e.type == 'rect');
      // Al tener una figura anidada, el centro del cuadrado queda libre y su etiqueta pasa a badge exterior
      expect(rect.label, isNull);
      expect(
        elements.any((e) => e.type == 'badge' && e.label == 'Cuadrado'),
        isTrue,
      );
      expect(elements.any((e) => e.type == 'circle' && e.label == 'Círculo'), isTrue);
      expect(elements.any((e) => e.type == 'right_triangle'), isTrue);
      expect(elements.any((e) => e.type == 'angle_arc'), isTrue);
      expect(elements.any((e) => e.isResultBadge && e.label == 'A = 7,74 cm²'), isTrue);
    });

    test('Familia B (quantitative_scene): soporta barras con transferencia, balanza, fracción, pie y matriz', () {
      final bars = UniversalLayoutEngine.expand(
        {
          'type': 'quantitative_scene',
          'mode': 'comparison_bars',
          'bars': [
            {'label': 'Ana', 'value': 30},
            {'label': 'Luis', 'value': 18},
          ],
          'transfers': [
            {'from': 0, 'to': 1, 'label': '+6 / -6'},
          ],
        },
        canvasWidth: 400,
        canvasHeight: 230,
      );
      expect(bars.where((e) => e.type == 'rect').length, 2);
      expect(bars.any((e) => e.type == 'curved_arrow' && e.label == '+6 / -6'), isTrue);

      final balance = UniversalLayoutEngine.expand(
        {
          'type': 'quantitative_scene',
          'mode': 'equation_balance',
          'leftLabel': '2x + 4',
          'rightLabel': '14',
        },
        canvasWidth: 400,
        canvasHeight: 230,
      );
      expect(balance.any((e) => e.type == 'balance_scale'), isTrue);

      final grid = UniversalLayoutEngine.expand(
        {
          'type': 'quantitative_scene',
          'mode': 'fraction_grid',
          'gridRows': 2,
          'gridCols': 5,
          'filled': 4,
        },
        canvasWidth: 400,
        canvasHeight: 230,
      );
      expect(grid.any((e) => e.type == 'fraction_grid'), isTrue);

      final pie = UniversalLayoutEngine.expand(
        {
          'type': 'quantitative_scene',
          'mode': 'pie_chart',
          'slices': [
            {'label': 'Sí', 'value': 70},
            {'label': 'No', 'value': 30},
          ],
        },
        canvasWidth: 400,
        canvasHeight: 230,
      );
      expect(pie.any((e) => e.type == 'pie_chart'), isTrue);

      final matrix = UniversalLayoutEngine.expand(
        {
          'type': 'quantitative_scene',
          'mode': 'matrix_table',
          'headers': ['Docente', 'Médico'],
          'rows': ['Ana', 'Beto'],
          'cells': [
            ['✓', '✗'],
            ['✗', '✓'],
          ],
        },
        canvasWidth: 400,
        canvasHeight: 230,
      );
      expect(matrix.any((e) => e.type == 'matrix_table'), isTrue);
    });

    test('Familia C (logic_set_scene): calcula N asientos equidistantes por trigonometría y Venn con opacidad 0.82', () {
      final circular = UniversalLayoutEngine.expand(
        {
          'type': 'logic_set_scene',
          'mode': 'circular_table',
          'seats': ['Ana', 'Beto', 'Carla', 'Diego', 'Elena', 'Félix'],
          'relations': [
            {'from': 'Ana', 'to': 'Diego', 'label': 'frente a', 'type': 'opposite'},
            {'from': 'Ana', 'to': 'Beto', 'label': 'derecha de', 'type': 'adjacent'},
          ],
        },
        canvasWidth: 400,
        canvasHeight: 230,
      );
      final seatChars = circular
          .where((e) => e.type == 'character' && (e.id ?? '').startsWith('seat_'))
          .toList();
      expect(seatChars.length, 6);

      // Verifica equidistancia del centro de cada personaje al centro de la mesa
      final table = circular.firstWhere((e) => e.id == 'circular_table_center');
      final firstCenter = Offset(
        seatChars[0].x + seatChars[0].width / 2,
        seatChars[0].y + seatChars[0].height / 2,
      );
      final firstDist = (firstCenter - Offset(table.x, table.y)).distance;
      for (final s in seatChars) {
        final center = Offset(s.x + s.width / 2, s.y + s.height / 2);
        final d = (center - Offset(table.x, table.y)).distance;
        expect((d - firstDist).abs(), lessThan(0.5));
      }
      expect(circular.any((e) => e.type == 'arrow' && e.label == 'frente a'), isTrue);
      expect(circular.any((e) => e.type == 'curved_arrow' && e.label == 'derecha de'), isTrue);

      // Fila lineal expande grupos ("5 personas", "Juan", "3 personas") en personajes reales
      final linExpanded = UniversalLayoutEngine.expand(
        {
          'type': 'logic_set_scene',
          'mode': 'linear_sequence',
          'items': [
            {'label': '5 personas'},
            {'label': 'Juan', 'highlighted': true},
            {'label': '3 personas'},
          ],
          'topBrackets': [
            {'from': 0, 'to': 1, 'label': 'Delante'},
          ],
          'bottomBrackets': [
            {'from': 1, 'to': 2, 'label': 'Detrás'},
          ],
        },
        canvasWidth: 400,
        canvasHeight: 230,
      );
      final rowChars = linExpanded.where((e) => e.type == 'character').toList();
      expect(rowChars.length, 9);
      expect(rowChars[5].label, 'Juan');
      expect(rowChars[5].highlighted, isTrue);
      expect(rowChars[5].badge, '6');
      expect(linExpanded.where((e) => e.type == 'bracket').length, 2);

      // Venn 3 conjuntos
      final venn3 = UniversalLayoutEngine.expand(
        {
          'type': 'logic_set_scene',
          'mode': 'venn_diagram',
          'universe': 'U = 60',
          'outsideValue': '4',
          'sets': [
            {'label': 'A', 'onlyValue': '10'},
            {'label': 'B', 'onlyValue': '12'},
            {'label': 'C', 'onlyValue': '14'},
          ],
          'intersections': {'ab': '5', 'ac': '6', 'bc': '4', 'abc': '5'},
        },
        canvasWidth: 400,
        canvasHeight: 230,
      );
      final vennCircles = venn3.where((e) => e.type == 'venn_circle').toList();
      expect(vennCircles.length, 3);
      for (final vc in vennCircles) {
        expect(vc.opacity, closeTo(0.82, 0.001));
      }
    });

    test('Familia D (track_timeline_scene): soporta pista graduada y líneas de tiempo de 1 y 2 filas', () {
      final track = UniversalLayoutEngine.expand(
        {
          'type': 'track_timeline_scene',
          'mode': 'track',
          'min': 0,
          'max': 100,
          'unit': 'm',
          'nodes': [
            {'label': 'A', 'pos': 0.1, 'direction': 'right', 'velocityLabel': '10 m/s'},
            {'label': 'B', 'pos': 0.9, 'direction': 'left', 'velocityLabel': '15 m/s'},
          ],
          'meetPos': 0.4,
          'meetLabel': 't = 4 s',
        },
        canvasWidth: 400,
        canvasHeight: 230,
      );
      expect(track.any((e) => e.type == 'track_axis'), isTrue);
      expect(track.where((e) => e.type == 'arrow').length, 2);

      // Timeline 2 filas (6 eventos)
      final tl2 = UniversalLayoutEngine.expand(
        {
          'type': 'track_timeline_scene',
          'mode': 'timeline',
          'events': [
            {'year': '1809', 'title': 'Grito'},
            {'year': '1825', 'title': 'Independencia'},
            {'year': '1879', 'title': 'Pacífico'},
            {'year': '1932', 'title': 'Chaco'},
            {'year': '1952', 'title': 'Revolución'},
            {'year': '2009', 'title': 'Nueva CPE'},
          ],
        },
        canvasWidth: 400,
        canvasHeight: 230,
      );
      final cards = tl2.where((e) => e.type == 'card').toList();
      expect(cards.length, 6);
      // Las 2 filas tienen distinta coordenada Y
      final uniqueYs = cards.map((c) => c.y.round()).toSet();
      expect(uniqueYs.length, 2);
    });

    test('Familia E (conceptual_scene) y Familia F (free_grid_scene)', () {
      final hier = UniversalLayoutEngine.expand(
        {
          'type': 'conceptual_scene',
          'mode': 'hierarchy_map',
          'characters': [
            {'role': 'teacher', 'gender': 'female', 'label': 'Maestra'},
          ],
          'root': {'title': 'Ley 070', 'asset': 'school'},
          'children': [
            {'title': 'Descolonizadora', 'asset': 'star'},
            {'title': 'Intracultural', 'asset': 'globe'},
            {'title': 'Productiva', 'asset': 'tree'},
          ],
        },
        canvasWidth: 400,
        canvasHeight: 230,
      );
      expect(hier.where((e) => e.type == 'card').length, 4);
      expect(hier.where((e) => e.type == 'character').length, 1);
      expect(hier.where((e) => e.type == 'svg').length, 4);

      final grid = UniversalLayoutEngine.expand(
        {
          'type': 'free_grid_scene',
          'items': [
            {'type': 'card', 'gx': 1, 'gy': 1, 'gw': 4, 'gh': 3, 'label': 'Concepto A'},
            {'type': 'arrow', 'gx': 5, 'gy': 2.5, 'gx2': 7, 'gy2': 2.5, 'label': 'Produce'},
            {'type': 'card', 'gx': 7, 'gy': 1, 'gw': 4, 'gh': 3, 'label': 'Concepto B'},
          ],
        },
        canvasWidth: 400,
        canvasHeight: 230,
      );
      expect(grid.where((e) => e.type == 'card').length, 2);
      expect(grid.any((e) => e.type == 'arrow'), isTrue);
    });
  });

  group('CollisionResolver y CanvasSfxService', () {
    test('CollisionResolver separa etiquetas superpuestas dentro de los límites sin partir palabras', () {
      final overlapping = [
        Rect.fromCenter(center: const Offset(200, 115), width: 80, height: 22),
        Rect.fromCenter(center: const Offset(200, 115), width: 80, height: 22),
        Rect.fromCenter(center: const Offset(200, 115), width: 80, height: 22),
      ];
      final resolved = CollisionResolver.resolveBatch(
        overlapping,
        bounds: const Size(400, 230),
        padding: 3.0,
      );

      expect(resolved.length, 3);
      for (int i = 0; i < resolved.length; i++) {
        expect(resolved[i].left, greaterThanOrEqualTo(5.5));
        expect(resolved[i].right, lessThanOrEqualTo(394.5));
        for (int j = i + 1; j < resolved.length; j++) {
          expect(resolved[i].overlaps(resolved[j]), isFalse);
        }
      }

      final fitted = CollisionResolver.fitText(
        'Descolonizadora',
        color: const Color(0xFF0F172A),
        maxWidth: 72,
        maxHeight: 24,
        preferredFontSize: 13,
      );
      expect(fitted, isNotNull);
      expect(fitted!.size.width, lessThanOrEqualTo(72.5));
      expect(fitted.painter.didExceedMaxLines, isFalse);
    });

    test('CanvasSfxService alterna estado mute y dispara sonidos de forma segura', () {
      final sfx = CanvasSfxService.instance;
      sfx.setEnabled(true);
      expect(sfx.enabled, isTrue);
      sfx.playPop();
      sfx.playWhoosh();
      sfx.playChime();

      sfx.toggle();
      expect(sfx.enabled, isFalse);
      sfx.playPop();
      sfx.setEnabled(true);
    });
  });

  testWidgets('AiCanvasWidget muestra controles minimalistas y abre pantalla completa al agrandar', (
    WidgetTester tester,
  ) async {
    final scene = CanvasScene.fromJson({
      'title': 'Geometría ESFM',
      'width': 400,
      'height': 230,
      'autoPlay': false,
      'frames': [
        {
          'id': 'f1',
          'caption': 'Calculamos el área sombreada restando el círculo.',
          'formula': 'A = 36 − 9π',
          'elements': [
            {
              'type': 'geometry_scene',
              'shapes': [
                {
                  'type': 'square',
                  'bottomLabel': '6 cm',
                  'nested': {'type': 'circle', 'radiusLabel': 'r = 3'},
                },
              ],
              'resultBadge': 'A ≈ 7,74 cm²',
            },
          ],
        },
      ],
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: AiCanvasWidget(
              scene: scene,
              questionSummary: 'Halla el área sombreada de un cuadrado de lado 6 cm.',
              examTip: 'Usa 0,215 × L² para resolverlo en 3 segundos.',
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    // Controles eliminados del lienzo (9:16, Tarjetas, Agrandar texto, Voz, SFX, CC, 1x)
    expect(find.text('9:16'), findsNothing);
    expect(find.text('Tarjetas'), findsNothing);
    expect(find.text('Agrandar'), findsNothing);
    expect(find.text('SFX'), findsNothing);
    expect(find.text('CC'), findsNothing);
    expect(find.text('Voz'), findsNothing);

    // Controles mínimos visibles: Reproducir y botón icono-only de agrandar
    expect(find.text('Reproducir'), findsOneWidget);
    expect(find.byKey(const ValueKey('canvas_expand_button')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('canvas_expand_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byKey(const ValueKey('fullscreen_presentation_page')), findsOneWidget);
    expect(
      find.text('Usa 0,215 × L² para resolverlo en 3 segundos.'),
      findsOneWidget,
    );

    // Cerrar pantalla completa y desmontar limpiamente
    Navigator.of(tester.element(find.byKey(const ValueKey('fullscreen_presentation_page')))).pop();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  group('Diversidad de personajes y UserAvatarPreferenceService', () {
    test('Resuelve avatar del usuario en protagonistas e infiere género por contexto', () async {
      final prefs = UserAvatarPreferenceService.instance;
      await prefs.setAvatarGender('robot');
      expect(prefs.resolveGender(label: 'Tú'), 'robot');
      expect(prefs.resolveGender(label: 'Estudiante'), 'robot');
      expect(prefs.resolveGender(label: 'Postulante'), 'robot');

      await prefs.setAvatarGender('female');
      expect(prefs.resolveGender(label: 'Estudiante'), 'female');

      // Respeto por nombres y roles del enunciado
      expect(prefs.resolveGender(label: 'Ana'), 'female');
      expect(prefs.resolveGender(label: 'La maestra'), 'female');
      expect(prefs.resolveGender(label: 'Beto'), 'male');

      // Alternancia automática en escenas genéricas sin género explícito
      expect(prefs.resolveGender(label: 'Persona 1', fallbackIndex: 0), 'female');
      expect(prefs.resolveGender(label: 'Persona 2', fallbackIndex: 1), 'male');
    });

    testWidgets('AnimatedCharacterWidget renderiza variantes female, male y robot', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                SizedBox(
                  width: 60,
                  height: 90,
                  child: AnimatedCharacterWidget(
                    phase: 0.25,
                    gender: 'female',
                    hairStyle: 'ponytail',
                    accentColor: Color(0xFF7C3AED),
                  ),
                ),
                SizedBox(
                  width: 60,
                  height: 90,
                  child: AnimatedCharacterWidget(
                    phase: 0.50,
                    gender: 'male',
                    hairStyle: 'short',
                    accentColor: Color(0xFF2563EB),
                  ),
                ),
                SizedBox(
                  width: 60,
                  height: 90,
                  child: AnimatedCharacterWidget(
                    phase: 0.75,
                    gender: 'robot',
                    accentColor: Color(0xFF0EA5E9),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(AnimatedCharacterWidget), findsNWidgets(3));
    });

    test('Catálogo SVG ampliado (50+ recursos), alias en español, modelo Gemini 3.5 Flash Lite y demos de 5 escenas', () {
      expect(SvgAssetRegistry.availableAssets.length, greaterThanOrEqualTo(50));
      for (final asset in SvgAssetRegistry.availableAssets) {
        final svg = SvgAssetRegistry.getSvgString(asset, primaryColor: const Color(0xFF2563EB));
        expect(svg, isNotNull);
        expect(svg!.contains('<svg'), isTrue);
      }
      // Alias en español
      final flaskEs = SvgAssetRegistry.getSvgString('matraz', primaryColor: const Color(0xFF2563EB));
      final flaskEn = SvgAssetRegistry.getSvgString('flask', primaryColor: const Color(0xFF2563EB));
      expect(flaskEs, flaskEn);

      // Modelo por defecto
      expect(AiConfig.defaultGeminiModel, 'gemini-3.5-flash-lite');

      // Demos en vivo de 5 escenas
      final service = AiChatService();
      final chemDemo = service.buildShowcaseMessage('Química: dilución en laboratorio');
      final chemScene = chemDemo.blocks.firstWhere((b) => b.scene != null).scene!;
      expect(chemScene.frames.length, 5);

      final histDemo = service.buildShowcaseMessage('Historia de Bolivia: hitos clave');
      final histScene = histDemo.blocks.firstWhere((b) => b.scene != null).scene!;
      expect(histScene.frames.length, 5);
    });
  });
}
