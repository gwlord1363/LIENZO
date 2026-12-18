import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/ai_response_model.dart';
import '../utils/easy_json_normalizer.dart';

/// Pintor vectorial modular de **25 herramientas STEM, lógicas y científicas**
/// diseñadas para el lienzo 1:1 (400×400) y editables cuadro a cuadro sin
/// ocupar espacio en assets binarios (código Dart puro vectorial).
class StemToolPainter {
  static const Set<String> supportedElementTypes = {
    'matrix_math',
    'equation_steps',
    'unit_circle',
    'box_plot',
    'histogram',
    'probability_tree',
    'fraction_bars',
    'abacus',
    'clock_angle',
    'free_body',
    'circuit_diagram',
    'wave_plot',
    'optics_lens',
    'projectile_motion',
    'energy_bars',
    'bohr_atom',
    'molecule_view',
    'ph_scale',
    'lab_beaker',
    'punnett_square',
    'cell_diagram',
    'flowchart_diagram',
    'swot_matrix',
    'memory_array',
    'aspa_table',
  };

  static bool handles(String type) => supportedElementTypes.contains(type);

  static void paint(
    Canvas canvas,
    CanvasElement el, {
    required double phase,
    required double entryT,
    bool isDarkBg = false,
  }) {
    final rect = Rect.fromLTWH(el.x, el.y, el.width, el.height);
    if (rect.width <= 12 || rect.height <= 12) return;
    final t = entryT.clamp(0.0, 1.0);

    switch (el.type) {
      case 'matrix_math':
        _paintMatrixMath(canvas, rect, el, t, isDarkBg);
        break;
      case 'equation_steps':
        _paintEquationSteps(canvas, rect, el, t, isDarkBg);
        break;
      case 'unit_circle':
        _paintUnitCircle(canvas, rect, el, t, isDarkBg);
        break;
      case 'box_plot':
        _paintBoxPlot(canvas, rect, el, t, isDarkBg);
        break;
      case 'histogram':
        _paintHistogram(canvas, rect, el, t, isDarkBg);
        break;
      case 'probability_tree':
        _paintProbabilityTree(canvas, rect, el, t, isDarkBg);
        break;
      case 'fraction_bars':
        _paintFractionBars(canvas, rect, el, t, isDarkBg);
        break;
      case 'abacus':
        _paintAbacus(canvas, rect, el, t, isDarkBg);
        break;
      case 'clock_angle':
        _paintClockAngle(canvas, rect, el, t, isDarkBg);
        break;
      case 'free_body':
        _paintFreeBody(canvas, rect, el, t, isDarkBg);
        break;
      case 'circuit_diagram':
        _paintCircuit(canvas, rect, el, phase, t, isDarkBg);
        break;
      case 'wave_plot':
        _paintWave(canvas, rect, el, phase, t, isDarkBg);
        break;
      case 'optics_lens':
        _paintOptics(canvas, rect, el, t, isDarkBg);
        break;
      case 'projectile_motion':
        _paintProjectile(canvas, rect, el, phase, t, isDarkBg);
        break;
      case 'energy_bars':
        _paintEnergyBars(canvas, rect, el, t, isDarkBg);
        break;
      case 'bohr_atom':
        _paintBohrAtom(canvas, rect, el, phase, t, isDarkBg);
        break;
      case 'molecule_view':
        _paintMolecule(canvas, rect, el, t, isDarkBg);
        break;
      case 'ph_scale':
        _paintPhScale(canvas, rect, el, t, isDarkBg);
        break;
      case 'lab_beaker':
        _paintLabBeaker(canvas, rect, el, phase, t, isDarkBg);
        break;
      case 'punnett_square':
        _paintPunnett(canvas, rect, el, t, isDarkBg);
        break;
      case 'cell_diagram':
        _paintCellDiagram(canvas, rect, el, phase, t, isDarkBg);
        break;
      case 'flowchart_diagram':
        _paintFlowchart(canvas, rect, el, t, isDarkBg);
        break;
      case 'swot_matrix':
        _paintSwot(canvas, rect, el, t, isDarkBg);
        break;
      case 'memory_array':
        _paintMemoryArray(canvas, rect, el, phase, t, isDarkBg);
        break;
      case 'aspa_table':
        _paintAspaTable(canvas, rect, el, phase, t, isDarkBg);
        break;
    }
  }

  // ===========================================================================
  // 1. MATRIX MATH (`matrix_math`): [A] op [B] = [C] o determinante |A|
  // ===========================================================================
  static void _paintMatrixMath(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final cardBg = _drawCardShell(canvas, rect, isDarkBg, accent: el.color);
    final inner = cardBg.deflate(12);
    final ink = isDarkBg ? Colors.white : const Color(0xFF0F172A);
    final isDet = m['determinant'] == true;
    final op = (m['op'] ?? '').toString();
    final matrices = <List<List<String>>>[];
    final names = <String>[];

    List<List<String>> parseMat(dynamic raw) {
      if (raw is! List) return const [];
      return raw
          .whereType<List>()
          .map((row) => row.map((v) => v.toString()).toList())
          .toList();
    }

    if (m['matrices'] is List && (m['matrices'] as List).isNotEmpty) {
      for (final item in (m['matrices'] as List)) {
        if (item is Map) {
          matrices.add(parseMat(item['rows'] ?? item['values'] ?? item['data']));
          names.add((item['name'] ?? '').toString());
        } else if (item is List) {
          matrices.add(parseMat(item));
          names.add('');
        }
      }
    } else {
      final a = parseMat(m['rows'] ?? m['a'] ?? m['values'] ?? [[1, 2], [3, 4]]);
      matrices.add(a);
      names.add((m['name'] ?? (isDet ? 'det(A)' : 'A')).toString());
      if (m['b'] is List) {
        matrices.add(parseMat(m['b']));
        names.add((m['nameB'] ?? 'B').toString());
      }
      if (m['c'] is List) {
        matrices.add(parseMat(m['c']));
        names.add((m['nameC'] ?? 'C').toString());
      }
    }

    final hiRow = _toInt(m['highlightRow'], -1);
    final hiCol = _toInt(m['highlightCol'], -1);
    final hiDiag = m['highlightDiagonal'] == true;

    final count = matrices.length.clamp(1, 3);
    final opSlots = count - 1;
    final opW = 24.0;
    final matW = (inner.width - opSlots * opW) / count;
    final matH = math.min(inner.height - 26, 170.0);
    final topY = inner.center.dy - matH / 2 + 8;

    for (int idx = 0; idx < count; idx++) {
      final mat = matrices[idx];
      if (mat.isEmpty) continue;
      final mx = inner.left + idx * (matW + opW);
      final mRect = Rect.fromLTWH(mx + 4, topY, matW - 8, matH);

      if (names[idx].isNotEmpty) {
        _drawText(
          canvas,
          names[idx],
          Offset(mRect.center.dx, mRect.top - 14),
          color: el.color,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          maxWidth: mRect.width,
        );
      }

      // Corchetes o barras de determinante
      final bPaint = Paint()
        ..color = ink
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke
        ..isAntiAlias = true;
      final cap = isDet ? 0.0 : 8.0;
      final leftPath = Path()
        ..moveTo(mRect.left + cap, mRect.top)
        ..lineTo(mRect.left, mRect.top)
        ..lineTo(mRect.left, mRect.bottom)
        ..lineTo(mRect.left + cap, mRect.bottom);
      final rightPath = Path()
        ..moveTo(mRect.right - cap, mRect.top)
        ..lineTo(mRect.right, mRect.top)
        ..lineTo(mRect.right, mRect.bottom)
        ..lineTo(mRect.right - cap, mRect.bottom);
      canvas.drawPath(leftPath, bPaint);
      canvas.drawPath(rightPath, bPaint);

      final rows = mat.length;
      final cols = mat.fold<int>(1, (mxC, r) => math.max(mxC, r.length));
      final cellW = (mRect.width - 14) / cols;
      final cellH = (mRect.height - 10) / rows;

      for (int r = 0; r < rows; r++) {
        for (int c = 0; c < mat[r].length; c++) {
          final cx = mRect.left + 7 + (c + 0.5) * cellW;
          final cy = mRect.top + 5 + (r + 0.5) * cellH;
          final cellRect = Rect.fromCenter(
            center: Offset(cx, cy),
            width: cellW - 4,
            height: cellH - 4,
          );
          final isHighlighted =
              (idx == 0 && (r == hiRow || c == hiCol || (hiDiag && r == c)));
          if (isHighlighted) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(cellRect, const Radius.circular(6)),
              Paint()..color = el.color.withValues(alpha: 0.22 * t),
            );
          }
          _drawText(
            canvas,
            mat[r][c],
            Offset(cx, cy),
            color: isHighlighted ? el.color : ink,
            fontSize: math.min(15.0, math.min(cellW, cellH) * 0.45),
            fontWeight: isHighlighted ? FontWeight.w800 : FontWeight.w700,
            maxWidth: cellW - 2,
          );
        }
      }

      if (idx < count - 1) {
        final sym = idx == count - 2 && count == 3
            ? '='
            : (op.isNotEmpty ? op : (count == 2 ? '=' : '×'));
        _drawText(
          canvas,
          sym,
          Offset(mx + matW + opW / 2, mRect.center.dy),
          color: el.color,
          fontSize: 16,
          fontWeight: FontWeight.w900,
          maxWidth: opW,
        );
      }
    }
  }

  // ===========================================================================
  // 2. EQUATION STEPS (`equation_steps`): despeje algebraico en cascada
  // ===========================================================================
  static void _paintEquationSteps(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawCardShell(canvas, rect, isDarkBg, accent: el.color);
    final rawSteps = (m['steps'] as List?) ?? const [];
    final steps = <Map<String, String>>[];
    for (final s in rawSteps) {
      if (s is Map) {
        steps.add({
          'eq': (s['eq'] ?? s['expr'] ?? s['text'] ?? '').toString(),
          'op': (s['op'] ?? s['note'] ?? s['hint'] ?? '').toString(),
        });
      } else {
        steps.add({'eq': s.toString(), 'op': ''});
      }
    }
    if (steps.isEmpty) {
      steps.addAll(const [
        {'eq': '2x + 6 = 14', 'op': 'Restar 6'},
        {'eq': '2x = 8', 'op': 'Dividir entre 2'},
        {'eq': 'x = 4', 'op': 'Solución'},
      ]);
    }

    final count = steps.length.clamp(1, 6);
    final inner = card.deflate(12);
    final rowH = inner.height / count;
    final boxH = math.min(34.0, rowH - 12.0);
    final hiIdx = _toInt(m['highlight'], count - 1);

    for (int i = 0; i < count; i++) {
      final stepT = ((t * count) - i * 0.55).clamp(0.0, 1.0);
      if (stepT <= 0.02) continue;
      final cy = inner.top + (i + 0.5) * rowH;
      final isHi = i == hiIdx;
      final hasOp = steps[i]['op']!.isNotEmpty;
      final eqW = hasOp ? inner.width * 0.62 : inner.width - 34;
      final eqRect = Rect.fromLTWH(inner.left + 28, cy - boxH / 2, eqW - 28, boxH);

      // Número de paso
      final badgeColor = isHi ? const Color(0xFF10B981) : el.color;
      canvas.drawCircle(
        Offset(inner.left + 12, cy),
        10,
        Paint()..color = badgeColor.withValues(alpha: stepT),
      );
      _drawText(
        canvas,
        '${i + 1}',
        Offset(inner.left + 12, cy),
        color: Colors.white,
        fontSize: 10,
        fontWeight: FontWeight.w800,
      );

      // Tarjeta de ecuación
      final rrect = RRect.fromRectAndRadius(eqRect, const Radius.circular(8));
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = (isHi
                  ? const Color(0xFF10B981).withValues(alpha: 0.16)
                  : (isDarkBg ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC)))
              .withValues(alpha: stepT),
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = (isHi ? const Color(0xFF10B981) : el.color.withValues(alpha: 0.45))
              .withValues(alpha: stepT)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isHi ? 1.8 : 1.1,
      );
      _drawText(
        canvas,
        steps[i]['eq']!,
        eqRect.center,
        color: isHi
            ? (isDarkBg ? const Color(0xFF6EE7B7) : const Color(0xFF047857))
            : (isDarkBg ? Colors.white : const Color(0xFF0F172A)),
        fontSize: 12.5,
        fontWeight: FontWeight.w800,
        maxWidth: eqRect.width - 10,
      );

      // Nota de operación al costado
      if (hasOp) {
        final opRect = Rect.fromLTWH(
          eqRect.right + 8,
          cy - boxH / 2 + 2,
          inner.right - eqRect.right - 8,
          boxH - 4,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(opRect, const Radius.circular(999)),
          Paint()..color = el.color.withValues(alpha: 0.14 * stepT),
        );
        _drawText(
          canvas,
          steps[i]['op']!,
          opRect.center,
          color: isDarkBg ? const Color(0xFF93C5FD) : el.color,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          maxWidth: opRect.width - 8,
        );
      }

      // Flecha hacia el siguiente paso
      if (i < count - 1) {
        final ay1 = eqRect.bottom + 1.5;
        final ay2 = inner.top + (i + 1.5) * rowH - boxH / 2 - 2;
        if (ay2 > ay1 + 2) {
          _drawArrowLine(
            canvas,
            Offset(eqRect.center.dx, ay1),
            Offset(eqRect.center.dx, ay2),
            el.color.withValues(alpha: 0.55 * stepT),
            strokeWidth: 1.5,
            headSize: 4.5,
          );
        }
      }
    }
  }

  // ===========================================================================
  // 3. UNIT CIRCLE (`unit_circle`): trigonometría interactiva sin/cos/tan
  // ===========================================================================
  static void _paintUnitCircle(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawCardShell(canvas, rect, isDarkBg, accent: el.color);
    final deg = _toDouble(m['angle'] ?? m['deg'], 45.0);
    final rad = deg * math.pi / 180.0 * t;
    final ink = isDarkBg ? Colors.white : const Color(0xFF0F172A);
    final muted = isDarkBg ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    final cx = card.center.dx;
    final cy = card.center.dy + 4;
    final radius = math.min(card.width, card.height) * 0.34;

    // Ejes X e Y
    final axisPaint = Paint()
      ..color = muted.withValues(alpha: 0.55)
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(cx - radius - 22, cy), Offset(cx + radius + 22, cy), axisPaint);
    canvas.drawLine(Offset(cx, cy - radius - 18), Offset(cx, cy + radius + 18), axisPaint);

    // Circunferencia unitaria
    canvas.drawCircle(
      Offset(cx, cy),
      radius,
      Paint()
        ..color = el.color.withValues(alpha: 0.10)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      Offset(cx, cy),
      radius,
      Paint()
        ..color = el.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..isAntiAlias = true,
    );

    // Etiquetas de cuadrantes y 1/-1
    _drawText(canvas, '1', Offset(cx + radius + 10, cy + 9), color: muted, fontSize: 9);
    _drawText(canvas, '-1', Offset(cx - radius - 12, cy + 9), color: muted, fontSize: 9);
    _drawText(canvas, '1', Offset(cx + 10, cy - radius - 9), color: muted, fontSize: 9);
    _drawText(canvas, '-1', Offset(cx + 12, cy + radius + 9), color: muted, fontSize: 9);

    final cosV = math.cos(rad);
    final sinV = math.sin(rad);
    final px = cx + cosV * radius;
    final py = cy - sinV * radius;

    // Arco del ángulo
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: radius * 0.28),
      0,
      -rad,
      true,
      Paint()..color = const Color(0xFFF59E0B).withValues(alpha: 0.25),
    );
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: radius * 0.28),
      0,
      -rad,
      false,
      Paint()
        ..color = const Color(0xFFF59E0B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // Proyección cos (azul)
    canvas.drawLine(
      Offset(cx, cy),
      Offset(px, cy),
      Paint()
        ..color = const Color(0xFF2563EB)
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round,
    );
    // Proyección sin (rojo)
    canvas.drawLine(
      Offset(px, cy),
      Offset(px, py),
      Paint()
        ..color = const Color(0xFFEF4444)
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round,
    );
    // Radio (hipotenusa = 1)
    canvas.drawLine(
      Offset(cx, cy),
      Offset(px, py),
      Paint()
        ..color = ink
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(Offset(px, py), 4.5, Paint()..color = el.color);
    canvas.drawCircle(
      Offset(px, py),
      4.5,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Etiquetas sin / cos / ángulo
    _drawText(
      canvas,
      'θ=${deg.toStringAsFixed(0)}°',
      Offset(card.left + 44, card.top + 16),
      color: const Color(0xFFD97706),
      fontSize: 10.5,
      fontWeight: FontWeight.w800,
    );
    _drawText(
      canvas,
      'cos=${math.cos(deg * math.pi / 180).toStringAsFixed(2)}',
      Offset(card.center.dx, card.top + 16),
      color: const Color(0xFF2563EB),
      fontSize: 10.5,
      fontWeight: FontWeight.w800,
    );
    _drawText(
      canvas,
      'sin=${math.sin(deg * math.pi / 180).toStringAsFixed(2)}',
      Offset(card.right - 48, card.top + 16),
      color: const Color(0xFFEF4444),
      fontSize: 10.5,
      fontWeight: FontWeight.w800,
    );
  }

  // ===========================================================================
  // 4. BOX PLOT (`box_plot`): diagrama de caja y bigotes estadístico
  // ===========================================================================
  static void _paintBoxPlot(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawCardShell(canvas, rect, isDarkBg, accent: el.color);
    final rawSeries = (m['series'] as List?) ??
        [
          {
            'label': m['label'] ?? 'Datos',
            'min': m['min'] ?? 10,
            'q1': m['q1'] ?? 25,
            'median': m['median'] ?? 40,
            'q3': m['q3'] ?? 60,
            'max': m['max'] ?? 85,
          }
        ];
    final series = rawSeries.whereType<Map>().toList();
    if (series.isEmpty) return;

    double gMin = double.infinity;
    double gMax = double.negativeInfinity;
    for (final s in series) {
      gMin = math.min(gMin, _toDouble(s['min'], 0));
      gMax = math.max(gMax, _toDouble(s['max'], 100));
    }
    if ((gMax - gMin).abs() < 1e-6) {
      gMin -= 1;
      gMax += 1;
    }
    final padSpan = (gMax - gMin) * 0.08;
    gMin -= padSpan;
    gMax += padSpan;

    final leftPad = 62.0;
    final rightPad = 18.0;
    final plotLeft = card.left + leftPad;
    final plotRight = card.right - rightPad;
    final axisY = card.bottom - 24;
    final muted = isDarkBg ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final ink = isDarkBg ? Colors.white : const Color(0xFF0F172A);

    double mapX(double v) =>
        plotLeft + ((v - gMin) / (gMax - gMin)) * (plotRight - plotLeft);

    // Eje horizontal graduado
    canvas.drawLine(
      Offset(plotLeft, axisY),
      Offset(plotRight, axisY),
      Paint()
        ..color = muted
        ..strokeWidth = 1.3,
    );
    for (int i = 0; i <= 4; i++) {
      final v = gMin + (gMax - gMin) * (i / 4);
      final x = mapX(v);
      canvas.drawLine(Offset(x, axisY - 3), Offset(x, axisY + 3), Paint()..color = muted);
      _drawText(canvas, _fmtNum(v), Offset(x, axisY + 11), color: muted, fontSize: 9);
    }

    final usableH = axisY - card.top - 16;
    final rowH = usableH / series.length;
    final boxH = math.min(34.0, rowH * 0.56);

    for (int i = 0; i < series.length; i++) {
      final s = series[i];
      final cy = card.top + 12 + (i + 0.5) * rowH;
      final color = s['color'] != null
          ? parseHexColor(s['color'], el.color)
          : EasyJsonNormalizer.harmonicPalette[i % EasyJsonNormalizer.harmonicPalette.length];

      final xMin = mapX(_toDouble(s['min'], gMin));
      final xQ1 = mapX(_toDouble(s['q1'], gMin));
      final xMed = mapX(_toDouble(s['median'], (gMin + gMax) / 2));
      final xQ3 = mapX(_toDouble(s['q3'], gMax));
      final xMax = mapX(_toDouble(s['max'], gMax));

      _drawText(
        canvas,
        (s['label'] ?? 'S${i + 1}').toString(),
        Offset(card.left + leftPad * 0.48, cy),
        color: ink,
        fontSize: 10,
        fontWeight: FontWeight.w700,
        maxWidth: leftPad - 10,
      );

      final wPaint = Paint()
        ..color = color
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      // Bigotes
      canvas.drawLine(Offset(xMin, cy), Offset(xQ1, cy), wPaint);
      canvas.drawLine(Offset(xQ3, cy), Offset(xMax, cy), wPaint);
      canvas.drawLine(Offset(xMin, cy - boxH * 0.3), Offset(xMin, cy + boxH * 0.3), wPaint);
      canvas.drawLine(Offset(xMax, cy - boxH * 0.3), Offset(xMax, cy + boxH * 0.3), wPaint);

      // Caja Q1..Q3
      final boxRect = Rect.fromLTRB(xQ1, cy - boxH / 2, xQ3, cy + boxH / 2);
      canvas.drawRRect(
        RRect.fromRectAndRadius(boxRect, const Radius.circular(5)),
        Paint()..color = color.withValues(alpha: 0.24 * t),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(boxRect, const Radius.circular(5)),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );

      // Mediana
      canvas.drawLine(
        Offset(xMed, cy - boxH / 2),
        Offset(xMed, cy + boxH / 2),
        Paint()
          ..color = const Color(0xFFEF4444)
          ..strokeWidth = 2.8,
      );
      _drawText(
        canvas,
        'Me=${_fmtNum(_toDouble(s['median'], 0))}',
        Offset(xMed, cy - boxH / 2 - 9),
        color: const Color(0xFFEF4444),
        fontSize: 8.5,
        fontWeight: FontWeight.w800,
      );
    }
  }

  // ===========================================================================
  // 5. HISTOGRAM (`histogram`): frecuencias continuas + polígono opcional
  // ===========================================================================
  static void _paintHistogram(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawCardShell(canvas, rect, isDarkBg, accent: el.color);
    final rawBins = (m['bins'] as List?) ?? const [];
    final bins = <Map<String, dynamic>>[];
    for (final b in rawBins) {
      if (b is Map) {
        bins.add(Map<String, dynamic>.from(b));
      }
    }
    if (bins.isEmpty) return;

    final maxVal = bins.fold<double>(
      1.0,
      (mx, b) => math.max(mx, _toDouble(b['value'] ?? b['freq'] ?? b['count'], 0)),
    );
    final plot = Rect.fromLTRB(card.left + 34, card.top + 18, card.right - 14, card.bottom - 28);
    final muted = isDarkBg ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final ink = isDarkBg ? Colors.white : const Color(0xFF0F172A);

    // Ejes
    final axisP = Paint()
      ..color = muted
      ..strokeWidth = 1.3;
    canvas.drawLine(plot.bottomLeft, plot.bottomRight, axisP);
    canvas.drawLine(plot.topLeft, plot.bottomLeft, axisP);

    final binW = plot.width / bins.length;
    final polyPoints = <Offset>[];
    for (int i = 0; i < bins.length; i++) {
      final v = _toDouble(bins[i]['value'] ?? bins[i]['freq'] ?? bins[i]['count'], 0);
      final bh = (v / maxVal) * plot.height * t;
      final bx = plot.left + i * binW;
      final bRect = Rect.fromLTWH(bx, plot.bottom - bh, binW, bh);
      canvas.drawRect(bRect, Paint()..color = el.color.withValues(alpha: 0.72));
      canvas.drawRect(
        bRect,
        Paint()
          ..color = isDarkBg ? const Color(0xFF0F172A) : Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      polyPoints.add(Offset(bRect.center.dx, bRect.top));

      _drawText(
        canvas,
        _fmtNum(v),
        Offset(bRect.center.dx, bRect.top - 8),
        color: ink,
        fontSize: 9,
        fontWeight: FontWeight.w800,
      );
      _drawText(
        canvas,
        (bins[i]['label'] ?? '${i + 1}').toString(),
        Offset(bRect.center.dx, plot.bottom + 12),
        color: muted,
        fontSize: 8.5,
        maxWidth: binW - 2,
      );
    }

    if (m['polygon'] == true && polyPoints.length >= 2) {
      final path = Path()..moveTo(polyPoints.first.dx, polyPoints.first.dy);
      for (int i = 1; i < polyPoints.length; i++) {
        path.lineTo(polyPoints[i].dx, polyPoints[i].dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFFF59E0B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..isAntiAlias = true,
      );
      for (final p in polyPoints) {
        canvas.drawCircle(p, 3.2, Paint()..color = const Color(0xFFF59E0B));
      }
    }
  }

  // ===========================================================================
  // 6. PROBABILITY TREE (`probability_tree`): árbol jerárquico con pesos
  // ===========================================================================
  static void _paintProbabilityTree(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawCardShell(canvas, rect, isDarkBg, accent: el.color);
    final inner = card.deflate(14);
    final rootLabel = (m['root'] ?? 'Inicio').toString();
    final branches = ((m['branches'] as List?) ?? const []).whereType<Map>().toList();
    if (branches.isEmpty) return;

    final ink = isDarkBg ? Colors.white : const Color(0xFF0F172A);
    final hasLevel2 = branches.any((b) => b['children'] is List && (b['children'] as List).isNotEmpty);

    final x0 = inner.left + 28;
    final x1 = hasLevel2 ? inner.left + inner.width * 0.44 : inner.right - 46;
    final x2 = inner.right - 42;
    final rootPos = Offset(x0, inner.center.dy);

    // Contar hojas totales para espaciar uniformemente
    int totalLeaves = 0;
    for (final b in branches) {
      final kids = (b['children'] as List?)?.whereType<Map>().toList() ?? const [];
      totalLeaves += math.max(1, kids.length);
    }

    final leafGap = inner.height / math.max(1, totalLeaves);
    int leafCursor = 0;

    for (int i = 0; i < branches.length; i++) {
      final b = branches[i];
      final color = EasyJsonNormalizer.harmonicPalette[i % EasyJsonNormalizer.harmonicPalette.length];
      final kids = (b['children'] as List?)?.whereType<Map>().toList() ?? const [];
      final span = math.max(1, kids.length);
      final y1 = inner.top + (leafCursor + span / 2) * leafGap;
      final p1 = Offset(x1, y1);

      // Rama raíz -> nivel 1
      _drawArrowLine(canvas, rootPos + const Offset(22, 0), p1 - const Offset(24, 0), color, strokeWidth: 1.8, headSize: 5);
      final prob1 = (b['prob'] ?? b['p'] ?? b['weight'] ?? '').toString();
      if (prob1.isNotEmpty) {
        final mid = Offset.lerp(rootPos, p1, 0.52)! + const Offset(0, -9);
        _drawText(canvas, prob1, mid, color: color, fontSize: 9.5, fontWeight: FontWeight.w800);
      }

      // Hijos nivel 2
      if (kids.isNotEmpty) {
        for (int j = 0; j < kids.length; j++) {
          final k = kids[j];
          final y2 = inner.top + (leafCursor + j + 0.5) * leafGap;
          final p2 = Offset(x2, y2);
          _drawArrowLine(canvas, p1 + const Offset(24, 0), p2 - const Offset(26, 0), color.withValues(alpha: 0.8), strokeWidth: 1.5, headSize: 4.5);
          final prob2 = (k['prob'] ?? k['p'] ?? k['weight'] ?? '').toString();
          if (prob2.isNotEmpty) {
            final mid = Offset.lerp(p1, p2, 0.48)! + const Offset(0, -8);
            _drawText(canvas, prob2, mid, color: ink, fontSize: 8.5, fontWeight: FontWeight.w700);
          }
          _drawNodePill(canvas, p2, (k['label'] ?? '').toString(), color, isDarkBg, width: 64, height: 22);
        }
      }
      leafCursor += span;
      _drawNodePill(canvas, p1, (b['label'] ?? '').toString(), color, isDarkBg, width: 62, height: 24);
    }

    _drawNodePill(canvas, rootPos, rootLabel, el.color, isDarkBg, width: 54, height: 26, filled: true);
  }

  // ===========================================================================
  // 7. FRACTION BARS (`fraction_bars`): barras comparativas de fracciones
  // ===========================================================================
  static void _paintFractionBars(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawCardShell(canvas, rect, isDarkBg, accent: el.color);
    final rawItems = (m['bars'] ?? m['fractions'] ?? const []) as List;
    final items = rawItems.whereType<Map>().toList();
    if (items.isEmpty) return;

    final inner = card.deflate(14);
    final rowH = inner.height / items.length;
    final barH = math.min(34.0, rowH * 0.58);
    final labelW = 54.0;
    final barW = inner.width - labelW - 8;
    final ink = isDarkBg ? Colors.white : const Color(0xFF0F172A);

    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      final numV = _toInt(item['num'] ?? item['filled'], 1);
      final denV = _toInt(item['den'] ?? item['total'], 4).clamp(1, 16);
      final color = item['color'] != null
          ? parseHexColor(item['color'], el.color)
          : EasyJsonNormalizer.harmonicPalette[i % EasyJsonNormalizer.harmonicPalette.length];
      final cy = inner.top + (i + 0.5) * rowH;
      final bLeft = inner.left + labelW;
      final segW = barW / denV;

      _drawText(
        canvas,
        (item['label'] ?? '$numV/$denV').toString(),
        Offset(inner.left + labelW * 0.45, cy),
        color: ink,
        fontSize: 12,
        fontWeight: FontWeight.w800,
        maxWidth: labelW - 4,
      );

      for (int c = 0; c < denV; c++) {
        final cRect = Rect.fromLTWH(bLeft + c * segW + 1, cy - barH / 2, segW - 2, barH);
        final isFilled = c < numV;
        canvas.drawRRect(
          RRect.fromRectAndRadius(cRect, const Radius.circular(4)),
          Paint()
            ..color = isFilled
                ? color.withValues(alpha: 0.85 * t)
                : color.withValues(alpha: 0.12),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(cRect, const Radius.circular(4)),
          Paint()
            ..color = color.withValues(alpha: 0.7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      }
    }
  }

  // ===========================================================================
  // 8. ABACUS / PLACE VALUE (`abacus`): descomposición posicional UM|C|D|U
  // ===========================================================================
  static void _paintAbacus(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawCardShell(canvas, rect, isDarkBg, accent: el.color);
    final number = _toInt(m['number'] ?? m['value'], 2345).abs().clamp(0, 99999);
    final digits = number.toString().split('').map((d) => int.tryParse(d) ?? 0).toList();
    final defaultLabels = const ['DM', 'UM', 'C', 'D', 'U'];
    final labels = defaultLabels.sublist(defaultLabels.length - digits.length);

    final inner = card.deflate(14);
    final baseY = inner.bottom - 24;
    final topY = inner.top + 14;
    final colW = inner.width / digits.length;

    // Base de madera del ábaco
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(inner.left, baseY, inner.width, 10),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFF92400E),
    );

    final beadR = math.min(11.0, (baseY - topY - 12) / 18.0);
    for (int i = 0; i < digits.length; i++) {
      final cx = inner.left + (i + 0.5) * colW;
      final color = EasyJsonNormalizer.harmonicPalette[i % EasyJsonNormalizer.harmonicPalette.length];

      // Varilla vertical
      canvas.drawLine(
        Offset(cx, topY),
        Offset(cx, baseY),
        Paint()
          ..color = isDarkBg ? const Color(0xFF64748B) : const Color(0xFF94A3B8)
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round,
      );

      final count = digits[i];
      for (int b = 0; b < count; b++) {
        final by = baseY - beadR - b * (beadR * 1.85) - 3;
        final drop = (1.0 - t) * 40.0;
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, by - drop), width: beadR * 2.5, height: beadR * 1.6),
          Paint()..color = color,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, by - drop), width: beadR * 2.5, height: beadR * 1.6),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.4)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0,
        );
      }

      _drawText(
        canvas,
        '${labels[i]}: $count',
        Offset(cx, baseY + 18),
        color: isDarkBg ? Colors.white : const Color(0xFF0F172A),
        fontSize: 10.5,
        fontWeight: FontWeight.w800,
      );
    }
  }

  // ===========================================================================
  // 9. CLOCK ANGLE (`clock_angle`): reloj analógico + ángulo entre manecillas
  // ===========================================================================
  static void _paintClockAngle(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawCardShell(canvas, rect, isDarkBg, accent: el.color);
    final hour = _toDouble(m['hour'] ?? m['h'], 3);
    final minute = _toDouble(m['minute'] ?? m['min'], 15);
    final center = card.center;
    final r = math.min(card.width, card.height) * 0.40;
    final ink = isDarkBg ? Colors.white : const Color(0xFF0F172A);

    canvas.drawCircle(
      center,
      r,
      Paint()..color = isDarkBg ? const Color(0xFF1E293B) : Colors.white,
    );
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = el.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );

    // Números 1..12 y marcas
    for (int i = 1; i <= 12; i++) {
      final a = (i * 30 - 90) * math.pi / 180;
      final outer = Offset(center.dx + math.cos(a) * (r - 3), center.dy + math.sin(a) * (r - 3));
      final inner = Offset(center.dx + math.cos(a) * (r - 9), center.dy + math.sin(a) * (r - 9));
      canvas.drawLine(outer, inner, Paint()..color = ink.withValues(alpha: 0.6)..strokeWidth = 1.5);
      final tx = Offset(center.dx + math.cos(a) * (r - 19), center.dy + math.sin(a) * (r - 19));
      _drawText(canvas, '$i', tx, color: ink, fontSize: 10, fontWeight: FontWeight.w700);
    }

    final hourDeg = ((hour % 12) * 30 + minute * 0.5) * t;
    final minDeg = (minute * 6) * t;
    final hRad = (hourDeg - 90) * math.pi / 180;
    final mRad = (minDeg - 90) * math.pi / 180;

    // Arco del ángulo menor entre manecillas
    double diff = (minDeg - hourDeg).abs() % 360;
    if (diff > 180) diff = 360 - diff;
    final startAngle = math.min(hRad, mRad);
    double sweep = (mRad - hRad).abs();
    if (sweep > math.pi) sweep = 2 * math.pi - sweep;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r * 0.42),
      startAngle,
      sweep,
      true,
      Paint()..color = const Color(0xFFF59E0B).withValues(alpha: 0.28),
    );

    // Manecilla hora
    canvas.drawLine(
      center,
      Offset(center.dx + math.cos(hRad) * r * 0.52, center.dy + math.sin(hRad) * r * 0.52),
      Paint()
        ..color = ink
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round,
    );
    // Manecilla minuto
    canvas.drawLine(
      center,
      Offset(center.dx + math.cos(mRad) * r * 0.76, center.dy + math.sin(mRad) * r * 0.76),
      Paint()
        ..color = el.color
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(center, 4.5, Paint()..color = const Color(0xFFEF4444));

    final angleLabel = (m['angleLabel'] ?? 'θ = ${diff.toStringAsFixed(1)}°').toString();
    _drawText(
      canvas,
      angleLabel,
      Offset(card.right - 46, card.top + 16),
      color: const Color(0xFFD97706),
      fontSize: 11,
      fontWeight: FontWeight.w800,
    );
  }

  // ===========================================================================
  // 10. FREE BODY DIAGRAM (`free_body`): DCL con plano inclinado y fuerzas
  // ===========================================================================
  static void _paintFreeBody(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawCardShell(canvas, rect, isDarkBg, accent: el.color);
    final inclineDeg = _toDouble(m['incline'] ?? m['angle'], 0.0).clamp(0.0, 45.0);
    final massLabel = (m['mass'] ?? m['body'] ?? 'm').toString();
    final forces = ((m['forces'] as List?) ?? const []).whereType<Map>().toList();

    final cx = card.center.dx;
    final cy = card.center.dy + 10;
    final muted = isDarkBg ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    canvas.save();
    canvas.translate(cx, cy);
    final incRad = -inclineDeg * math.pi / 180;
    canvas.rotate(incRad);

    // Superficie
    canvas.drawLine(
      const Offset(-110, 26),
      const Offset(110, 26),
      Paint()
        ..color = muted
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round,
    );
    // Bloque
    final blockRect = Rect.fromCenter(center: Offset.zero, width: 62, height: 52);
    canvas.drawRRect(
      RRect.fromRectAndRadius(blockRect, const Radius.circular(8)),
      Paint()..color = el.color.withValues(alpha: 0.18),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(blockRect, const Radius.circular(8)),
      Paint()
        ..color = el.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    _drawText(
      canvas,
      massLabel,
      Offset.zero,
      color: isDarkBg ? Colors.white : const Color(0xFF0F172A),
      fontSize: 13,
      fontWeight: FontWeight.w800,
    );
    canvas.restore();

    if (inclineDeg > 0) {
      _drawText(
        canvas,
        'θ = ${inclineDeg.toStringAsFixed(0)}°',
        Offset(card.left + 44, card.bottom - 18),
        color: const Color(0xFFF59E0B),
        fontSize: 10.5,
        fontWeight: FontWeight.w800,
      );
    }

    // Vectores de fuerza
    final effectiveForces = forces.isNotEmpty
        ? forces
        : [
            {'dir': 'up', 'label': 'N', 'color': '#10B981'},
            {'dir': 'down', 'label': 'P = mg', 'color': '#EF4444'},
            {'dir': 'right', 'label': 'F', 'color': '#2563EB'},
            {'dir': 'left', 'label': 'fr', 'color': '#F59E0B'},
          ];

    for (final f in effectiveForces) {
      final dir = (f['dir'] ?? f['direction'] ?? 'right').toString().toLowerCase();
      final color = parseHexColor(f['color'], el.color);
      final len = (_toDouble(f['len'] ?? f['length'], 68.0)) * t;
      double angleRad;
      switch (dir) {
        case 'up':
        case 'n':
        case 'normal':
          angleRad = -math.pi / 2 + incRad;
          break;
        case 'down':
        case 'weight':
        case 'mg':
          angleRad = math.pi / 2;
          break;
        case 'left':
        case 'friction':
          angleRad = math.pi + incRad;
          break;
        case 'right':
        default:
          angleRad = f['angle'] != null
              ? -_toDouble(f['angle'], 0) * math.pi / 180
              : incRad;
          break;
      }
      final start = Offset(cx + math.cos(angleRad) * 24, cy + math.sin(angleRad) * 24);
      final end = Offset(cx + math.cos(angleRad) * (24 + len), cy + math.sin(angleRad) * (24 + len));
      _drawArrowLine(canvas, start, end, color, strokeWidth: 2.6, headSize: 7);
      final lblPos = Offset(
        end.dx + math.cos(angleRad) * 14,
        end.dy + math.sin(angleRad) * 14,
      );
      _drawText(
        canvas,
        (f['label'] ?? '').toString(),
        lblPos,
        color: color,
        fontSize: 11,
        fontWeight: FontWeight.w800,
      );
    }
  }

  // ===========================================================================
  // 11. CIRCUIT DIAGRAM (`circuit_diagram`): serie/paralelo con corriente
  // ===========================================================================
  static void _paintCircuit(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double phase,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawCardShell(canvas, rect, isDarkBg, accent: el.color);
    final loop = card.deflate(32);
    final mode = (m['mode'] ?? 'series').toString().toLowerCase();
    final voltage = (m['voltage'] ?? m['v'] ?? '12 V').toString();
    final current = (m['current'] ?? m['i'] ?? 'I').toString();
    final resistors = ((m['resistors'] ?? m['r']) as List?)
            ?.map((e) => e.toString())
            .toList() ??
        const ['R1 = 4Ω', 'R2 = 2Ω'];

    final wirePaint = Paint()
      ..color = isDarkBg ? const Color(0xFFE2E8F0) : const Color(0xFF1E293B)
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;

    // Lazo exterior
    canvas.drawRRect(RRect.fromRectAndRadius(loop, const Radius.circular(8)), wirePaint);

    // Fuente / batería en el lado izquierdo
    final batY = loop.center.dy;
    canvas.drawRect(
      Rect.fromCenter(center: Offset(loop.left, batY), width: 18, height: 22),
      Paint()..color = isDarkBg ? const Color(0xFF0F172A) : Colors.white,
    );
    canvas.drawLine(
      Offset(loop.left - 11, batY - 5),
      Offset(loop.left + 11, batY - 5),
      Paint()..color = const Color(0xFFEF4444)..strokeWidth = 3.0,
    );
    canvas.drawLine(
      Offset(loop.left - 6, batY + 5),
      Offset(loop.left + 6, batY + 5),
      Paint()..color = const Color(0xFF3B82F6)..strokeWidth = 3.0,
    );
    _drawText(
      canvas,
      voltage,
      Offset(loop.left - 14, batY - 22),
      color: const Color(0xFFEF4444),
      fontSize: 10.5,
      fontWeight: FontWeight.w800,
    );

    if (mode == 'parallel' && resistors.length >= 2) {
      final midY = loop.center.dy;
      canvas.drawLine(Offset(loop.left + 38, midY), Offset(loop.right - 38, midY), wirePaint);
      canvas.drawLine(Offset(loop.left + 38, loop.top), Offset(loop.left + 38, midY), wirePaint);
      canvas.drawLine(Offset(loop.right - 38, loop.top), Offset(loop.right - 38, midY), wirePaint);
      _drawResistor(canvas, Offset(loop.center.dx, loop.top), resistors[0], el.color, isDarkBg);
      _drawResistor(canvas, Offset(loop.center.dx, midY), resistors[1], const Color(0xFF10B981), isDarkBg);
    } else {
      final n = resistors.length.clamp(1, 3);
      for (int i = 0; i < n; i++) {
        final rx = loop.left + loop.width * ((i + 1) / (n + 1));
        _drawResistor(canvas, Offset(rx, loop.top), resistors[i], el.color, isDarkBg);
      }
    }

    // Partícula animada de corriente I en el tramo inferior
    final dotX = loop.right - (loop.width * ((phase) % 1.0));
    canvas.drawCircle(Offset(dotX, loop.bottom), 4.5, Paint()..color = const Color(0xFFF59E0B));
    _drawText(
      canvas,
      current,
      Offset(loop.center.dx, loop.bottom + 14),
      color: const Color(0xFFD97706),
      fontSize: 10.5,
      fontWeight: FontWeight.w800,
    );
  }

  static void _drawResistor(
    Canvas canvas,
    Offset center,
    String label,
    Color color,
    bool isDarkBg,
  ) {
    final bg = isDarkBg ? const Color(0xFF0F172A) : Colors.white;
    canvas.drawRect(Rect.fromCenter(center: center, width: 44, height: 18), Paint()..color = bg);
    final zig = Path()..moveTo(center.dx - 20, center.dy);
    for (int i = 0; i < 5; i++) {
      final x = center.dx - 16 + i * 8;
      final y = center.dy + (i.isEven ? -7 : 7);
      zig.lineTo(x, y);
    }
    zig.lineTo(center.dx + 20, center.dy);
    canvas.drawPath(
      zig,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeJoin = StrokeJoin.round,
    );
    _drawText(
      canvas,
      label,
      center + const Offset(0, -18),
      color: color,
      fontSize: 9.5,
      fontWeight: FontWeight.w800,
    );
  }

  // ===========================================================================
  // 12. WAVE PLOT (`wave_plot`): ondas mecánicas / electromagnéticas animadas
  // ===========================================================================
  static void _paintWave(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double phase,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawCardShell(canvas, rect, isDarkBg, accent: el.color);
    final inner = card.deflate(18);
    final amp = _toDouble(m['amplitude'] ?? m['a'], 0.36).clamp(0.12, 0.45) * inner.height;
    final cycles = _toDouble(m['cycles'] ?? m['freq'], 2.0).clamp(0.5, 5.0);
    final midY = inner.center.dy;
    final muted = isDarkBg ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    // Línea de equilibrio
    canvas.drawLine(
      Offset(inner.left, midY),
      Offset(inner.right, midY),
      Paint()..color = muted.withValues(alpha: 0.55)..strokeWidth = 1.2,
    );

    final path = Path();
    const samples = 90;
    final shift = phase * 2 * math.pi;
    for (int i = 0; i <= samples; i++) {
      final frac = (i / samples) * t;
      final x = inner.left + frac * inner.width;
      final y = midY - math.sin(frac * cycles * 2 * math.pi - shift) * amp;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = el.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true,
    );

    // Anotación de Amplitud A y longitud de onda λ
    final crestX = inner.left + (inner.width / cycles) * 0.25;
    _drawArrowLine(canvas, Offset(crestX, midY), Offset(crestX, midY - amp), const Color(0xFFEF4444), strokeWidth: 1.6, headSize: 4.5);
    _drawText(
      canvas,
      (m['ampLabel'] ?? 'A').toString(),
      Offset(crestX + 12, midY - amp * 0.5),
      color: const Color(0xFFEF4444),
      fontSize: 10.5,
      fontWeight: FontWeight.w800,
    );

    final lambdaEnd = math.min(inner.right, inner.left + inner.width / cycles);
    _drawArrowLine(canvas, Offset(inner.left, inner.top + 8), Offset(lambdaEnd, inner.top + 8), const Color(0xFF10B981), strokeWidth: 1.6, headSize: 4.5);
    _drawText(
      canvas,
      (m['lambdaLabel'] ?? 'λ').toString(),
      Offset((inner.left + lambdaEnd) / 2, inner.top + 18),
      color: const Color(0xFF10B981),
      fontSize: 10.5,
      fontWeight: FontWeight.w800,
    );
  }

  // ===========================================================================
  // 13. OPTICS LENS (`optics_lens`): lente convergente/divergente y rayos
  // ===========================================================================
  static void _paintOptics(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawCardShell(canvas, rect, isDarkBg, accent: el.color);
    final inner = card.deflate(14);
    final cx = inner.center.dx;
    final cy = inner.center.dy;
    final isDiverging = (m['lens'] ?? 'converging').toString().contains('div');
    final fDist = inner.width * 0.20;
    final muted = isDarkBg ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    // Eje óptico
    canvas.drawLine(
      Offset(inner.left, cy),
      Offset(inner.right, cy),
      Paint()..color = muted..strokeWidth = 1.2,
    );

    // Lente
    final lensH = inner.height * 0.72;
    final lensPath = Path();
    if (isDiverging) {
      lensPath
        ..moveTo(cx - 10, cy - lensH / 2)
        ..quadraticBezierTo(cx - 2, cy, cx - 10, cy + lensH / 2)
        ..lineTo(cx + 10, cy + lensH / 2)
        ..quadraticBezierTo(cx + 2, cy, cx + 10, cy - lensH / 2)
        ..close();
    } else {
      lensPath
        ..moveTo(cx, cy - lensH / 2)
        ..quadraticBezierTo(cx + 16, cy, cx, cy + lensH / 2)
        ..quadraticBezierTo(cx - 16, cy, cx, cy - lensH / 2)
        ..close();
    }
    canvas.drawPath(lensPath, Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.28));
    canvas.drawPath(
      lensPath,
      Paint()
        ..color = const Color(0xFF0284C7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Focos F y F'
    for (final sign in [-1, 1]) {
      final fx = cx + sign * fDist;
      canvas.drawCircle(Offset(fx, cy), 3.5, Paint()..color = const Color(0xFFF59E0B));
      _drawText(canvas, sign < 0 ? 'F' : "F'", Offset(fx, cy + 12), color: const Color(0xFFD97706), fontSize: 10, fontWeight: FontWeight.w800);
    }

    // Objeto e Imagen
    final objX = cx - fDist * 1.65;
    final objTop = Offset(objX, cy - inner.height * 0.28);
    _drawArrowLine(canvas, Offset(objX, cy), objTop, const Color(0xFF2563EB), strokeWidth: 2.8, headSize: 6);
    _drawText(canvas, (m['objectLabel'] ?? 'Objeto').toString(), objTop + const Offset(0, -10), color: const Color(0xFF2563EB), fontSize: 9.5, fontWeight: FontWeight.w800);

    final imgX = cx + fDist * 1.65;
    final imgTip = Offset(imgX, cy + inner.height * 0.28 * (isDiverging ? -0.5 : 1.0));
    // Rayos principales
    final rayP = Paint()
      ..color = const Color(0xFFEF4444).withValues(alpha: 0.85 * t)
      ..strokeWidth = 1.6;
    canvas.drawLine(objTop, Offset(cx, objTop.dy), rayP);
    canvas.drawLine(Offset(cx, objTop.dy), imgTip, rayP);
    canvas.drawLine(objTop, imgTip, rayP..color = const Color(0xFF10B981).withValues(alpha: 0.85 * t));

    _drawArrowLine(canvas, Offset(imgX, cy), imgTip, const Color(0xFF10B981), strokeWidth: 2.8, headSize: 6);
    _drawText(canvas, (m['imageLabel'] ?? 'Imagen').toString(), imgTip + Offset(0, isDiverging ? -10 : 12), color: const Color(0xFF10B981), fontSize: 9.5, fontWeight: FontWeight.w800);
  }

  // ===========================================================================
  // 14. PROJECTILE MOTION (`projectile_motion`): tiro parabólico animado
  // ===========================================================================
  static void _paintProjectile(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double phase,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawCardShell(canvas, rect, isDarkBg, accent: el.color);
    final inner = card.deflate(18);
    final groundY = inner.bottom - 14;
    final startX = inner.left + 12;
    final endX = inner.right - 12;
    final peakH = inner.height * 0.66;
    final muted = isDarkBg ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    // Suelo
    canvas.drawLine(
      Offset(inner.left, groundY),
      Offset(inner.right, groundY),
      Paint()..color = muted..strokeWidth = 2.0,
    );

    // Trayectoria parabólica
    final path = Path();
    const n = 50;
    for (int i = 0; i <= n; i++) {
      final u = (i / n) * t;
      final x = startX + (endX - startX) * u;
      final y = groundY - 4 * peakH * u * (1 - u);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = el.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..isAntiAlias = true,
    );

    // Vector v0
    _drawArrowLine(
      canvas,
      Offset(startX, groundY),
      Offset(startX + 38, groundY - 46),
      const Color(0xFFEF4444),
      strokeWidth: 2.2,
      headSize: 6,
    );
    _drawText(
      canvas,
      (m['v0'] ?? 'v₀').toString(),
      Offset(startX + 18, groundY - 46),
      color: const Color(0xFFEF4444),
      fontSize: 10.5,
      fontWeight: FontWeight.w800,
    );

    // Altura máxima h_max
    final midX = (startX + endX) / 2;
    final peakY = groundY - peakH;
    canvas.drawLine(
      Offset(midX, groundY),
      Offset(midX, peakY),
      Paint()..color = const Color(0xFF10B981).withValues(alpha: 0.7)..strokeWidth = 1.5,
    );
    _drawText(
      canvas,
      (m['hMax'] ?? 'hₘₐₓ').toString(),
      Offset(midX + 22, peakY + peakH * 0.45),
      color: const Color(0xFF10B981),
      fontSize: 10,
      fontWeight: FontWeight.w800,
    );
    _drawText(
      canvas,
      (m['range'] ?? 'Alcance R').toString(),
      Offset(midX, groundY + 11),
      color: muted,
      fontSize: 9.5,
      fontWeight: FontWeight.w700,
    );

    // Proyectil animado
    final uAnim = phase % 1.0;
    final bx = startX + (endX - startX) * uAnim;
    final by = groundY - 4 * peakH * uAnim * (1 - uAnim);
    canvas.drawCircle(Offset(bx, by), 6, Paint()..color = const Color(0xFFF59E0B));
    canvas.drawCircle(
      Offset(bx, by),
      6,
      Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.5,
    );
  }

  // ===========================================================================
  // 15. ENERGY BARS (`energy_bars`): Ec + Ep = Em
  // ===========================================================================
  static void _paintEnergyBars(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawCardShell(canvas, rect, isDarkBg, accent: el.color);
    List<dynamic>? rawBars = m['bars'] as List?;
    if (rawBars == null || rawBars.isEmpty) {
      if (m['data'] is Map && (m['data'] as Map).isNotEmpty) {
        int idx = 0;
        rawBars = (m['data'] as Map).entries.map((e) {
          final col = EasyJsonNormalizer.harmonicPalette[
              idx++ % EasyJsonNormalizer.harmonicPalette.length];
          return <String, dynamic>{
            'label': e.key.toString(),
            'value': _toDouble(e.value, 0),
            'color': '#${col.toARGB32().toRadixString(16).substring(2)}',
          };
        }).toList();
      } else if (m['values'] is List && (m['values'] as List).isNotEmpty) {
        final vals = m['values'] as List;
        final lbls = m['labels'] is List ? m['labels'] as List : const [];
        rawBars = List.generate(vals.length, (i) {
          final col = EasyJsonNormalizer.harmonicPalette[
              i % EasyJsonNormalizer.harmonicPalette.length];
          return <String, dynamic>{
            'label': i < lbls.length ? lbls[i].toString() : 'E${i + 1}',
            'value': _toDouble(vals[i], 0),
            'color': '#${col.toARGB32().toRadixString(16).substring(2)}',
          };
        });
      }
    }
    rawBars ??= [
      {'label': 'Ec (Cinética)', 'value': _toDouble(m['ec'] ?? m['ke'], 40), 'color': '#3B82F6'},
      {'label': 'Ep (Potencial)', 'value': _toDouble(m['ep'] ?? m['pe'], 60), 'color': '#10B981'},
      {'label': 'Em (Total)', 'value': _toDouble(m['em'] ?? m['total'], 100), 'color': '#8B5CF6'},
    ];
    final bars = rawBars.whereType<Map>().toList();
    if (bars.isEmpty) return;

    final maxV = bars.fold<double>(1.0, (mx, b) => math.max(mx, _toDouble(b['value'], 0)));
    final unit = (m['unit'] ?? 'J').toString();
    final plot = Rect.fromLTRB(card.left + 20, card.top + 22, card.right - 20, card.bottom - 30);
    final slotW = plot.width / bars.length;
    final barW = math.min(54.0, slotW * 0.56);
    final ink = isDarkBg ? Colors.white : const Color(0xFF0F172A);

    canvas.drawLine(plot.bottomLeft, plot.bottomRight, Paint()..color = ink.withValues(alpha: 0.3)..strokeWidth = 1.5);
    for (int i = 0; i < bars.length; i++) {
      final v = _toDouble(bars[i]['value'], 0);
      final bh = (v / maxV) * plot.height * t;
      final cx = plot.left + (i + 0.5) * slotW;
      final c = parseHexColor(
        bars[i]['color'],
        EasyJsonNormalizer.harmonicPalette[i % EasyJsonNormalizer.harmonicPalette.length],
      );
      final bRect = Rect.fromLTWH(cx - barW / 2, plot.bottom - bh, barW, bh);
      canvas.drawRRect(RRect.fromRectAndRadius(bRect, const Radius.circular(6)), Paint()..color = c);
      _drawText(canvas, '${_fmtNum(v)} $unit', Offset(cx, bRect.top - 9), color: c, fontSize: 10, fontWeight: FontWeight.w800);
      _drawText(canvas, (bars[i]['label'] ?? '').toString(), Offset(cx, plot.bottom + 14), color: ink, fontSize: 9.5, fontWeight: FontWeight.w700, maxWidth: slotW - 4);
    }
  }

  // ===========================================================================
  // 16. BOHR ATOM (`bohr_atom`): núcleo + capas electrónicas animadas
  // ===========================================================================
  static void _paintBohrAtom(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double phase,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawCardShell(canvas, rect, isDarkBg, accent: el.color);
    final symbol = (m['symbol'] ?? m['element'] ?? 'Na').toString();
    final shellsRaw = (m['shells'] ?? m['electrons'] ?? [2, 8, 1]) as List;
    final shells = shellsRaw.map((e) => _toInt(e, 1).clamp(1, 18)).toList();
    final center = card.center;
    final maxR = math.min(card.width, card.height) * 0.42;
    final nucR = math.max(18.0, maxR * 0.24);

    // Órbitas
    final shellStep = shells.isEmpty ? 20.0 : (maxR - nucR - 6) / shells.length;
    for (int s = 0; s < shells.length; s++) {
      final r = nucR + (s + 1) * shellStep;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = el.color.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      final count = shells[s];
      final spin = phase * 2 * math.pi * (s.isEven ? 1 : -0.7);
      for (int e = 0; e < count; e++) {
        final a = (e / count) * 2 * math.pi + spin;
        final ex = center.dx + math.cos(a) * r;
        final ey = center.dy + math.sin(a) * r;
        canvas.drawCircle(Offset(ex, ey), 4.2 * t, Paint()..color = const Color(0xFF06B6D4));
        canvas.drawCircle(
          Offset(ex, ey),
          4.2 * t,
          Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.0,
        );
      }
    }

    // Núcleo
    canvas.drawCircle(center, nucR * t, Paint()..color = const Color(0xFFEF4444));
    _drawText(canvas, symbol, center, color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900);
    final info = (m['info'] ?? 'Capas: ${shells.join(", ")}').toString();
    _drawText(
      canvas,
      info,
      Offset(card.center.dx, card.bottom - 12),
      color: isDarkBg ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
      fontSize: 9.5,
      fontWeight: FontWeight.w700,
    );
  }

  // ===========================================================================
  // 17. MOLECULE VIEW (`molecule_view`): átomos y enlaces simples/dobles/triples
  // ===========================================================================
  static void _paintMolecule(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawCardShell(canvas, rect, isDarkBg, accent: el.color);
    final inner = card.deflate(24);
    final atomsRaw = ((m['atoms'] as List?) ??
            [
              {'id': 'o', 'symbol': 'O', 'x': 0.5, 'y': 0.35, 'color': '#EF4444'},
              {'id': 'h1', 'symbol': 'H', 'x': 0.25, 'y': 0.72, 'color': '#38BDF8'},
              {'id': 'h2', 'symbol': 'H', 'x': 0.75, 'y': 0.72, 'color': '#38BDF8'},
            ])
        .whereType<Map>()
        .toList();
    final bondsRaw = ((m['bonds'] as List?) ??
            [
              {'from': 'o', 'to': 'h1', 'order': 1},
              {'from': 'o', 'to': 'h2', 'order': 1},
            ])
        .whereType<Map>()
        .toList();

    final positions = <String, Offset>{};
    for (int i = 0; i < atomsRaw.length; i++) {
      final a = atomsRaw[i];
      final id = (a['id'] ?? '$i').toString();
      final fx = _toDouble(a['x'], (i + 1) / (atomsRaw.length + 1)).clamp(0.08, 0.92);
      final fy = _toDouble(a['y'], 0.5).clamp(0.12, 0.88);
      positions[id] = Offset(inner.left + fx * inner.width, inner.top + fy * inner.height);
    }

    final bondColor = isDarkBg ? const Color(0xFFCBD5E1) : const Color(0xFF334155);
    for (final b in bondsRaw) {
      final p1 = positions[b['from']?.toString()];
      final p2 = positions[b['to']?.toString()];
      if (p1 == null || p2 == null) continue;
      final order = _toInt(b['order'], 1).clamp(1, 3);
      final dir = p2 - p1;
      final len = dir.distance;
      if (len < 1) continue;
      final perp = Offset(-dir.dy / len, dir.dx / len);
      for (int k = 0; k < order; k++) {
        final offset = (k - (order - 1) / 2) * 5.0;
        canvas.drawLine(
          p1 + perp * offset,
          p2 + perp * offset,
          Paint()..color = bondColor..strokeWidth = 2.6..strokeCap = StrokeCap.round,
        );
      }
    }

    for (int i = 0; i < atomsRaw.length; i++) {
      final a = atomsRaw[i];
      final id = (a['id'] ?? '$i').toString();
      final pos = positions[id]!;
      final sym = (a['symbol'] ?? 'C').toString();
      final color = parseHexColor(a['color'], _cpkColor(sym));
      canvas.drawCircle(pos, 18 * t, Paint()..color = color);
      canvas.drawCircle(
        pos,
        18 * t,
        Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 2.0,
      );
      _drawText(canvas, sym, pos, color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900);
    }
  }

  static Color _cpkColor(String sym) {
    switch (sym.toUpperCase()) {
      case 'O':
        return const Color(0xFFEF4444);
      case 'H':
        return const Color(0xFF0EA5E9);
      case 'N':
        return const Color(0xFF2563EB);
      case 'C':
        return const Color(0xFF334155);
      case 'CL':
        return const Color(0xFF10B981);
      case 'NA':
        return const Color(0xFF8B5CF6);
      default:
        return const Color(0xFFF59E0B);
    }
  }

  // ===========================================================================
  // 18. PH SCALE (`ph_scale`): barra cromática 0..14 con indicador
  // ===========================================================================
  static void _paintPhScale(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawCardShell(canvas, rect, isDarkBg, accent: el.color);
    final inner = card.deflate(16);
    final value = _toDouble(m['value'] ?? m['ph'], 7.0).clamp(0.0, 14.0);
    final substance = (m['substance'] ?? m['label'] ?? 'pH ${value.toStringAsFixed(1)}').toString();
    final barRect = Rect.fromLTWH(inner.left, inner.center.dy - 14, inner.width, 28);
    final ink = isDarkBg ? Colors.white : const Color(0xFF0F172A);

    final colors = const [
      Color(0xFFDC2626),
      Color(0xFFF97316),
      Color(0xFFEAB308),
      Color(0xFF22C55E),
      Color(0xFF06B6D4),
      Color(0xFF3B82F6),
      Color(0xFF7C3AED),
    ];
    canvas.drawRRect(
      RRect.fromRectAndRadius(barRect, const Radius.circular(8)),
      Paint()..shader = LinearGradient(colors: colors).createShader(barRect),
    );

    for (int i = 0; i <= 14; i += 2) {
      final x = barRect.left + (i / 14) * barRect.width;
      _drawText(canvas, '$i', Offset(x, barRect.bottom + 12), color: ink, fontSize: 9.5, fontWeight: FontWeight.w700);
    }
    _drawText(canvas, 'Ácido', Offset(barRect.left + 26, barRect.bottom + 26), color: const Color(0xFFEF4444), fontSize: 10, fontWeight: FontWeight.w800);
    _drawText(canvas, 'Neutro', Offset(barRect.center.dx, barRect.bottom + 26), color: const Color(0xFF16A34A), fontSize: 10, fontWeight: FontWeight.w800);
    _drawText(canvas, 'Alcalino', Offset(barRect.right - 30, barRect.bottom + 26), color: const Color(0xFF7C3AED), fontSize: 10, fontWeight: FontWeight.w800);

    // Marcador animado
    final markerX = barRect.left + ((value * t) / 14.0) * barRect.width;
    final tri = Path()
      ..moveTo(markerX, barRect.top - 2)
      ..lineTo(markerX - 7, barRect.top - 14)
      ..lineTo(markerX + 7, barRect.top - 14)
      ..close();
    canvas.drawPath(tri, Paint()..color = ink);
    _drawText(
      canvas,
      '$substance (pH ${_fmtNum(value)})',
      Offset(markerX.clamp(card.left + 68, card.right - 68), barRect.top - 24),
      color: ink,
      fontSize: 11,
      fontWeight: FontWeight.w800,
    );
  }

  // ===========================================================================
  // 19. LAB BEAKER (`lab_beaker`): vasos químicos / diluciones animadas
  // ===========================================================================
  static void _paintLabBeaker(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double phase,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawCardShell(canvas, rect, isDarkBg, accent: el.color);
    final rawBeakers = (m['beakers'] as List?) ??
        [
          {
            'label': m['label'] ?? 'Solución',
            'level': _toDouble(m['level'], 0.65),
            'color': m['liquidColor'] ?? '#06B6D4',
            'sub': m['sub'] ?? '2 M • 100 mL',
          }
        ];
    final beakers = rawBeakers.whereType<Map>().toList();
    if (beakers.isEmpty) return;

    final inner = card.deflate(14);
    final n = beakers.length.clamp(1, 3);
    final slotW = inner.width / n;
    final bW = math.min(82.0, slotW * 0.62);
    final bH = math.min(126.0, inner.height - 46);
    final ink = isDarkBg ? Colors.white : const Color(0xFF0F172A);

    for (int i = 0; i < n; i++) {
      final b = beakers[i];
      final cx = inner.left + (i + 0.5) * slotW;
      final topY = inner.center.dy - bH / 2 - 4;
      final bRect = Rect.fromLTWH(cx - bW / 2, topY, bW, bH);
      final level = _toDouble(b['level'], 0.6).clamp(0.1, 0.92) * t;
      final liqColor = parseHexColor(
        b['color'],
        EasyJsonNormalizer.harmonicPalette[i % EasyJsonNormalizer.harmonicPalette.length],
      );

      // Líquido con onda suave
      final liqTop = bRect.bottom - bRect.height * level;
      final liqPath = Path()..moveTo(bRect.left + 3, bRect.bottom - 3);
      liqPath.lineTo(bRect.left + 3, liqTop);
      for (double x = 0; x <= bW - 6; x += 6) {
        final wave = math.sin((x / bW) * 2 * math.pi + phase * 2 * math.pi) * 2.5;
        liqPath.lineTo(bRect.left + 3 + x, liqTop + wave);
      }
      liqPath.lineTo(bRect.right - 3, bRect.bottom - 3);
      liqPath.close();
      canvas.drawPath(liqPath, Paint()..color = liqColor.withValues(alpha: 0.62));

      // Contorno vaso de vidrio
      final glass = Path()
        ..moveTo(bRect.left - 4, bRect.top)
        ..lineTo(bRect.left, bRect.top + 8)
        ..lineTo(bRect.left, bRect.bottom - 8)
        ..quadraticBezierTo(bRect.left, bRect.bottom, bRect.left + 8, bRect.bottom)
        ..lineTo(bRect.right - 8, bRect.bottom)
        ..quadraticBezierTo(bRect.right, bRect.bottom, bRect.right, bRect.bottom - 8)
        ..lineTo(bRect.right, bRect.top + 8)
        ..lineTo(bRect.right + 4, bRect.top);
      canvas.drawPath(
        glass,
        Paint()
          ..color = ink.withValues(alpha: 0.78)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );

      // Marcas de volumen
      for (int k = 1; k <= 3; k++) {
        final my = bRect.bottom - bRect.height * (k * 0.25);
        canvas.drawLine(
          Offset(bRect.left + 4, my),
          Offset(bRect.left + 12, my),
          Paint()..color = ink.withValues(alpha: 0.4)..strokeWidth = 1.2,
        );
      }

      _drawText(canvas, (b['label'] ?? '').toString(), Offset(cx, bRect.bottom + 14), color: ink, fontSize: 10.5, fontWeight: FontWeight.w800, maxWidth: slotW - 4);
      if (b['sub'] != null) {
        _drawText(canvas, b['sub'].toString(), Offset(cx, bRect.bottom + 27), color: liqColor, fontSize: 9.5, fontWeight: FontWeight.w700, maxWidth: slotW - 4);
      }

      if (i < n - 1) {
        final nextCx = inner.left + (i + 1.5) * slotW;
        _drawArrowLine(
          canvas,
          Offset(cx + bW / 2 + 8, bRect.center.dy),
          Offset(nextCx - bW / 2 - 8, bRect.center.dy),
          el.color,
          strokeWidth: 2.0,
          headSize: 5.5,
        );
      }
    }
  }

  // ===========================================================================
  // 20. PUNNETT SQUARE (`punnett_square`): genética 2×2 con alelos
  // ===========================================================================
  static void _paintPunnett(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawCardShell(canvas, rect, isDarkBg, accent: el.color);
    final top = ((m['top'] ?? m['p1'] ?? ['A', 'a']) as List).map((e) => e.toString()).toList();
    final left = ((m['left'] ?? m['p2'] ?? ['A', 'a']) as List).map((e) => e.toString()).toList();
    if (top.length < 2 || left.length < 2) return;

    final gridSize = math.min(card.width - 70, card.height - 62);
    final gx = card.center.dx - gridSize / 2 + 14;
    final gy = card.center.dy - gridSize / 2 + 12;
    final cell = gridSize / 2;
    final ink = isDarkBg ? Colors.white : const Color(0xFF0F172A);

    for (int c = 0; c < 2; c++) {
      _drawText(canvas, top[c], Offset(gx + (c + 0.5) * cell, gy - 14), color: el.color, fontSize: 13, fontWeight: FontWeight.w900);
    }
    for (int r = 0; r < 2; r++) {
      _drawText(canvas, left[r], Offset(gx - 16, gy + (r + 0.5) * cell), color: const Color(0xFFEC4899), fontSize: 13, fontWeight: FontWeight.w900);
    }

    for (int r = 0; r < 2; r++) {
      for (int c = 0; c < 2; c++) {
        final a1 = top[c];
        final a2 = left[r];
        final combo = a1.compareTo(a2) <= 0 ? '$a1$a2' : '$a2$a1';
        final isHomoRec = combo == combo.toLowerCase();
        final isHomoDom = combo == combo.toUpperCase();
        final fill = isHomoDom
            ? const Color(0xFF4F46E5)
            : (isHomoRec ? const Color(0xFFF59E0B) : const Color(0xFF10B981));
        final cRect = Rect.fromLTWH(gx + c * cell + 3, gy + r * cell + 3, cell - 6, cell - 6);
        canvas.drawRRect(
          RRect.fromRectAndRadius(cRect, const Radius.circular(8)),
          Paint()..color = fill.withValues(alpha: 0.22 * t),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(cRect, const Radius.circular(8)),
          Paint()..color = fill..style = PaintingStyle.stroke..strokeWidth = 2.0,
        );
        _drawText(canvas, combo, cRect.center, color: ink, fontSize: 15, fontWeight: FontWeight.w900);
      }
    }
  }

  // ===========================================================================
  // 21. CELL DIAGRAM (`cell_diagram`): célula animal o vegetal esquemática
  // ===========================================================================
  static void _paintCellDiagram(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double phase,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawCardShell(canvas, rect, isDarkBg, accent: el.color);
    final isPlant = (m['kind'] ?? 'animal').toString().toLowerCase().contains('veg') ||
        (m['kind'] ?? '').toString().toLowerCase().contains('plant');
    final center = card.center;
    final rx = card.width * 0.29;
    final ry = card.height * 0.34;
    final ink = isDarkBg ? Colors.white : const Color(0xFF0F172A);

    // Pared / Membrana celular
    if (isPlant) {
      final wall = RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: rx * 2, height: ry * 2),
        const Radius.circular(18),
      );
      canvas.drawRRect(wall, Paint()..color = const Color(0xFF22C55E).withValues(alpha: 0.16));
      canvas.drawRRect(wall, Paint()..color = const Color(0xFF15803D)..style = PaintingStyle.stroke..strokeWidth = 4.0);
    } else {
      final mem = Rect.fromCenter(center: center, width: rx * 2, height: ry * 2);
      canvas.drawOval(mem, Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.16));
      canvas.drawOval(mem, Paint()..color = const Color(0xFF0284C7)..style = PaintingStyle.stroke..strokeWidth = 3.0);
    }

    // Núcleo
    final nucCenter = center + Offset(-rx * 0.22, -ry * 0.10);
    canvas.drawCircle(nucCenter, rx * 0.30 * t, Paint()..color = const Color(0xFF7C3AED).withValues(alpha: 0.35));
    canvas.drawCircle(nucCenter, rx * 0.30 * t, Paint()..color = const Color(0xFF6D28D9)..style = PaintingStyle.stroke..strokeWidth = 2.0);
    canvas.drawCircle(nucCenter, rx * 0.11 * t, Paint()..color = const Color(0xFF4C1D95));

    // Mitocondrias (2 cápsulas naranjas)
    final mito1 = center + Offset(rx * 0.35, -ry * 0.35);
    canvas.drawOval(Rect.fromCenter(center: mito1, width: 24, height: 13), Paint()..color = const Color(0xFFF97316));

    // Cloroplasto / Vacuola si vegetal
    if (isPlant) {
      final vac = center + Offset(rx * 0.25, ry * 0.25);
      canvas.drawOval(Rect.fromCenter(center: vac, width: rx * 0.65, height: ry * 0.55), Paint()..color = const Color(0xFF0EA5E9).withValues(alpha: 0.35));
      final chloro = center + Offset(-rx * 0.35, ry * 0.45);
      canvas.drawOval(Rect.fromCenter(center: chloro, width: 22, height: 12), Paint()..color = const Color(0xFF16A34A));
    }

    // Etiquetas claras a los costados
    final callouts = [
      (nucCenter, Offset(card.left + 44, card.top + 26), 'Núcleo'),
      (mito1, Offset(card.right - 48, card.top + 26), 'Mitocondria'),
      (center + Offset(-rx, 0), Offset(card.left + 46, card.bottom - 20), isPlant ? 'Pared cel.' : 'Membrana'),
      if (isPlant) (center + Offset(rx * 0.25, ry * 0.25), Offset(card.right - 46, card.bottom - 20), 'Vacuola'),
    ];
    for (final c in callouts) {
      canvas.drawLine(c.$1, c.$2, Paint()..color = ink.withValues(alpha: 0.45)..strokeWidth = 1.1);
      _drawText(canvas, c.$3, c.$2, color: ink, fontSize: 9.5, fontWeight: FontWeight.w800);
    }
  }

  // ===========================================================================
  // 22. FLOWCHART (`flowchart_diagram`): Inicio -> Proceso -> Decisión -> Fin
  // ===========================================================================
  static void _paintFlowchart(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawCardShell(canvas, rect, isDarkBg, accent: el.color);
    final rawNodes = ((m['nodes'] as List?) ??
            [
              {'kind': 'start', 'label': 'Inicio'},
              {'kind': 'process', 'label': 'Leer datos'},
              {'kind': 'decision', 'label': '¿x > 0?', 'yes': 'Positivo', 'no': 'Negativo'},
              {'kind': 'end', 'label': 'Fin'},
            ])
        .whereType<Map>()
        .toList();
    if (rawNodes.isEmpty) return;

    final inner = card.deflate(12);
    final count = rawNodes.length.clamp(1, 5);
    final rowH = inner.height / count;
    final cx = inner.center.dx;
    final ink = isDarkBg ? Colors.white : const Color(0xFF0F172A);

    for (int i = 0; i < count; i++) {
      final n = rawNodes[i];
      final kind = (n['kind'] ?? 'process').toString().toLowerCase();
      final label = (n['label'] ?? '').toString();
      final cy = inner.top + (i + 0.5) * rowH;

      if (kind == 'start' || kind == 'end') {
        final r = Rect.fromCenter(center: Offset(cx, cy), width: 108, height: 26);
        final c = kind == 'start' ? const Color(0xFF10B981) : const Color(0xFFEF4444);
        canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(999)), Paint()..color = c.withValues(alpha: 0.20 * t));
        canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(999)), Paint()..color = c..style = PaintingStyle.stroke..strokeWidth = 2.0);
        _drawText(canvas, label, Offset(cx, cy), color: ink, fontSize: 10.5, fontWeight: FontWeight.w800, maxWidth: 96);
      } else if (kind == 'decision') {
        final dw = 58.0;
        final dh = math.min(22.0, rowH * 0.40);
        final diam = Path()
          ..moveTo(cx, cy - dh)
          ..lineTo(cx + dw, cy)
          ..lineTo(cx, cy + dh)
          ..lineTo(cx - dw, cy)
          ..close();
        canvas.drawPath(diam, Paint()..color = const Color(0xFFF59E0B).withValues(alpha: 0.22 * t));
        canvas.drawPath(diam, Paint()..color = const Color(0xFFD97706)..style = PaintingStyle.stroke..strokeWidth = 2.0);
        _drawText(canvas, label, Offset(cx, cy), color: ink, fontSize: 9.5, fontWeight: FontWeight.w800, maxWidth: dw * 1.5);

        if (n['yes'] != null) {
          _drawArrowLine(canvas, Offset(cx + dw, cy), Offset(cx + dw + 34, cy), const Color(0xFF10B981), strokeWidth: 1.5, headSize: 4.5);
          _drawText(canvas, 'Sí: ${n['yes']}', Offset(cx + dw + 66, cy), color: const Color(0xFF10B981), fontSize: 9, fontWeight: FontWeight.w800, maxWidth: 66);
        }
        if (n['no'] != null) {
          _drawArrowLine(canvas, Offset(cx - dw, cy), Offset(cx - dw - 34, cy), const Color(0xFFEF4444), strokeWidth: 1.5, headSize: 4.5);
          _drawText(canvas, 'No: ${n['no']}', Offset(cx - dw - 66, cy), color: const Color(0xFFEF4444), fontSize: 9, fontWeight: FontWeight.w800, maxWidth: 66);
        }
      } else {
        final r = Rect.fromCenter(center: Offset(cx, cy), width: 146, height: 28);
        canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(6)), Paint()..color = el.color.withValues(alpha: 0.16 * t));
        canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(6)), Paint()..color = el.color..style = PaintingStyle.stroke..strokeWidth = 1.8);
        _drawText(canvas, label, Offset(cx, cy), color: ink, fontSize: 10.5, fontWeight: FontWeight.w700, maxWidth: 136);
      }

      if (i < count - 1) {
        final y1 = cy + (kind == 'decision' ? math.min(22.0, rowH * 0.40) : 14);
        final nextCy = inner.top + (i + 1.5) * rowH;
        final nextKind = (rawNodes[i + 1]['kind'] ?? 'process').toString().toLowerCase();
        final y2 = nextCy - (nextKind == 'decision' ? math.min(22.0, rowH * 0.40) : 14);
        if (y2 > y1 + 3) {
          _drawArrowLine(canvas, Offset(cx, y1), Offset(cx, y2), el.color.withValues(alpha: 0.7), strokeWidth: 1.6, headSize: 4.5);
        }
      }
    }
  }

  // ===========================================================================
  // 23. SWOT / FODA MATRIX (`swot_matrix`): 4 cuadrantes coloreados
  // ===========================================================================
  static void _paintSwot(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawCardShell(canvas, rect, isDarkBg, accent: el.color);
    final inner = card.deflate(8);
    final gap = 8.0;
    final qw = (inner.width - gap) / 2;
    final qh = (inner.height - gap) / 2;
    final ink = isDarkBg ? Colors.white : const Color(0xFF0F172A);

    final quads = [
      (m['q1'] ?? m['f'] ?? m['strengths'], 'Fortalezas', const Color(0xFF10B981), 0, 0),
      (m['q2'] ?? m['o'] ?? m['opportunities'], 'Oportunidades', const Color(0xFF3B82F6), 1, 0),
      (m['q3'] ?? m['d'] ?? m['weaknesses'], 'Debilidades', const Color(0xFFF59E0B), 0, 1),
      (m['q4'] ?? m['a'] ?? m['threats'], 'Amenazas', const Color(0xFFEF4444), 1, 1),
    ];

    for (final q in quads) {
      final qRect = Rect.fromLTWH(
        inner.left + q.$4 * (qw + gap),
        inner.top + q.$5 * (qh + gap),
        qw,
        qh,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(qRect, const Radius.circular(10)),
        Paint()..color = q.$3.withValues(alpha: 0.14 * t),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(qRect, const Radius.circular(10)),
        Paint()..color = q.$3..style = PaintingStyle.stroke..strokeWidth = 1.6,
      );

      final hdr = Rect.fromLTWH(qRect.left, qRect.top, qRect.width, 22);
      canvas.drawRRect(
        RRect.fromRectAndCorners(hdr, topLeft: const Radius.circular(10), topRight: const Radius.circular(10)),
        Paint()..color = q.$3,
      );

      String title = q.$2;
      List<String> items = const [];
      if (q.$1 is Map) {
        final mp = q.$1 as Map;
        title = (mp['title'] ?? q.$2).toString();
        items = ((mp['items'] as List?) ?? const []).map((e) => e.toString()).toList();
      } else if (q.$1 is List) {
        items = (q.$1 as List).map((e) => e.toString()).toList();
      } else if (q.$1 is String) {
        items = [q.$1.toString()];
      }
      _drawText(canvas, title, hdr.center, color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800, maxWidth: hdr.width - 8);

      final maxItems = math.min(3, items.length);
      for (int i = 0; i < maxItems; i++) {
        final iy = hdr.bottom + 12 + i * ((qRect.height - 26) / math.max(1, maxItems));
        _drawText(
          canvas,
          '• ${items[i]}',
          Offset(qRect.center.dx, iy),
          color: ink,
          fontSize: 9.2,
          fontWeight: FontWeight.w600,
          maxWidth: qRect.width - 10,
        );
      }
    }
  }

  // ===========================================================================
  // 24. MEMORY ARRAY / STACK (`memory_array`): celdas indexadas + puntero
  // ===========================================================================
  static void _paintMemoryArray(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double phase,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawCardShell(canvas, rect, isDarkBg, accent: el.color);
    final values = ((m['values'] ?? m['items'] ?? [4, 7, 12, 19, 25]) as List)
        .map((e) => e.toString())
        .toList();
    if (values.isEmpty) return;

    final hiIdx = _toInt(m['pointer'] ?? m['highlight'], 0).clamp(0, values.length - 1);
    final pointerLabel = (m['pointerLabel'] ?? 'i = $hiIdx').toString();
    final inner = card.deflate(14);
    final cellW = math.min(56.0, inner.width / values.length);
    final totalW = cellW * values.length;
    final startX = inner.center.dx - totalW / 2;
    final cellH = 44.0;
    final cy = inner.center.dy;
    final ink = isDarkBg ? Colors.white : const Color(0xFF0F172A);
    final muted = isDarkBg ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    for (int i = 0; i < values.length; i++) {
      final cRect = Rect.fromLTWH(startX + i * cellW, cy - cellH / 2, cellW, cellH);
      final isHi = i == hiIdx;
      canvas.drawRect(
        cRect,
        Paint()..color = isHi ? el.color.withValues(alpha: 0.24 * t) : (isDarkBg ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC)),
      );
      canvas.drawRect(
        cRect,
        Paint()
          ..color = isHi ? el.color : muted.withValues(alpha: 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isHi ? 2.4 : 1.3,
      );
      _drawText(canvas, values[i], cRect.center, color: isHi ? el.color : ink, fontSize: 13, fontWeight: FontWeight.w800, maxWidth: cellW - 4);
      _drawText(canvas, '[$i]', Offset(cRect.center.dx, cRect.bottom + 12), color: muted, fontSize: 9.5, fontWeight: FontWeight.w700);
    }

    // Puntero animado arriba de la celda destacada
    final px = startX + (hiIdx + 0.5) * cellW;
    final bob = math.sin(phase * 2 * math.pi) * 3.0;
    _drawArrowLine(canvas, Offset(px, cy - cellH / 2 - 32 + bob), Offset(px, cy - cellH / 2 - 5 + bob), const Color(0xFFEF4444), strokeWidth: 2.2, headSize: 6);
    _drawText(canvas, pointerLabel, Offset(px, cy - cellH / 2 - 42 + bob), color: const Color(0xFFEF4444), fontSize: 10.5, fontWeight: FontWeight.w800);
  }

  // ===========================================================================
  // 25. ASPA TABLE (`aspa_table`): tabla de edades con flechas cruzadas en X
  // ===========================================================================
  static void _paintAspaTable(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double phase,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final headers = ((m['headers'] ?? ['Pasado', 'Presente', 'Futuro']) as List)
        .map((e) => e.toString())
        .toList();
    final rows = ((m['rows'] ?? ['Yo', 'Tú']) as List)
        .map((e) => e.toString())
        .toList();
    final cellsRaw = (m['cells'] as List?) ?? const [];
    final cells = cellsRaw
        .whereType<List>()
        .map((r) => r.map((v) => v.toString()).toList())
        .toList();

    final cols = headers.length + 1;
    final totalRows = rows.length + 1;
    final colW = rect.width / cols;
    final rowH = rect.height / totalRows;

    final outer = RRect.fromRectAndRadius(rect, const Radius.circular(10));
    canvas.drawRRect(outer, Paint()..color = Colors.white);

    // Header
    final hdrRect = Rect.fromLTWH(rect.left, rect.top, rect.width, rowH);
    canvas.drawRRect(
      RRect.fromRectAndCorners(hdrRect, topLeft: const Radius.circular(10), topRight: const Radius.circular(10)),
      Paint()..color = el.color,
    );
    _drawText(
      canvas,
      (m['cornerLabel'] ?? '').toString(),
      Offset(rect.left + colW * 0.5, rect.top + rowH * 0.5),
      color: Colors.white,
      fontSize: 10.5,
      fontWeight: FontWeight.w800,
    );
    for (int c = 0; c < headers.length; c++) {
      _drawText(
        canvas,
        headers[c],
        Offset(rect.left + (c + 1.5) * colW, rect.top + rowH * 0.5),
        color: Colors.white,
        fontSize: 11,
        fontWeight: FontWeight.w800,
        maxWidth: colW - 6,
      );
    }

    // Filas y celdas
    for (int r = 0; r < rows.length; r++) {
      final y = rect.top + (r + 1) * rowH;
      if (r.isEven) {
        canvas.drawRect(
          Rect.fromLTWH(rect.left, y, rect.width, rowH),
          Paint()..color = const Color(0xFFECFDF5),
        );
      }
      _drawText(
        canvas,
        rows[r],
        Offset(rect.left + colW * 0.5, y + rowH * 0.5),
        color: const Color(0xFF0F172A),
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        maxWidth: colW - 6,
      );
      if (r < cells.length) {
        for (int c = 0; c < math.min(headers.length, cells[r].length); c++) {
          _drawText(
            canvas,
            cells[r][c],
            Offset(rect.left + (c + 1.5) * colW, y + rowH * 0.5),
            color: const Color(0xFF1E293B),
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            maxWidth: colW - 6,
          );
        }
      }
    }

    // Líneas de grilla
    final gridP = Paint()..color = const Color(0xFFCBD5E1)..strokeWidth = 1.0;
    for (int c = 1; c < cols; c++) {
      canvas.drawLine(Offset(rect.left + c * colW, rect.top), Offset(rect.left + c * colW, rect.bottom), gridP);
    }
    for (int r = 1; r < totalRows; r++) {
      canvas.drawLine(Offset(rect.left, rect.top + r * rowH), Offset(rect.right, rect.top + r * rowH), gridP);
    }
    canvas.drawRRect(outer, Paint()..color = el.color..style = PaintingStyle.stroke..strokeWidth = 1.6);

    // Flechas cruzadas en X (Método del Aspa) entre 2 columnas de datos
    if (rows.length >= 2 && headers.length >= 2) {
      final c1 = _toInt(m['crossCol1'], 0).clamp(0, headers.length - 2);
      final c2 = _toInt(m['crossCol2'], c1 + 1).clamp(c1 + 1, headers.length - 1);
      final x1 = rect.left + (c1 + 1.5) * colW;
      final x2 = rect.left + (c2 + 1.5) * colW;
      final y1 = rect.top + 1.5 * rowH;
      final y2 = rect.top + 2.5 * rowH;
      final pulse = 0.65 + 0.35 * math.sin(phase * 2 * math.pi);

      _drawArrowLine(
        canvas,
        Offset(x1 + 14, y1 + 8),
        Offset(x2 - 14, y2 - 8),
        const Color(0xFFEF4444).withValues(alpha: pulse * t),
        strokeWidth: 2.2,
        headSize: 5.5,
      );
      _drawArrowLine(
        canvas,
        Offset(x1 + 14, y2 - 8),
        Offset(x2 - 14, y1 + 8),
        const Color(0xFF10B981).withValues(alpha: pulse * t),
        strokeWidth: 2.2,
        headSize: 5.5,
      );
    }
  }

  // ===========================================================================
  // HELPERS DE DIBUJO VECTORIAL
  // ===========================================================================
  static Rect _drawCardShell(
    Canvas canvas,
    Rect rect,
    bool isDarkBg, {
    required Color accent,
  }) {
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(12));
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = isDarkBg
            ? const Color(0xFF0F172A).withValues(alpha: 0.72)
            : Colors.white.withValues(alpha: 0.94),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = accent.withValues(alpha: isDarkBg ? 0.55 : 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    return rect;
  }

  static void _drawNodePill(
    Canvas canvas,
    Offset center,
    String label,
    Color color,
    bool isDarkBg, {
    double width = 62,
    double height = 24,
    bool filled = false,
  }) {
    final r = Rect.fromCenter(center: center, width: width, height: height);
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(999));
    canvas.drawRRect(
      rr,
      Paint()..color = filled ? color : (isDarkBg ? const Color(0xFF1E293B) : Colors.white),
    );
    canvas.drawRRect(
      rr,
      Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 1.6,
    );
    _drawText(
      canvas,
      label,
      center,
      color: filled ? Colors.white : (isDarkBg ? Colors.white : const Color(0xFF0F172A)),
      fontSize: 9.5,
      fontWeight: FontWeight.w800,
      maxWidth: width - 8,
    );
  }

  static void _drawArrowLine(
    Canvas canvas,
    Offset a,
    Offset b,
    Color color, {
    double strokeWidth = 2.0,
    double headSize = 6.0,
  }) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    canvas.drawLine(a, b, paint);
    final angle = math.atan2(b.dy - a.dy, b.dx - a.dx);
    final p1 = Offset(b.dx - headSize * math.cos(angle - 0.45), b.dy - headSize * math.sin(angle - 0.45));
    final p2 = Offset(b.dx - headSize * math.cos(angle + 0.45), b.dy - headSize * math.sin(angle + 0.45));
    canvas.drawPath(
      Path()..moveTo(b.dx, b.dy)..lineTo(p1.dx, p1.dy)..lineTo(p2.dx, p2.dy)..close(),
      Paint()..color = color..isAntiAlias = true,
    );
  }

  static void _drawText(
    Canvas canvas,
    String text,
    Offset center, {
    required Color color,
    double fontSize = 11,
    FontWeight fontWeight = FontWeight.w600,
    double maxWidth = 140,
  }) {
    if (text.isEmpty) return;
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: fontWeight,
          height: 1.15,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      maxLines: 2,
      ellipsis: '…',
    )..layout(maxWidth: math.max(14, maxWidth));
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  static double _toDouble(dynamic v, double fallback) {
    if (v is num) return v.toDouble();
    return double.tryParse(v?.toString() ?? '') ?? fallback;
  }

  static int _toInt(dynamic v, int fallback) {
    if (v is int) return v;
    if (v is num) return v.round();
    return int.tryParse(v?.toString() ?? '') ?? fallback;
  }

  static String _fmtNum(double v) {
    if ((v - v.roundToDouble()).abs() < 0.05) return v.round().toString();
    return v.toStringAsFixed(1);
  }
}
