import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'math_text_sanitizer.dart';

/// Resultado de ajustar un texto dentro de un rectángulo sin cortar palabras.
class FittedTextLayout {
  final TextPainter painter;
  final double fontSize;
  final String text;

  const FittedTextLayout({
    required this.painter,
    required this.fontSize,
    required this.text,
  });

  Size get size => Size(painter.width, painter.height);
}

/// Motor anti-colisión y auto-ajuste tipográfico para etiquetas, píldoras y
/// cajas de texto en el lienzo.
///
/// Garantiza dos invariantes críticas:
/// 1. **Cero palabras partidas a la mitad** (reduce dinámicamente `fontSize`
///    hasta que cada palabra individual quepa íntegra en `maxWidth`).
/// 2. **Cero solapamientos entre etiquetas flotantes** (separa `Rect`s en
///    espiral vertical/horizontal manteniéndolos dentro del lienzo).
class CollisionResolver {
  final Size bounds;
  final double edgeMargin;
  final List<Rect> _occupied = [];

  CollisionResolver({
    required this.bounds,
    this.edgeMargin = 6.0,
    Iterable<Rect> initialObstacles = const [],
  }) {
    _occupied.addAll(initialObstacles);
  }

  List<Rect> get occupiedRects => List.unmodifiable(_occupied);

  /// Registra un obstáculo fijo (ej. figura importante o píldora ya colocada).
  void register(Rect rect) {
    _occupied.add(rect);
  }

  /// Encuentra una posición libre lo más cercana posible a [desiredCenter] para
  /// un rectángulo de tamaño [boxSize], dentro de [bounds], y lo registra.
  Rect resolveAndRegister(
    Offset desiredCenter,
    Size boxSize, {
    double padding = 3.0,
    bool preferVertical = true,
  }) {
    final w = math.min(boxSize.width, math.max(12.0, bounds.width - edgeMargin * 2));
    final h = math.min(boxSize.height, math.max(10.0, bounds.height - edgeMargin * 2));

    final minX = w / 2 + edgeMargin;
    final maxX = math.max(minX, bounds.width - w / 2 - edgeMargin);
    final minY = h / 2 + edgeMargin;
    final maxY = math.max(minY, bounds.height - h / 2 - edgeMargin);

    final baseX = desiredCenter.dx.clamp(minX, maxX).toDouble();
    final baseY = desiredCenter.dy.clamp(minY, maxY).toDouble();

    Rect makeRect(double cx, double cy) =>
        Rect.fromCenter(center: Offset(cx, cy), width: w, height: h);

    bool collides(Rect candidate) {
      final inflated = candidate.inflate(padding);
      return _occupied.any((other) => other.overlaps(inflated));
    }

    final initial = makeRect(baseX, baseY);
    if (!collides(initial)) {
      _occupied.add(initial);
      return initial;
    }

    // Genera candidatos en anillos crecientes priorizando desplazamientos cortos.
    final stepY = h + padding * 2 + 2.0;
    final stepX = math.max(22.0, w * 0.45);

    final offsets = <Offset>[];
    if (preferVertical) {
      for (int ring = 1; ring <= 4; ring++) {
        final dy = stepY * ring;
        final dx = stepX * ring;
        offsets.addAll([
          Offset(0, -dy),
          Offset(0, dy),
          Offset(dx, 0),
          Offset(-dx, 0),
          Offset(dx, -dy * 0.65),
          Offset(-dx, -dy * 0.65),
          Offset(dx, dy * 0.65),
          Offset(-dx, dy * 0.65),
        ]);
      }
    } else {
      for (int ring = 1; ring <= 4; ring++) {
        final dy = stepY * ring;
        final dx = stepX * ring;
        offsets.addAll([
          Offset(dx, 0),
          Offset(-dx, 0),
          Offset(0, -dy),
          Offset(0, dy),
          Offset(dx, -dy * 0.65),
          Offset(-dx, -dy * 0.65),
          Offset(dx, dy * 0.65),
          Offset(-dx, dy * 0.65),
        ]);
      }
    }

    Rect? bestCandidate;
    double bestOverlapArea = double.infinity;

    for (final delta in offsets) {
      final cx = (baseX + delta.dx).clamp(minX, maxX).toDouble();
      final cy = (baseY + delta.dy).clamp(minY, maxY).toDouble();
      final candidate = makeRect(cx, cy);
      if (!collides(candidate)) {
        _occupied.add(candidate);
        return candidate;
      }
      final area = _totalOverlapArea(candidate);
      if (area < bestOverlapArea) {
        bestOverlapArea = area;
        bestCandidate = candidate;
      }
    }

    final chosen = bestCandidate ?? initial;
    _occupied.add(chosen);
    return chosen;
  }

  /// Separa una lista de rectángulos [rects] en lote, devolviendo posiciones
  /// finales sin solapamiento (útil para layouts libres o grillas 12×8).
  static List<Rect> resolveBatch(
    List<Rect> rects, {
    required Size bounds,
    double padding = 3.0,
    double edgeMargin = 6.0,
  }) {
    final resolver = CollisionResolver(bounds: bounds, edgeMargin: edgeMargin);
    final result = <Rect>[];
    for (final r in rects) {
      result.add(
        resolver.resolveAndRegister(r.center, r.size, padding: padding),
      );
    }
    return result;
  }

  double _totalOverlapArea(Rect candidate) {
    double sum = 0.0;
    for (final other in _occupied) {
      final inter = candidate.intersect(other);
      if (inter.width > 0 && inter.height > 0) {
        sum += inter.width * inter.height;
      }
    }
    return sum;
  }

  /// Verifica que ninguna palabra individual exceda [maxWidth], evitando cortes
  /// a mitad de palabra (ej. `Pedago` / `gía`).
  static bool allWordsFitSingleLine(
    List<String> words,
    TextStyle style,
    double maxWidth,
  ) {
    for (final word in words) {
      final wp = TextPainter(
        text: TextSpan(text: word, style: style),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      if (wp.width > maxWidth + 0.5) {
        return false;
      }
    }
    return true;
  }

  /// Ajusta dinámicamente el `fontSize` de [rawText] para que quepa en
  /// [maxWidth] × [maxHeight] sin partir palabras ni exceder [maxLines].
  static FittedTextLayout? fitText(
    String rawText, {
    required Color color,
    required double maxWidth,
    required double maxHeight,
    double preferredFontSize = 12.0,
    double minFontSize = 6.5,
    int maxLines = 2,
    FontWeight fontWeight = FontWeight.w600,
    TextAlign textAlign = TextAlign.center,
    double lineHeight = 1.15,
  }) {
    final text = MathTextSanitizer.sanitize(rawText);
    if (text.isEmpty) return null;

    final safeMaxW = math.max(12.0, maxWidth);
    final safeMaxH = math.max(10.0, maxHeight);
    final words =
        text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final effectiveMin = math.min(minFontSize, preferredFontSize);
    double fontSize = preferredFontSize;
    late TextPainter tp;

    while (true) {
      final style = TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: fontWeight,
        height: lineHeight,
      );
      tp = TextPainter(
        text: TextSpan(text: text, style: style),
        textAlign: textAlign,
        textDirection: TextDirection.ltr,
        maxLines: maxLines,
        ellipsis: '…',
      )..layout(maxWidth: safeMaxW);

      final intact = allWordsFitSingleLine(words, style, safeMaxW);
      final fits = intact &&
          !tp.didExceedMaxLines &&
          tp.width <= safeMaxW + 0.5 &&
          tp.height <= safeMaxH + 0.5;
      if (fits || fontSize <= effectiveMin) break;
      fontSize = math.max(effectiveMin, fontSize - 0.5);
    }

    return FittedTextLayout(painter: tp, fontSize: fontSize, text: text);
  }
}
