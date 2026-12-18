import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lienzo_ia/lienzo_ia.dart';

void main() {
  group('CanvasNarrationService - Cambio de voz por género de avatar en Lienzo', () {
    test('Avatar por defecto inicia en masculino y mapea robot a masculino', () {
      expect(
        CanvasNarrationService.resolveVoiceGenderForCanvas('male'),
        equals('male'),
      );
      expect(
        CanvasNarrationService.resolveVoiceGenderForCanvas('robot'),
        equals('male'),
      );
      expect(
        CanvasNarrationService.resolveVoiceGenderForCanvas('female'),
        equals('female'),
      );
    });

    test('pickBestSpanishVoice alterna entre voz masculina y femenina según avatar', () {
      final voices = [
        {'name': 'es-us-x-esf-local', 'locale': 'es-US'}, // femenina
        {'name': 'es-us-x-esd-local', 'locale': 'es-US'}, // masculina
      ];

      final male = CanvasNarrationService.pickBestSpanishVoice(
        voices,
        isFemale: false,
      );
      final female = CanvasNarrationService.pickBestSpanishVoice(
        voices,
        isFemale: true,
      );

      expect(male?['name'], equals('es-us-x-esd-local'));
      expect(female?['name'], equals('es-us-x-esf-local'));
    });
  });

  group('MathTextSanitizer - Diccionario de pronunciación natural y chat limpio', () {
    test('Elimina markdown crudo y verbaliza potencias, subíndices y fracciones', () {
      final spoken = MathTextSanitizer.toNaturalSpanishSpeech(
        r'**Parte 1:** Calcula $x^2 + y^3 + z^4$ con $a_n$, $v_2$, $p_x$ y \frac{3}{4}.',
      );
      expect(spoken, isNot(contains('**')));
      expect(spoken, isNot(contains(r'$')));
      expect(spoken, contains('Parte 1:'));
      expect(spoken, contains('al cuadrado'));
      expect(spoken, contains('al cubo'));
      expect(spoken, contains('a la cuarta'));
      expect(spoken, contains('sub ene'));
      expect(spoken, contains('sub dos'));
      expect(spoken, contains('sub equis'));
      expect(spoken, contains('3 sobre 4'));
    });

    test('Verbaliza física, química, precios bolivianos y pronuncia ESFM como esfem sin deletrear', () {
      final spoken = MathTextSanitizer.toNaturalSpanishSpeech(
        'En la ESFM y UA, KAI explica que el plan cuesta Bs. 50 o Bs 19,50. Ver Art. 15, N.º 4, pág. 12, etc. Aceleración: 9.8 m/s² y H2O.',
      );
      expect(spoken, contains('esfem'));
      expect(spoken, isNot(contains('E. S. F. M.')));
      expect(spoken, contains('Kai'));
      expect(spoken, contains('Unidad Académica'));
      expect(spoken, contains('50 bolivianos'));
      expect(spoken, contains('19 bolivianos con 50 centavos'));
      expect(spoken, contains('artículo 15'));
      expect(spoken, contains('número 4'));
      expect(spoken, contains('página 12'));
      expect(spoken, contains('etcétera'));
      expect(spoken, contains('metros por segundo al cuadrado'));
      expect(spoken, contains('hache dos o'));
    });

    test('Pronuncia símbolos, rangos, operadores y punto medio sin trabarse', () {
      final spoken = MathTextSanitizer.toNaturalSpanishSpeech(
        'KAI · Física: Entre 1900–1960, V = I · R con 12 V y 3 A. Además ~15% < 20% ✓ y CH₄ + O₂ → CO₂.',
      );
      expect(spoken, contains('Kai, Física:'));
      expect(spoken, isNot(contains('Kai por Física')));
      expect(spoken, contains('1900 a 1960'));
      expect(spoken, contains('igual a'));
      expect(spoken, contains('I por R'));
      expect(spoken, contains('12 voltios'));
      expect(spoken, contains('3 amperios'));
      expect(spoken, contains('aproximadamente 15 por ciento'));
      expect(spoken, contains('menor que 20 por ciento'));
      expect(spoken, isNot(contains('✓')));
      expect(spoken, contains('metano'));
    });

    test('splitIntoNaturalSpeechChunks divide respuestas largas sin truncar palabras', () {
      final longText =
          'Primero identificamos los datos clave de la pregunta en esfem. '
          'Luego aplicamos la fórmula de velocidad constante distancia igual a velocidad por tiempo. '
          'Al sustituir doce metros por segundo durante cinco segundos obtenemos sesenta metros exactos. '
          'Finalmente comprobamos las unidades del Sistema Internacional para asegurar el resultado.';
      final chunks = MathTextSanitizer.splitIntoNaturalSpeechChunks(
        longText,
        maxChunkChars: 120,
      );
      expect(chunks.length, greaterThanOrEqualTo(3));
      expect(chunks.every((c) => c.length <= 120), isTrue);
      expect(chunks.join(' '), equals(longText));
    });

    test('parseMarkdownBoldSpans limpia LaTeX y Markdown en burbujas de chat', () {
      final spans = parseMarkdownBoldSpans(
        '### **Resultado:** \$x^2 + a_n = \\frac{1}{2}\$',
        const TextStyle(fontSize: 14),
      );
      final combined = spans.map((s) => s.text ?? '').join();
      expect(combined, isNot(contains('###')));
      expect(combined, isNot(contains('**')));
      expect(combined, isNot(contains(r'$')));
      expect(combined, isNot(contains(r'\frac')));
      expect(combined, contains('Resultado:'));
      expect(combined, contains('x²'));
      expect(combined, contains('aₙ'));
      expect(combined, contains('1/2'));
      expect(
        spans.any((s) => s.text == 'Resultado:' && s.style?.fontWeight == FontWeight.w700),
        isTrue,
      );
    });
  });
}
