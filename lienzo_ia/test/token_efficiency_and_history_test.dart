import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lienzo_ia/lienzo_ia.dart';
import 'package:lienzo_ia/canvas_engine/library/reusable_chart_toolkit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Token efficiency & adaptive prompt classification', () {
    test('classifies simple greetings as QueryComplexity.greeting', () {
      for (final msg in const [
        'hola',
        'Hola!',
        'buenas tardes',
        'gracias',
        'cómo te llamas?',
        'hola kai',
      ]) {
        expect(
          AiChatService.classifyPromptComplexity(msg, useCanvas: false),
          QueryComplexity.greeting,
          reason: 'Expected "$msg" to be classified as greeting',
        );
      }
      expect(
        AiChatService.classifyPromptComplexity(
          'Explícame paso a paso la 2da Ley de Newton',
          useCanvas: false,
        ),
        QueryComplexity.standardPlain,
      );
    });

    test('greeting proxy call uses <=96 maxOutputTokens, 0 memory, and ultra-short prompt', () async {
      AiProxyRequest? captured;
      final service = AiChatService();
      final config = AiConfig(
        provider: AiProvider.proxy,
        model: 'gemini-3.5-flash-lite',
        customTransport: (req) async {
          captured = req;
          return const AiProxyResponse(
            text: '¡Hola! Soy KAI, ¿en qué te ayudo hoy?',
            modelUsed: 'gemini-3.5-flash-lite',
          );
        },
      );

      final history = <AiRichMessage>[
        AiRichMessage.user('Pregunta previa de física', id: 'u1'),
        AiRichMessage.plainAssistant(
          'Respuesta previa larga de física',
          id: 'a1',
        ),
      ];

      final res = await service.sendMessage(
        'hola',
        config: config,
        specialty: EsfmSpecialty.fisica,
        history: history,
      );

      expect(res.plainText, contains('KAI'));
      expect(captured, isNotNull);
      expect(captured!.isCanvas, isFalse);
      expect(captured!.maxOutputTokens, AiChatService.greetingMaxOutputTokens);
      expect(captured!.memoryWindow, isEmpty);
      expect(captured!.systemInstruction.length, lessThan(280));
    });
  });

  group('Demo-grade automatic color & badge enrichment', () {
    test('auto-assigns vibrant colors, step topBadge, and final resultBadge for minimal JSON', () {
      final frames = ReusableChartToolkit.resolveEditableFrames([
        {
          'c': 'Paso 1: analizamos los datos.',
          'tool': 'grammar_cards',
          'cards': [
            {'title': 'Dato A', 'body': 'Valor 1'},
            {'title': 'Dato B', 'body': 'Valor 2'},
          ],
        },
        {
          'c': 'Paso 2: comparamos resultados.',
          'eq': 'F = 12 N',
          'tool': 'bar_chart',
          'bars': [
            {'label': 'Antes', 'value': 6},
            {'label': 'Después', 'value': 12},
          ],
        },
      ]);

      expect(frames.length, 2);
      final firstElem = (frames[0]['elements'] as List).first as Map<String, dynamic>;
      expect(firstElem['topBadge'], 'Paso 1 de 2');

      final secondElem = (frames[1]['elements'] as List).first as Map<String, dynamic>;
      expect(secondElem['resultBadge'], 'F = 12 N');
    });
  });

  group('KAI Chat UI: Historial con energía, materias auto-ocultables y menú +', () {
    testWidgets(
      'Barra de porcentaje solo visible en Historial, materias ocultas por defecto y botón + despliega/oculta modos',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final usedPct = ValueNotifier<double>(35.0);
        addTearDown(usedPct.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: ChatTutorScreen(
              title: 'KAI · Kamui IA',
              showBackButton: true,
              canUseCanvas: true,
              canUseAdvancedModel: true,
              canSaveChatHistory: true,
              usedPercentListenable: usedPct,
              initialConfig: AiConfig(
                provider: AiProvider.proxy,
                customTransport: (_) async => const AiProxyResponse(
                  text: 'Respuesta de prueba.',
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));

        // 1. Barra de porcentaje NO debe estar en el cuerpo principal del chat
        expect(find.byKey(const ValueKey('energy_quota_pill')), findsNothing);

        // 2. Barra de materias NO debe permanecer fija arriba por defecto
        expect(find.byKey(const ValueKey('auto_hide_specialty_bar')), findsNothing);

        // Al tocar el selector de materia en el AppBar se abre, y al elegir una se auto-oculta
        await tester.tap(find.byKey(const ValueKey('specialty_selector_trigger')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('auto_hide_specialty_bar')), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('specialty_chip_fisica')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('auto_hide_specialty_bar')), findsNothing);

        // 3. Mensajes sugeridos ("Explícame paso a paso", "Dame un truco...") viven en la parte inferior
        expect(
          find.byKey(const ValueKey('bottom_quick_suggestions_bar')),
          findsOneWidget,
        );
        expect(find.text('Explícame paso a paso'), findsOneWidget);

        // 4. Explicación y Rápido están ocultos hasta pulsar el botón '+'
        expect(find.byKey(const ValueKey('canvas_mode_toggle')), findsNothing);
        expect(find.byKey(const ValueKey('model_quality_toggle')), findsNothing);

        await tester.tap(find.byKey(const ValueKey('composer_plus_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('canvas_mode_toggle')), findsOneWidget);
        expect(find.byKey(const ValueKey('model_quality_toggle')), findsOneWidget);

        // Al elegir una opción, las opciones se ocultan automáticamente
        await tester.tap(find.byKey(const ValueKey('canvas_mode_toggle')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('canvas_mode_toggle')), findsNothing);

        // 5. Al abrir el Historial aparece la barra de porcentaje de energía
        await tester.tap(find.byKey(const ValueKey('history_menu_leading_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('energy_quota_pill')), findsOneWidget);
        expect(find.text('65% energía disponible'), findsOneWidget);
      },
    );

    test('Normaliza cualquier personaje legado Robo/Robo-Bot a KAI en todas las escenas', () {
      final msg = AiRichMessage.fromAiJson(
        '{"t":"Prueba","th":"notebook","f":[{"c":"Escena 1","tool":"equation_steps","steps":[{"eq":"2+2=4","op":"Sumar"}],"ch":"Robo|tutor|m|explain||¡Hola desde Robo-Bot!","r":"4"}]}',
        id: 'test_no_robo',
      );
      expect(msg.hasCanvas, isTrue);
      final canvasBlock = msg.blocks.firstWhere((b) => b.type == 'canvas');
      final chars = canvasBlock.scene!.frames.first.elements
          .where((e) => e.type == 'character')
          .toList();
      expect(chars, isNotEmpty);
      expect(chars.first.label, equals('KAI'));
      final bubbles = canvasBlock.scene!.frames.first.elements
          .where((e) => e.type == 'speech_bubble')
          .toList();
      expect(bubbles.first.label, isNot(contains('Robo')));
      expect(bubbles.first.label, contains('KAI'));
    });
  });
}
