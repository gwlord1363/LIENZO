import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/ai_response_model.dart';
import '../utils/easy_json_normalizer.dart';

/// Evaluador matemático seguro y ligero para graficar funciones reales `f(x)`
/// en [ChartVectorPainter.drawCartesianPlot] (soporta `+ - * / ^`, paréntesis,
/// multiplicación implícita `2x`, `x²`, `sin`, `cos`, `tan`, `abs`, `sqrt`,
/// `ln`, `log`, `exp`, `pi`, `e`).
class MathExpressionEvaluator {
  MathExpressionEvaluator._();

  static double? evaluate(String rawExpr, double x) {
    try {
      var expr = rawExpr
          .toLowerCase()
          .replaceAll(' ', '')
          .replaceAll('y=', '')
          .replaceAll('f(x)=', '')
          .replaceAll('−', '-')
          .replaceAll('×', '*')
          .replaceAll('·', '*')
          .replaceAll('÷', '/')
          .replaceAll('²', '^2')
          .replaceAll('³', '^3')
          .replaceAll('π', 'pi')
          .replaceAll('√', 'sqrt');
      if (expr.isEmpty) return null;

      // Multiplicación implícita: 2x -> 2*x, 2(x) -> 2*(x), x( -> x*(, )x -> )*x
      expr = expr.replaceAllMapped(
        RegExp(r'(\d)(x|pi|\(|sin|cos|tan|abs|sqrt|ln|log|exp)'),
        (m) => '${m.group(1)}*${m.group(2)}',
      );
      expr = expr.replaceAllMapped(
        RegExp(r'(x|\))(\()'),
        (m) => '${m.group(1)}*${m.group(2)}',
      );
      expr = expr.replaceAllMapped(
        RegExp(r'(\))(x|\d)'),
        (m) => '${m.group(1)}*${m.group(2)}',
      );

      final parser = _ExprParser(expr, x);
      final val = parser.parseExpression();
      if (val.isNaN || val.isInfinite) return null;
      return val;
    } catch (_) {
      return null;
    }
  }
}

class _ExprParser {
  final String s;
  final double x;
  int pos = 0;

  _ExprParser(this.s, this.x);

  double parseExpression() {
    var left = parseTerm();
    while (pos < s.length) {
      final ch = s[pos];
      if (ch == '+') {
        pos++;
        left += parseTerm();
      } else if (ch == '-') {
        pos++;
        left -= parseTerm();
      } else {
        break;
      }
    }
    return left;
  }

  double parseTerm() {
    var left = parsePower();
    while (pos < s.length) {
      final ch = s[pos];
      if (ch == '*') {
        pos++;
        left *= parsePower();
      } else if (ch == '/') {
        pos++;
        final right = parsePower();
        if (right.abs() < 1e-9) return double.nan;
        left /= right;
      } else {
        break;
      }
    }
    return left;
  }

  double parsePower() {
    var base = parseUnary();
    if (pos < s.length && s[pos] == '^') {
      pos++;
      final exp = parsePower();
      return math.pow(base, exp).toDouble();
    }
    return base;
  }

  double parseUnary() {
    if (pos < s.length && s[pos] == '+') {
      pos++;
      return parseUnary();
    }
    if (pos < s.length && s[pos] == '-') {
      pos++;
      return -parseUnary();
    }
    return parsePrimary();
  }

  double parsePrimary() {
    if (pos >= s.length) return 0.0;

    if (s[pos] == '(') {
      pos++;
      final val = parseExpression();
      if (pos < s.length && s[pos] == ')') pos++;
      return val;
    }

    // Funciones y constantes
    for (final fn in const ['sqrt', 'sin', 'cos', 'tan', 'abs', 'exp', 'log', 'ln']) {
      if (s.startsWith(fn, pos)) {
        pos += fn.length;
        final arg = (pos < s.length && s[pos] == '(')
            ? parsePrimary()
            : parseUnary();
        switch (fn) {
          case 'sqrt':
            return arg < 0 ? double.nan : math.sqrt(arg);
          case 'sin':
            return math.sin(arg);
          case 'cos':
            return math.cos(arg);
          case 'tan':
            return math.tan(arg);
          case 'abs':
            return arg.abs();
          case 'exp':
            return math.exp(arg);
          case 'ln':
            return arg <= 0 ? double.nan : math.log(arg);
          case 'log':
            return arg <= 0 ? double.nan : math.log(arg) / math.ln10;
        }
      }
    }

    if (s.startsWith('pi', pos)) {
      pos += 2;
      return math.pi;
    }
    if (s[pos] == 'x') {
      pos++;
      return x;
    }
    if (s[pos] == 'e') {
      pos++;
      return math.e;
    }

    final start = pos;
    while (pos < s.length && (RegExp(r'[0-9.]').hasMatch(s[pos]))) {
      pos++;
    }
    if (pos > start) {
      return double.tryParse(s.substring(start, pos)) ?? 0.0;
    }
    pos++;
    return 0.0;
  }
}

/// Biblioteca vectorial de gráficos suaves (anti-aliased) para [CanvasScenePainter].
/// Todo es 100% código vectorial en Dart (ocupa solo unos kilobytes).
class ChartVectorPainter {
  ChartVectorPainter._();

  static const List<Color> _seriesPalette = [
    Color(0xFF2563EB),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFF7C3AED),
    Color(0xFFEF4444),
    Color(0xFF06B6D4),
  ];

  // ===========================================================================
  // 1. PLANO CARTESIANO + FUNCIONES MATEMÁTICAS (`cartesian_plot`)
  // ===========================================================================
  static void drawCartesianPlot(
    Canvas canvas,
    CanvasElement el, {
    required double progress,
    required bool isDarkBg,
  }) {
    final rect = Rect.fromLTWH(el.x, el.y, el.width, el.height);
    final meta = el.meta;
    final xMin = (meta['xMin'] as num?)?.toDouble() ?? -6.0;
    final xMax = (meta['xMax'] as num?)?.toDouble() ?? 6.0;
    final yMin = (meta['yMin'] as num?)?.toDouble() ?? -5.0;
    final yMax = (meta['yMax'] as num?)?.toDouble() ?? 5.0;
    final padL = 22.0;
    final padR = 14.0;
    final padT = 12.0;
    final padB = 18.0;
    final plot = Rect.fromLTRB(
      rect.left + padL,
      rect.top + padT,
      rect.right - padR,
      rect.bottom - padB,
    );

    Offset toCanvas(double mx, double my) {
      final fx = (mx - xMin) / math.max(0.001, xMax - xMin);
      final fy = (my - yMin) / math.max(0.001, yMax - yMin);
      return Offset(
        plot.left + fx * plot.width,
        plot.bottom - fy * plot.height,
      );
    }

    // Fondo suave del área de gráfico
    canvas.drawRRect(
      RRect.fromRectAndRadius(plot, const Radius.circular(8)),
      Paint()
        ..color = (isDarkBg ? Colors.white : const Color(0xFF0F172A))
            .withValues(alpha: isDarkBg ? 0.06 : 0.03)
        ..isAntiAlias = true,
    );

    // Rejilla cartesiana limpia
    final gridPaint = Paint()
      ..color = (isDarkBg ? Colors.white : const Color(0xFF94A3B8))
          .withValues(alpha: 0.22)
      ..strokeWidth = 0.7
      ..isAntiAlias = true;

    final xStep = _niceStep(xMax - xMin, 6);
    final yStep = _niceStep(yMax - yMin, 5);

    final origin = toCanvas(0, 0);
    final axisColor = isDarkBg ? const Color(0xFFE2E8F0) : const Color(0xFF334155);
    final labelColor = isDarkBg ? const Color(0xFFCBD5E1) : const Color(0xFF475569);

    for (double gx = (xMin / xStep).ceil() * xStep; gx <= xMax; gx += xStep) {
      final p = toCanvas(gx, 0);
      canvas.drawLine(Offset(p.dx, plot.top), Offset(p.dx, plot.bottom), gridPaint);
      if (gx.abs() > 0.01) {
        _paintMiniText(
          canvas,
          _fmtNum(gx),
          Offset(p.dx, origin.dy.clamp(plot.top + 8, plot.bottom - 8) + 9),
          color: labelColor,
          fontSize: 7.5,
        );
      }
    }
    for (double gy = (yMin / yStep).ceil() * yStep; gy <= yMax; gy += yStep) {
      final p = toCanvas(0, gy);
      canvas.drawLine(Offset(plot.left, p.dy), Offset(plot.right, p.dy), gridPaint);
      if (gy.abs() > 0.01) {
        _paintMiniText(
          canvas,
          _fmtNum(gy),
          Offset(origin.dx.clamp(plot.left + 12, plot.right - 12) - 12, p.dy),
          color: labelColor,
          fontSize: 7.5,
        );
      }
    }

    // Ejes X e Y con puntas de flecha suaves
    final axisPaint = Paint()
      ..color = axisColor
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    final yAxisX = origin.dx.clamp(plot.left, plot.right);
    final xAxisY = origin.dy.clamp(plot.top, plot.bottom);
    canvas.drawLine(Offset(plot.left, xAxisY), Offset(plot.right, xAxisY), axisPaint);
    canvas.drawLine(Offset(yAxisX, plot.bottom), Offset(yAxisX, plot.top), axisPaint);
    _paintMiniText(canvas, 'X', Offset(plot.right + 6, xAxisY), color: axisColor, fontSize: 8.5, bold: true);
    _paintMiniText(canvas, 'Y', Offset(yAxisX, plot.top - 7), color: axisColor, fontSize: 8.5, bold: true);

    // Curvas de funciones f(x)
    canvas.save();
    canvas.clipRect(plot.inflate(2));
    final functions = (meta['functions'] as List?) ?? const [];
    for (int fIdx = 0; fIdx < functions.length; fIdx++) {
      final fnSpec = functions[fIdx];
      final expr = fnSpec is Map ? (fnSpec['expr'] ?? '').toString() : fnSpec.toString();
      if (expr.isEmpty) continue;
      final color = fnSpec is Map && fnSpec['color'] != null
          ? EasyJsonNormalizer.parseFlexibleColor(
              fnSpec['color'],
              _seriesPalette[fIdx % _seriesPalette.length],
            )
          : (fIdx == 0 ? el.color : _seriesPalette[fIdx % _seriesPalette.length]);
      final shadeArea = fnSpec is Map && fnSpec['shade'] == true;

      const samples = 96;
      final maxSample = (samples * progress.clamp(0.05, 1.0)).round().clamp(2, samples);
      final path = Path();
      final areaPath = Path();
      bool started = false;
      Offset? firstPt;
      Offset? lastPt;

      for (int i = 0; i <= maxSample; i++) {
        final mx = xMin + (xMax - xMin) * (i / samples);
        final my = MathExpressionEvaluator.evaluate(expr, mx);
        if (my == null || my < yMin - (yMax - yMin) * 2 || my > yMax + (yMax - yMin) * 2) {
          started = false;
          continue;
        }
        final pt = toCanvas(mx, my);
        if (!started) {
          path.moveTo(pt.dx, pt.dy);
          areaPath.moveTo(pt.dx, xAxisY);
          areaPath.lineTo(pt.dx, pt.dy);
          firstPt ??= pt;
          started = true;
        } else {
          path.lineTo(pt.dx, pt.dy);
          areaPath.lineTo(pt.dx, pt.dy);
        }
        lastPt = pt;
      }

      if (shadeArea && firstPt != null && lastPt != null) {
        areaPath
          ..lineTo(lastPt.dx, xAxisY)
          ..close();
        canvas.drawPath(
          areaPath,
          Paint()
            ..color = color.withValues(alpha: 0.16)
            ..style = PaintingStyle.fill
            ..isAntiAlias = true,
        );
      }

      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..isAntiAlias = true,
      );
    }
    canvas.restore();

    // Puntos destacados (raíces, vértices, intersecciones)
    final points = (meta['points'] as List?) ?? const [];
    if (progress > 0.35) {
      for (int i = 0; i < points.length; i++) {
        final rawPt = points[i];
        double? px;
        double? py;
        String? lbl;
        Color ptColor = const Color(0xFFEF4444);
        if (rawPt is List && rawPt.length >= 2) {
          px = (rawPt[0] as num?)?.toDouble();
          py = (rawPt[1] as num?)?.toDouble();
          if (rawPt.length >= 3) lbl = rawPt[2].toString();
        } else if (rawPt is Map) {
          px = (rawPt['x'] as num?)?.toDouble();
          py = (rawPt['y'] as num?)?.toDouble();
          lbl = rawPt['label']?.toString();
          if (rawPt['color'] != null) {
            ptColor = EasyJsonNormalizer.parseFlexibleColor(rawPt['color'], ptColor);
          }
        }
        if (px == null || py == null) continue;
        final c = toCanvas(px, py);
        if (!plot.inflate(6).contains(c)) continue;

        canvas.drawCircle(c, 5.2, Paint()..color = ptColor.withValues(alpha: 0.25)..isAntiAlias = true);
        canvas.drawCircle(c, 3.6, Paint()..color = ptColor..isAntiAlias = true);
        canvas.drawCircle(c, 1.5, Paint()..color = Colors.white..isAntiAlias = true);
        if (lbl != null && lbl.isNotEmpty) {
          _paintTag(canvas, lbl, c + const Offset(0, -13), ptColor);
        }
      }
    }
  }

  // ===========================================================================
  // 2. GRÁFICO DE LÍNEAS / CURVAS SUAVES (`line_chart`)
  // ===========================================================================
  static void drawLineChart(
    Canvas canvas,
    CanvasElement el, {
    required double progress,
    required bool isDarkBg,
  }) {
    final rect = Rect.fromLTWH(el.x, el.y, el.width, el.height);
    final meta = el.meta;
    final labels = (meta['labels'] as List?)?.map((e) => e.toString()).toList() ?? const <String>[];
    final seriesRaw = (meta['series'] as List?)?.whereType<Map>().toList() ?? const <Map>[];
    if (seriesRaw.isEmpty) return;

    final padL = 30.0;
    final padR = 14.0;
    final padT = 16.0;
    final padB = 24.0;
    final plot = Rect.fromLTRB(
      rect.left + padL,
      rect.top + padT,
      rect.right - padR,
      rect.bottom - padB,
    );

    double minV = double.infinity;
    double maxV = double.negativeInfinity;
    int maxLen = labels.length;
    for (final s in seriesRaw) {
      final vals = (s['values'] as List?) ?? const [];
      maxLen = math.max(maxLen, vals.length);
      for (final v in vals) {
        final d = (v as num?)?.toDouble();
        if (d != null) {
          minV = math.min(minV, d);
          maxV = math.max(maxV, d);
        }
      }
    }
    if (!minV.isFinite || !maxV.isFinite || maxLen < 2) return;
    if (minV > 0) minV = 0;
    if ((maxV - minV).abs() < 0.001) maxV = minV + 10;
    final rangeV = (maxV - minV) * 1.12;

    final axisColor = isDarkBg ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final gridPaint = Paint()
      ..color = axisColor.withValues(alpha: 0.20)
      ..strokeWidth = 0.8
      ..isAntiAlias = true;

    // Líneas horizontales y etiquetas Y
    for (int i = 0; i <= 4; i++) {
      final frac = i / 4;
      final y = plot.bottom - frac * plot.height;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);
      _paintMiniText(
        canvas,
        _fmtNum(minV + rangeV * frac),
        Offset(plot.left - 14, y),
        color: axisColor,
        fontSize: 7.5,
      );
    }

    // Etiquetas eje X
    for (int i = 0; i < maxLen; i++) {
      final x = plot.left + (i / (maxLen - 1)) * plot.width;
      if (i < labels.length) {
        _paintMiniText(
          canvas,
          labels[i],
          Offset(x, plot.bottom + 10),
          color: axisColor,
          fontSize: 8.0,
        );
      }
    }

    final smooth = meta['smooth'] != false;
    final fillArea = meta['area'] != false;

    for (int sIdx = 0; sIdx < seriesRaw.length; sIdx++) {
      final s = seriesRaw[sIdx];
      final vals = (s['values'] as List?)?.map((e) => (e as num?)?.toDouble() ?? 0.0).toList() ?? const [];
      if (vals.length < 2) continue;
      final color = EasyJsonNormalizer.parseFlexibleColor(
        s['color'],
        _seriesPalette[sIdx % _seriesPalette.length],
      );

      final pts = <Offset>[];
      for (int i = 0; i < vals.length; i++) {
        final x = plot.left + (i / (maxLen - 1)) * plot.width;
        final fy = ((vals[i] - minV) / rangeV).clamp(0.0, 1.0);
        final y = plot.bottom - fy * plot.height;
        pts.add(Offset(x, y));
      }

      final linePath = _buildSmoothPath(pts, smooth: smooth);
      final clipRight = plot.left + plot.width * progress.clamp(0.02, 1.0);

      canvas.save();
      canvas.clipRect(Rect.fromLTRB(plot.left - 6, plot.top - 14, clipRight + 6, plot.bottom + 6));

      if (fillArea) {
        final areaPath = Path.from(linePath)
          ..lineTo(pts.last.dx, plot.bottom)
          ..lineTo(pts.first.dx, plot.bottom)
          ..close();
        final grad = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0.02)],
          ).createShader(plot)
          ..isAntiAlias = true;
        canvas.drawPath(areaPath, grad);
      }

      canvas.drawPath(
        linePath,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.8
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..isAntiAlias = true,
      );

      for (int i = 0; i < pts.length; i++) {
        final p = pts[i];
        canvas.drawCircle(p, 4.0, Paint()..color = color..isAntiAlias = true);
        canvas.drawCircle(p, 2.0, Paint()..color = Colors.white..isAntiAlias = true);
        if (seriesRaw.length == 1 || i == pts.length - 1) {
          _paintMiniText(
            canvas,
            _fmtNum(vals[i]),
            p + const Offset(0, -10),
            color: color,
            fontSize: 8.0,
            bold: true,
          );
        }
      }
      canvas.restore();
    }
  }

  // ===========================================================================
  // 3. RECTA NUMÉRICA CON INTERVALOS Y SALTOS (`number_line`)
  // ===========================================================================
  static void drawNumberLine(
    Canvas canvas,
    CanvasElement el, {
    required double progress,
    required bool isDarkBg,
  }) {
    final rect = Rect.fromLTWH(el.x, el.y, el.width, el.height);
    final meta = el.meta;
    final minVal = (meta['min'] as num?)?.toDouble() ?? -5.0;
    final maxVal = (meta['max'] as num?)?.toDouble() ?? 5.0;
    final step = (meta['step'] as num?)?.toDouble() ?? _niceStep(maxVal - minVal, 8);
    final yAxis = rect.center.dy + 12;
    final xStart = rect.left + 16;
    final xEnd = rect.right - 16;

    double toX(double v) {
      final f = (v - minVal) / math.max(0.001, maxVal - minVal);
      return xStart + f * (xEnd - xStart);
    }

    final axisColor = isDarkBg ? Colors.white : const Color(0xFF1E293B);
    final axisPaint = Paint()
      ..color = axisColor
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    canvas.drawLine(Offset(xStart - 6, yAxis), Offset(xEnd + 6, yAxis), axisPaint);
    // Puntas de flecha en ambos extremos
    canvas.drawLine(Offset(xStart - 6, yAxis), Offset(xStart, yAxis - 4), axisPaint);
    canvas.drawLine(Offset(xStart - 6, yAxis), Offset(xStart, yAxis + 4), axisPaint);
    canvas.drawLine(Offset(xEnd + 6, yAxis), Offset(xEnd, yAxis - 4), axisPaint);
    canvas.drawLine(Offset(xEnd + 6, yAxis), Offset(xEnd, yAxis + 4), axisPaint);

    // Ticks
    for (double v = (minVal / step).ceil() * step; v <= maxVal + 0.001; v += step) {
      final tx = toX(v);
      final isZero = v.abs() < 0.001;
      canvas.drawLine(
        Offset(tx, yAxis - (isZero ? 7 : 4)),
        Offset(tx, yAxis + (isZero ? 7 : 4)),
        axisPaint..strokeWidth = isZero ? 2.4 : 1.5,
      );
      _paintMiniText(
        canvas,
        _fmtNum(v),
        Offset(tx, yAxis + 15),
        color: axisColor,
        fontSize: isZero ? 9.5 : 8.5,
        bold: isZero,
      );
    }

    // Intervalo sombreado opcional
    if (meta['rangeFrom'] != null && meta['rangeTo'] != null) {
      final rFrom = (meta['rangeFrom'] as num).toDouble();
      final rTo = (meta['rangeTo'] as num).toDouble();
      final x1 = toX(rFrom);
      final x2 = x1 + (toX(rTo) - x1) * progress;
      final openStart = meta['openStart'] == true;
      final openEnd = meta['openEnd'] == true;

      canvas.drawLine(
        Offset(x1, yAxis),
        Offset(x2, yAxis),
        Paint()
          ..color = el.color
          ..strokeWidth = 6.0
          ..strokeCap = StrokeCap.round
          ..isAntiAlias = true,
      );
      _drawEndpointDot(canvas, Offset(x1, yAxis), el.color, hollow: openStart);
      if (progress > 0.7) {
        _drawEndpointDot(canvas, Offset(toX(rTo), yAxis), el.color, hollow: openEnd);
      }
    }

    // Saltos curvos (ej. suma/resta en la recta numérica)
    final jumps = (meta['jumps'] as List?) ?? const [];
    for (int i = 0; i < jumps.length; i++) {
      final j = jumps[i];
      if (j is! Map) continue;
      final from = (j['from'] as num?)?.toDouble();
      final to = (j['to'] as num?)?.toDouble();
      if (from == null || to == null) continue;
      final jColor = EasyJsonNormalizer.parseFlexibleColor(
        j['color'],
        _seriesPalette[i % _seriesPalette.length],
      );
      final x1 = toX(from);
      final x2 = toX(to);
      final midX = (x1 + x2) / 2;
      final arcH = math.min(44.0, (x2 - x1).abs() * 0.45 + 16);
      final path = Path()
        ..moveTo(x1, yAxis - 5)
        ..quadraticBezierTo(midX, yAxis - arcH, x2, yAxis - 5);
      canvas.drawPath(
        path,
        Paint()
          ..color = jColor.withValues(alpha: progress)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..isAntiAlias = true,
      );
      final lbl = j['label']?.toString();
      if (lbl != null && lbl.isNotEmpty) {
        _paintTag(canvas, lbl, Offset(midX, yAxis - arcH * 0.65 - 6), jColor);
      }
    }

    // Puntos destacados
    final points = (meta['points'] as List?) ?? const [];
    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      final val = p is num ? p.toDouble() : (p is Map ? (p['value'] as num?)?.toDouble() : null);
      if (val == null) continue;
      final lbl = p is Map ? p['label']?.toString() : null;
      final pColor = p is Map && p['color'] != null
          ? EasyJsonNormalizer.parseFlexibleColor(p['color'], el.color)
          : el.color;
      final c = Offset(toX(val), yAxis);
      _drawEndpointDot(canvas, c, pColor, hollow: false);
      if (lbl != null && lbl.isNotEmpty) {
        _paintTag(canvas, lbl, c + const Offset(0, -18), pColor);
      }
    }
  }

  // ===========================================================================
  // 4. GRÁFICO RADAR / ARAÑA (`radar_chart`)
  // ===========================================================================
  static void drawRadarChart(
    Canvas canvas,
    CanvasElement el, {
    required double progress,
    required bool isDarkBg,
  }) {
    final center = Offset(el.x, el.y);
    final r = el.radius;
    final meta = el.meta;
    final axes = (meta['axes'] as List?)?.map((e) => e.toString()).toList() ?? const <String>[];
    final values = (meta['values'] as List?)?.map((e) => (e as num?)?.toDouble() ?? 50.0).toList() ?? const <double>[];
    final maxVal = (meta['max'] as num?)?.toDouble() ?? 100.0;
    final n = math.min(axes.length, values.length);
    if (n < 3) return;

    final webColor = (isDarkBg ? Colors.white : const Color(0xFF94A3B8)).withValues(alpha: 0.30);
    final webPaint = Paint()
      ..color = webColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..isAntiAlias = true;

    // Anillos concéntricos
    for (int ring = 1; ring <= 4; ring++) {
      final rr = r * (ring / 4);
      final p = Path();
      for (int i = 0; i < n; i++) {
        final a = -math.pi / 2 + (2 * math.pi * i) / n;
        final pt = Offset(center.dx + rr * math.cos(a), center.dy + rr * math.sin(a));
        if (i == 0) {
          p.moveTo(pt.dx, pt.dy);
        } else {
          p.lineTo(pt.dx, pt.dy);
        }
      }
      p.close();
      canvas.drawPath(p, webPaint);
    }

    // Radios y etiquetas
    final labelColor = isDarkBg ? Colors.white : const Color(0xFF1E293B);
    final dataPath = Path();
    final dataPts = <Offset>[];
    for (int i = 0; i < n; i++) {
      final a = -math.pi / 2 + (2 * math.pi * i) / n;
      final outer = Offset(center.dx + r * math.cos(a), center.dy + r * math.sin(a));
      canvas.drawLine(center, outer, webPaint);

      final lblPt = Offset(center.dx + (r + 16) * math.cos(a), center.dy + (r + 14) * math.sin(a));
      _paintMiniText(canvas, axes[i], lblPt, color: labelColor, fontSize: 8.5, bold: true);

      final frac = (values[i] / math.max(1.0, maxVal)).clamp(0.05, 1.0) * progress;
      final dp = Offset(center.dx + r * frac * math.cos(a), center.dy + r * frac * math.sin(a));
      dataPts.add(dp);
      if (i == 0) {
        dataPath.moveTo(dp.dx, dp.dy);
      } else {
        dataPath.lineTo(dp.dx, dp.dy);
      }
    }
    dataPath.close();

    canvas.drawPath(
      dataPath,
      Paint()
        ..color = el.color.withValues(alpha: 0.28)
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );
    canvas.drawPath(
      dataPath,
      Paint()
        ..color = el.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true,
    );
    for (final pt in dataPts) {
      canvas.drawCircle(pt, 3.6, Paint()..color = el.color..isAntiAlias = true);
      canvas.drawCircle(pt, 1.6, Paint()..color = Colors.white..isAntiAlias = true);
    }
  }

  // ===========================================================================
  // 5. MEDIDOR / VELOCÍMETRO SEMICIRCULAR (`gauge_meter`)
  // ===========================================================================
  static void drawGaugeMeter(
    Canvas canvas,
    CanvasElement el, {
    required double progress,
    required bool isDarkBg,
  }) {
    final center = Offset(el.x, el.y + el.radius * 0.28);
    final r = el.radius;
    final meta = el.meta;
    final value = (meta['value'] as num?)?.toDouble() ?? 75.0;
    final maxVal = (meta['max'] as num?)?.toDouble() ?? 100.0;
    final unit = (meta['unit'] ?? '%').toString();
    final frac = (value / math.max(0.001, maxVal)).clamp(0.0, 1.0) * progress;

    final arcRect = Rect.fromCircle(center: center, radius: r);
    final strokeW = math.max(10.0, r * 0.22);

    // Pista de fondo
    canvas.drawArc(
      arcRect,
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = (isDarkBg ? Colors.white : const Color(0xFFCBD5E1)).withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true,
    );

    // Arco de progreso animado
    canvas.drawArc(
      arcRect,
      math.pi,
      math.pi * frac,
      false,
      Paint()
        ..color = el.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true,
    );

    // Aguja vectorial
    final needleAngle = math.pi + math.pi * frac;
    final tip = Offset(
      center.dx + (r - strokeW * 0.65) * math.cos(needleAngle),
      center.dy + (r - strokeW * 0.65) * math.sin(needleAngle),
    );
    final needleColor = isDarkBg ? Colors.white : const Color(0xFF0F172A);
    canvas.drawLine(
      center,
      tip,
      Paint()
        ..color = needleColor
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true,
    );
    canvas.drawCircle(center, 5.5, Paint()..color = needleColor..isAntiAlias = true);
    canvas.drawCircle(center, 2.5, Paint()..color = el.color..isAntiAlias = true);

    // Valor central + etiqueta
    _paintMiniText(
      canvas,
      '${_fmtNum(value * progress)}$unit',
      center + Offset(0, -r * 0.32),
      color: needleColor,
      fontSize: 15.0,
      bold: true,
    );
    if (el.label != null && el.label!.isNotEmpty) {
      _paintMiniText(
        canvas,
        el.label!,
        center + const Offset(0, 18),
        color: isDarkBg ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
        fontSize: 10.0,
        bold: true,
      );
    }
  }

  // ===========================================================================
  // 6. GRÁFICO DE DISPERSIÓN + LÍNEA DE TENDENCIA (`scatter_plot`)
  // ===========================================================================
  static void drawScatterPlot(
    Canvas canvas,
    CanvasElement el, {
    required double progress,
    required bool isDarkBg,
  }) {
    final rect = Rect.fromLTWH(el.x, el.y, el.width, el.height);
    final meta = el.meta;
    final rawPts = (meta['points'] as List?) ?? const [];
    final pts = <Offset>[];
    for (final p in rawPts) {
      if (p is List && p.length >= 2) {
        final x = (p[0] as num?)?.toDouble();
        final y = (p[1] as num?)?.toDouble();
        if (x != null && y != null) pts.add(Offset(x, y));
      } else if (p is Map) {
        final x = (p['x'] as num?)?.toDouble();
        final y = (p['y'] as num?)?.toDouble();
        if (x != null && y != null) pts.add(Offset(x, y));
      }
    }
    if (pts.isEmpty) return;

    final plot = Rect.fromLTRB(rect.left + 26, rect.top + 12, rect.right - 14, rect.bottom - 20);
    final minX = pts.map((p) => p.dx).reduce(math.min);
    final maxX = pts.map((p) => p.dx).reduce(math.max);
    final minY = pts.map((p) => p.dy).reduce(math.min);
    final maxY = pts.map((p) => p.dy).reduce(math.max);
    final dxSpan = math.max(1.0, (maxX - minX) * 1.15);
    final dySpan = math.max(1.0, (maxY - minY) * 1.15);

    Offset toCanvas(Offset p) => Offset(
          plot.left + ((p.dx - minX) / dxSpan) * plot.width + 6,
          plot.bottom - ((p.dy - minY) / dySpan) * plot.height - 4,
        );

    final axisColor = isDarkBg ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    final axisPaint = Paint()
      ..color = axisColor
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    canvas.drawLine(Offset(plot.left, plot.bottom), Offset(plot.right, plot.bottom), axisPaint);
    canvas.drawLine(Offset(plot.left, plot.bottom), Offset(plot.left, plot.top), axisPaint);

    // Línea de tendencia por mínimos cuadrados si hay >= 2 puntos
    if (pts.length >= 2 && meta['trendline'] != false) {
      final meanX = pts.fold<double>(0, (s, p) => s + p.dx) / pts.length;
      final meanY = pts.fold<double>(0, (s, p) => s + p.dy) / pts.length;
      double numSum = 0;
      double denSum = 0;
      for (final p in pts) {
        numSum += (p.dx - meanX) * (p.dy - meanY);
        denSum += (p.dx - meanX) * (p.dx - meanX);
      }
      if (denSum > 0.0001) {
        final m = numSum / denSum;
        final b = meanY - m * meanX;
        final p1 = toCanvas(Offset(minX, m * minX + b));
        final p2 = Offset.lerp(p1, toCanvas(Offset(maxX, m * maxX + b)), progress)!;
        canvas.drawLine(
          p1,
          p2,
          Paint()
            ..color = const Color(0xFFEF4444).withValues(alpha: 0.78)
            ..strokeWidth = 2.0
            ..strokeCap = StrokeCap.round
            ..isAntiAlias = true,
        );
      }
    }

    for (int i = 0; i < pts.length; i++) {
      final c = toCanvas(pts[i]);
      final localT = ((progress * pts.length) - i * 0.4).clamp(0.0, 1.0);
      if (localT <= 0) continue;
      canvas.drawCircle(c, 6.0 * localT, Paint()..color = el.color.withValues(alpha: 0.22)..isAntiAlias = true);
      canvas.drawCircle(c, 3.8 * localT, Paint()..color = el.color..isAntiAlias = true);
    }
  }

  // ===========================================================================
  // 7. BARRAS HORIZONTALES DE PROGRESO / RANKING (`progress_bars`)
  // ===========================================================================
  static void drawProgressBars(
    Canvas canvas,
    CanvasElement el, {
    required double progress,
    required bool isDarkBg,
  }) {
    final rect = Rect.fromLTWH(el.x, el.y, el.width, el.height);
    final items = (el.meta['items'] as List?)?.whereType<Map>().toList() ?? const <Map>[];
    if (items.isEmpty) return;

    final maxVal = (el.meta['max'] as num?)?.toDouble() ??
        items.map((m) => (m['value'] as num?)?.toDouble() ?? 100.0).fold<double>(100.0, math.max);
    final unit = (el.meta['unit'] ?? '%').toString();
    final count = items.length.clamp(1, 6);
    final rowH = rect.height / count;
    final labelW = math.min(96.0, rect.width * 0.30);
    final barLeft = rect.left + labelW + 8;
    final barMaxW = math.max(40.0, rect.width - labelW - 52);
    final textColor = isDarkBg ? Colors.white : const Color(0xFF1E293B);

    for (int i = 0; i < count; i++) {
      final item = items[i];
      final lbl = (item['label'] ?? 'Item ${i + 1}').toString();
      final val = (item['value'] as num?)?.toDouble() ?? 0.0;
      final frac = (val / math.max(0.001, maxVal)).clamp(0.0, 1.0) * progress;
      final color = EasyJsonNormalizer.parseFlexibleColor(
        item['color'],
        _seriesPalette[i % _seriesPalette.length],
      );
      final cy = rect.top + i * rowH + rowH / 2;
      final barH = math.min(14.0, rowH * 0.46);

      _paintMiniText(
        canvas,
        lbl,
        Offset(rect.left + labelW / 2, cy),
        color: textColor,
        fontSize: 9.5,
        bold: item['highlighted'] == true,
      );

      final track = RRect.fromRectAndRadius(
        Rect.fromLTWH(barLeft, cy - barH / 2, barMaxW, barH),
        Radius.circular(barH / 2),
      );
      canvas.drawRRect(
        track,
        Paint()
          ..color = (isDarkBg ? Colors.white : const Color(0xFFE2E8F0)).withValues(alpha: isDarkBg ? 0.16 : 0.9)
          ..isAntiAlias = true,
      );

      final fillW = math.max(barH, barMaxW * frac);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(barLeft, cy - barH / 2, fillW, barH),
          Radius.circular(barH / 2),
        ),
        Paint()..color = color..isAntiAlias = true,
      );

      _paintMiniText(
        canvas,
        '${_fmtNum(val)}$unit',
        Offset(barLeft + barMaxW + 22, cy),
        color: color,
        fontSize: 9.0,
        bold: true,
      );
    }
  }

  // ===========================================================================
  // 8. GRÁFICO DE DONA MODERNA (`donut_chart`)
  // ===========================================================================
  static void drawDonutChart(
    Canvas canvas,
    CanvasElement el, {
    required double progress,
    required bool isDarkBg,
  }) {
    final center = Offset(el.x, el.y);
    final r = el.radius;
    final slices = (el.meta['slices'] as List?)?.whereType<Map>().toList() ?? const <Map>[];
    if (slices.isEmpty) return;

    final total = slices.fold<double>(0.0, (s, e) => s + ((e['value'] as num?)?.toDouble().abs() ?? 0.0));
    if (total <= 0) return;

    final strokeW = math.max(12.0, r * 0.34);
    final arcRect = Rect.fromCircle(center: center, radius: r - strokeW / 2);
    double start = -math.pi / 2;

    for (int i = 0; i < slices.length; i++) {
      final s = slices[i];
      final val = ((s['value'] as num?)?.toDouble().abs() ?? 0.0);
      final sweep = (val / total) * 2 * math.pi * progress;
      final color = EasyJsonNormalizer.parseFlexibleColor(
        s['color'],
        _seriesPalette[i % _seriesPalette.length],
      );
      canvas.drawArc(
        arcRect,
        start,
        math.max(0.02, sweep - 0.03),
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = s['highlighted'] == true ? strokeW * 1.14 : strokeW
          ..strokeCap = StrokeCap.butt
          ..isAntiAlias = true,
      );
      start += sweep;
    }

    final centerText = (el.meta['centerLabel'] ?? el.label ?? '100%').toString();
    _paintMiniText(
      canvas,
      centerText,
      center,
      color: isDarkBg ? Colors.white : const Color(0xFF0F172A),
      fontSize: 12.0,
      bold: true,
    );

    // Leyenda compacta a la derecha
    final legX = center.dx + r + 24;
    final legStartY = center.dy - (slices.length * 15.0) / 2 + 8;
    for (int i = 0; i < slices.length; i++) {
      final s = slices[i];
      final val = ((s['value'] as num?)?.toDouble().abs() ?? 0.0);
      final pct = (val / total * 100).round();
      final color = EasyJsonNormalizer.parseFlexibleColor(
        s['color'],
        _seriesPalette[i % _seriesPalette.length],
      );
      final ly = legStartY + i * 16.0;
      canvas.drawCircle(Offset(legX, ly), 4.0, Paint()..color = color..isAntiAlias = true);
      _paintMiniText(
        canvas,
        '${s['label'] ?? ''} ($pct%)',
        Offset(legX + 46, ly),
        color: isDarkBg ? Colors.white : const Color(0xFF1E293B),
        fontSize: 8.8,
        bold: s['highlighted'] == true,
      );
    }
  }

  // ===========================================================================
  // HELPERS DE TRAZADO SUAVE
  // ===========================================================================
  static Path _buildSmoothPath(List<Offset> pts, {required bool smooth}) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    if (!smooth || pts.length < 3) {
      for (int i = 1; i < pts.length; i++) {
        path.lineTo(pts[i].dx, pts[i].dy);
      }
      return path;
    }
    for (int i = 0; i < pts.length - 1; i++) {
      final p0 = pts[i];
      final p1 = pts[i + 1];
      final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
      if (i == 0) {
        path.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
      } else {
        path.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
      }
    }
    path.lineTo(pts.last.dx, pts.last.dy);
    return path;
  }

  static void _drawEndpointDot(Canvas canvas, Offset c, Color color, {required bool hollow}) {
    canvas.drawCircle(c, 5.2, Paint()..color = hollow ? Colors.white : color..isAntiAlias = true);
    canvas.drawCircle(
      c,
      5.2,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..isAntiAlias = true,
    );
  }

  static void _paintTag(Canvas canvas, String text, Offset center, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(color: Colors.white, fontSize: 8.2, fontWeight: FontWeight.w800),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 110);
    final rect = Rect.fromCenter(center: center, width: tp.width + 10, height: tp.height + 5);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(999)),
      Paint()..color = color..isAntiAlias = true,
    );
    tp.paint(canvas, Offset(rect.center.dx - tp.width / 2, rect.center.dy - tp.height / 2));
  }

  static void _paintMiniText(
    Canvas canvas,
    String text,
    Offset center, {
    required Color color,
    double fontSize = 8.5,
    bool bold = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: 96);
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  static double _niceStep(double span, int targetTicks) {
    final raw = span / math.max(1, targetTicks);
    if (raw <= 0.5) return 0.5;
    if (raw <= 1) return 1;
    if (raw <= 2) return 2;
    if (raw <= 5) return 5;
    if (raw <= 10) return 10;
    return (raw / 10).ceil() * 10.0;
  }

  static String _fmtNum(double v) {
    if ((v - v.roundToDouble()).abs() < 0.01) return v.round().toString();
    return v.toStringAsFixed(1);
  }
}
