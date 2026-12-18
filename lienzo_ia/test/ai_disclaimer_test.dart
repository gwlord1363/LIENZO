import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lienzo_ia/lienzo_ia.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const disclaimerText =
      'La IA puede cometer errores. Verifica la información importante.';

  group('AI Disclaimer count logic', () {
    test('counts only assistant messages and triggers strictly at 8, 16, 24', () {
      final messages = <AiRichMessage>[];
      for (int k = 1; k <= 24; k++) {
        messages.add(AiRichMessage.user('Pregunta $k', id: 'u_$k'));
        messages.add(
          AiRichMessage.plainAssistant('Respuesta $k', id: 'a_$k'),
        );
      }

      for (int i = 0; i < messages.length; i++) {
        final msg = messages[i];
        final isEighthAssistant =
            !msg.isUser && ((i + 1) ~/ 2) % 8 == 0; // a_8, a_16, a_24
        expect(
          ChatTutorScreen.shouldShowAiDisclaimerAt(
            messages: messages,
            index: i,
          ),
          isEighthAssistant,
          reason: 'Unexpected disclaimer result at index $i (${msg.id})',
        );
      }
    });

    test('suppresses disclaimer on last assistant message while generating/streaming', () {
      final messages = <AiRichMessage>[
        for (int k = 1; k <= 8; k++) ...[
          AiRichMessage.user('Pregunta $k', id: 'u_$k'),
          AiRichMessage.plainAssistant('Respuesta $k', id: 'a_$k'),
        ],
      ];

      final lastIdx = messages.length - 1;
      expect(
        ChatTutorScreen.shouldShowAiDisclaimerAt(
          messages: messages,
          index: lastIdx,
          isGenerating: true,
        ),
        isFalse,
      );
      expect(
        ChatTutorScreen.shouldShowAiDisclaimerAt(
          messages: messages,
          index: lastIdx,
          isGenerating: false,
        ),
        isTrue,
      );
    });
  });

  group('AI Disclaimer in ChatTutorScreen UI', () {
    testWidgets(
      'renders disclaimer on historical 8th/16th assistant messages with exact serif styling and never stores it in history',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        await ChatHistoryService.instance.loadSessions(forceRefresh: true);

        final messages = <AiRichMessage>[];
        for (int k = 1; k <= 16; k++) {
          messages.add(AiRichMessage.user('Pregunta $k', id: 'hist_u_$k'));
          messages.add(
            AiRichMessage.plainAssistant(
              'Respuesta histórica $k',
              id: 'hist_a_$k',
            ),
          );
        }

        final session = ChatSession(
          id: 'session_hist_16',
          title: 'Historial 16 respuestas',
          specialtyName: EsfmSpecialty.matematica.name,
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 2),
          messages: messages,
        );
        await ChatHistoryService.instance.saveSession(session);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            home: ChatTutorScreen(
              initialSpecialty: EsfmSpecialty.matematica,
              canSaveChatHistory: true,
              initialConfig: AiConfig(
                provider: AiProvider.proxy,
                customTransport: (_) async =>
                    const AiProxyResponse(text: 'Ok'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // El historial guardado sigue teniendo exactamente 32 mensajes (sin disclaimer)
        final stored = ChatHistoryService.instance.latestSessionForSpecialty(
          EsfmSpecialty.matematica.name,
        );
        expect(stored, isNotNull);
        expect(stored!.messages.length, 32);
        expect(
          stored.messages.any((m) => (m.plainText ?? '').contains(disclaimerText)),
          isFalse,
        );

        // Al abrir el chat con historial, _scrollToBottom deja visible la respuesta #16 y su aviso
        expect(find.text(disclaimerText), findsOneWidget);

        final textWidget = tester.widget<Text>(find.text(disclaimerText).first);
        expect(textWidget.style?.fontFamily, 'Georgia');
        expect(
          textWidget.style?.fontFamilyFallback,
          containsAll(['Times New Roman', 'serif']),
        );
        expect(textWidget.style?.fontSize, 12);
        expect(textWidget.style?.fontWeight, FontWeight.w400);
        expect(textWidget.style?.height, 1.3);
        expect(textWidget.style?.color, const Color(0xFF6B7280));
        expect(textWidget.textAlign, TextAlign.left);

        // No está envuelto en SelectableText ni liveRegion activo
        expect(
          find.ancestor(
            of: find.text(disclaimerText).first,
            matching: find.byType(SelectableText),
          ),
          findsNothing,
        );

        // Hacer scroll hacia arriba hasta la respuesta histórica #8 y verificar su aviso
        final listFinder = find.byType(Scrollable).first;
        await tester.scrollUntilVisible(
          find.text('Respuesta histórica 8', findRichText: true),
          -300,
          scrollable: listFinder,
        );
        await tester.pump();
        expect(find.text(disclaimerText), findsWidgets);
      },
    );

    testWidgets(
      'real-time response #8 hides disclaimer while generating, shows after completion, excludes from AI history, and resets on new chat',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        await ChatHistoryService.instance.loadSessions(forceRefresh: true);

        final seedMessages = <AiRichMessage>[];
        for (int k = 1; k <= 7; k++) {
          seedMessages.add(AiRichMessage.user('Pregunta $k', id: 'rt_u_$k'));
          seedMessages.add(
            AiRichMessage.plainAssistant('Respuesta $k', id: 'rt_a_$k'),
          );
        }
        await ChatHistoryService.instance.saveSession(
          ChatSession(
            id: 'session_rt_7',
            title: 'Conversación con 7 respuestas',
            specialtyName: EsfmSpecialty.fisica.name,
            createdAt: DateTime(2026, 1, 1),
            updatedAt: DateTime(2026, 1, 2),
            messages: seedMessages,
          ),
        );

        AiProxyRequest? lastRequest;
        Completer<AiProxyResponse>? pendingResponse;

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(),
            home: ChatTutorScreen(
              initialSpecialty: EsfmSpecialty.fisica,
              canSaveChatHistory: true,
              initialConfig: AiConfig(
                provider: AiProvider.proxy,
                customTransport: (req) {
                  lastRequest = req;
                  pendingResponse = Completer<AiProxyResponse>();
                  return pendingResponse!.future;
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Con 7 respuestas de la IA, aún no debe mostrarse ningún aviso
        expect(find.text(disclaimerText), findsNothing);

        // Enviar pregunta 8 (no saludo para pasar por transporte real)
        await tester.enterText(
          find.byType(TextField),
          'Explica la segunda ley de Newton con un ejemplo',
        );
        await tester.tap(find.byIcon(LucideIcons.send));
        await tester.pump();

        // Mientras espera respuesta, aún no aparece el aviso
        expect(find.text(disclaimerText), findsNothing);

        // Completar respuesta #8
        pendingResponse!.complete(
          const AiProxyResponse(text: 'La segunda ley establece F = m * a.'),
        );
        await tester.pumpAndSettle();

        // Ahora sí debe mostrarse exactamente 1 aviso en modo oscuro (#9CA3AF)
        final disclaimerFinder = find.text(disclaimerText);
        expect(disclaimerFinder, findsOneWidget);
        final darkText = tester.widget<Text>(disclaimerFinder);
        expect(darkText.style?.color, const Color(0xFF9CA3AF));

        // Verificar que la petición al modelo nunca incluyó el texto del aviso
        expect(lastRequest, isNotNull);
        final sentJson = lastRequest!.memoryWindow.toString();
        expect(sentJson.contains(disclaimerText), isFalse);

        // Iniciar nueva conversación -> contador vuelve a 0
        await tester.tap(find.byTooltip('Nuevo chat'));
        await tester.pumpAndSettle();
        expect(find.text(disclaimerText), findsNothing);

        // Enviar saludo en nueva conversación (respuesta #1 de la nueva conversación)
        await tester.enterText(find.byType(TextField), 'hola');
        await tester.tap(find.byIcon(LucideIcons.send));
        await tester.pumpAndSettle();
        expect(find.text(disclaimerText), findsNothing);
      },
    );
  });
}
