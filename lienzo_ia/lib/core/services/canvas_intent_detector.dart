/// Detecta automáticamente si el usuario solicita activar el **Lienzo IA**
/// (dinámica, tarjetas dinámicas, diagrama, dibujo, video explicativo, etc.)
/// a partir de su mensaje, o si basta una respuesta rápida en texto plano.
class CanvasIntentDetector {
  CanvasIntentDetector._();

  /// Frases multi-palabra con alta certeza de solicitud visual/dinámica.
  static const List<String> _visualPhrases = [
    'tarjetas dinamicas',
    'tarjeta dinamica',
    'hacer una dinamica',
    'haz una dinamica',
    'hazme una dinamica',
    'crear una dinamica',
    'crea una dinamica',
    'modo dinamico',
    'en lienzo',
    'en el lienzo',
    'usar lienzo',
    'usa el lienzo',
    'activa el lienzo',
    'activar lienzo',
    'linea de tiempo',
    'mapa mental',
    'diagrama de venn',
    'diagrama de flujo',
    'cuadro de punnett',
    'plano cartesiano',
    'recta numerica',
    'tabla comparativa',
    'cuadro comparativo',
    'paso a paso visual',
    'explicacion visual',
    'explica visualmente',
    'muestrame visualmente',
    'ver visualmente',
    'en escenas',
    '5 escenas',
    '3 escenas',
    'en video',
    'como video',
    'haz un video',
    'crea un video',
    'grafico de',
    'grafica de',
    'grafica la',
    'grafica el',
    'graficame',
    'dibujame',
    'dibuja un',
    'dibuja una',
    'dibuja el',
    'dibuja la',
    'ilustra',
    'con ilustraciones',
    'con dibujos',
    'con graficos',
    'con tarjetas',
    'con animacion',
    'presentacion interactiva',
    'presentacion visual',
    'circuito electrico',
    'cuerpo libre',
    'ley de joule con circuito',
  ];

  /// Palabras individuales claras que disparan la generación visual.
  static final RegExp _visualWordRegex = RegExp(
    r'\b(dinamica|dinamicas|lienzo|canvas|diagrama|esquema|infografia|'
    r'storyboard|animacion|animado|animada|dibujar|dibujo|graficar|graficame|'
    r'ilustracion|ilustraciones|ilustrar|venn|punnett|flujograma|organigrama|'
    r'presentacion|diapositivas|slides|flashcards)\b',
  );

  /// Normaliza acentos y mayúsculas para detectar de forma confiable.
  static String _normalize(String text) {
    return text
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ñ', 'n')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Devuelve `true` si el prompt contiene palabras o frases que piden
  /// activar el lienzo / dinámica / tarjetas dinámicas.
  static bool requestsVisualCanvas(String prompt) {
    final normalized = _normalize(prompt);
    if (normalized.isEmpty) return false;

    for (final phrase in _visualPhrases) {
      if (normalized.contains(phrase)) return true;
    }
    return _visualWordRegex.hasMatch(normalized);
  }

  /// Indica la razón breve por la que se activó el lienzo (útil en UI).
  static String? matchedReason(String prompt) {
    final normalized = _normalize(prompt);
    if (normalized.isEmpty) return null;
    for (final phrase in _visualPhrases) {
      if (normalized.contains(phrase)) return phrase;
    }
    final match = _visualWordRegex.firstMatch(normalized);
    return match?.group(0);
  }
}
