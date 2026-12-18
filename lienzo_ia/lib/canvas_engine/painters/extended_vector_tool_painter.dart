import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/ai_response_model.dart';
import '../utils/easy_json_normalizer.dart';

/// Segundo pintor vectorial modular de **30 motores gráficos paramétricos**
/// que alimentan más de **210 herramientas temáticas** (matemática avanzada,
/// física, química, biología, geografía, historia, economía, lengua, música,
/// lógica, informática y productividad) en lienzo 1:1 con código Dart puro.
class ExtendedVectorToolPainter {
  static const Set<String> supportedElementTypes = {
    'polar_plot',
    'vector_plane',
    'set_operations',
    'logic_gate',
    'truth_table',
    'periodic_tile',
    'chemical_reaction',
    'phase_diagram',
    'simple_machine',
    'solar_orbit',
    'concentric_layers',
    'dna_helix',
    'bio_system',
    'geo_compass_map',
    'music_staff',
    'syntax_tree',
    'story_arc',
    'grammar_cards',
    'kanban_board',
    'gantt_chart',
    'graph_network',
    'binary_tree',
    'gaussian_curve',
    'supply_demand',
    'probability_visual',
    'coordinate_transform',
    'measurement_gauge',
    'venn_three',
    'ishikawa_fishbone',
    'kpi_infographic',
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
      case 'polar_plot':
        _paintPolarPlot(canvas, rect, el, phase, t, isDarkBg);
        break;
      case 'vector_plane':
        _paintVectorPlane(canvas, rect, el, t, isDarkBg);
        break;
      case 'set_operations':
        _paintSetOperations(canvas, rect, el, t, isDarkBg);
        break;
      case 'logic_gate':
        _paintLogicGate(canvas, rect, el, phase, t, isDarkBg);
        break;
      case 'truth_table':
        _paintTruthTable(canvas, rect, el, t, isDarkBg);
        break;
      case 'periodic_tile':
        _paintPeriodicTile(canvas, rect, el, t, isDarkBg);
        break;
      case 'chemical_reaction':
        _paintChemicalReaction(canvas, rect, el, phase, t, isDarkBg);
        break;
      case 'phase_diagram':
        _paintPhaseDiagram(canvas, rect, el, phase, t, isDarkBg);
        break;
      case 'simple_machine':
        _paintSimpleMachine(canvas, rect, el, phase, t, isDarkBg);
        break;
      case 'solar_orbit':
        _paintSolarOrbit(canvas, rect, el, phase, t, isDarkBg);
        break;
      case 'concentric_layers':
        _paintConcentricLayers(canvas, rect, el, t, isDarkBg);
        break;
      case 'dna_helix':
        _paintDnaHelix(canvas, rect, el, phase, t, isDarkBg);
        break;
      case 'bio_system':
        _paintBioSystem(canvas, rect, el, phase, t, isDarkBg);
        break;
      case 'geo_compass_map':
        _paintGeoCompassMap(canvas, rect, el, phase, t, isDarkBg);
        break;
      case 'music_staff':
        _paintMusicStaff(canvas, rect, el, t, isDarkBg);
        break;
      case 'syntax_tree':
        _paintSyntaxTree(canvas, rect, el, t, isDarkBg);
        break;
      case 'story_arc':
        _paintStoryArc(canvas, rect, el, t, isDarkBg);
        break;
      case 'grammar_cards':
        _paintGrammarCards(canvas, rect, el, t, isDarkBg);
        break;
      case 'kanban_board':
        _paintKanbanBoard(canvas, rect, el, t, isDarkBg);
        break;
      case 'gantt_chart':
        _paintGanttChart(canvas, rect, el, t, isDarkBg);
        break;
      case 'graph_network':
        _paintGraphNetwork(canvas, rect, el, phase, t, isDarkBg);
        break;
      case 'binary_tree':
        _paintBinaryTree(canvas, rect, el, t, isDarkBg);
        break;
      case 'gaussian_curve':
        _paintGaussianCurve(canvas, rect, el, t, isDarkBg);
        break;
      case 'supply_demand':
        _paintSupplyDemand(canvas, rect, el, t, isDarkBg);
        break;
      case 'probability_visual':
        _paintProbabilityVisual(canvas, rect, el, t, isDarkBg);
        break;
      case 'coordinate_transform':
        _paintCoordinateTransform(canvas, rect, el, t, isDarkBg);
        break;
      case 'measurement_gauge':
        _paintMeasurementGauge(canvas, rect, el, t, isDarkBg);
        break;
      case 'venn_three':
        _paintVennThree(canvas, rect, el, t, isDarkBg);
        break;
      case 'ishikawa_fishbone':
        _paintIshikawa(canvas, rect, el, t, isDarkBg);
        break;
      case 'kpi_infographic':
        _paintKpiInfographic(canvas, rect, el, t, isDarkBg);
        break;
    }
  }

  // ===========================================================================
  // 1. POLAR PLOT (`polar_plot`): rosas polares, cardioide, espiral, cónicas
  // ===========================================================================
  static void _paintPolarPlot(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double phase,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final c = card.center;
    final maxR = math.min(card.width, card.height) * 0.39;
    final muted = _muted(isDarkBg);
    final shape = (m['curve'] ?? m['kind'] ?? 'rose').toString().toLowerCase();
    final k = _num(m['petals'] ?? m['k'], 4);

    for (int i = 1; i <= 3; i++) {
      canvas.drawCircle(
        c,
        maxR * (i / 3),
        Paint()
          ..color = muted.withValues(alpha: 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }
    canvas.drawLine(Offset(c.dx - maxR - 8, c.dy), Offset(c.dx + maxR + 8, c.dy), Paint()..color = muted.withValues(alpha: 0.4));
    canvas.drawLine(Offset(c.dx, c.dy - maxR - 8), Offset(c.dx, c.dy + maxR + 8), Paint()..color = muted.withValues(alpha: 0.4));

    final path = Path();
    const steps = 180;
    final maxTheta = (shape.contains('spiral') ? 6 * math.pi : 2 * math.pi) * t;
    for (int i = 0; i <= steps; i++) {
      final th = (i / steps) * maxTheta;
      double rNorm;
      if (shape.contains('cardioid')) {
        rNorm = 0.5 * (1 + math.cos(th));
      } else if (shape.contains('spiral')) {
        rNorm = (th / (6 * math.pi)).clamp(0.0, 1.0);
      } else if (shape.contains('ellipse')) {
        final px = c.dx + math.cos(th) * maxR * 0.92;
        final py = c.dy - math.sin(th) * maxR * 0.56;
        if (i == 0) {
          path.moveTo(px, py);
        } else {
          path.lineTo(px, py);
        }
        continue;
      } else {
        rNorm = math.cos(k * th).abs();
      }
      final px = c.dx + math.cos(th) * rNorm * maxR;
      final py = c.dy - math.sin(th) * rNorm * maxR;
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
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
    _text(
      canvas,
      (m['formula'] ?? m['label'] ?? 'r(θ) = cos(${k.round()}θ)').toString(),
      Offset(card.center.dx, card.top + 14),
      color: el.color,
      size: 11,
      weight: FontWeight.w800,
    );
  }

  // ===========================================================================
  // 2. VECTOR PLANE (`vector_plane`): suma vectorial, resultante y componentes
  // ===========================================================================
  static void _paintVectorPlane(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final inner = card.deflate(20);
    final ox = inner.left + inner.width * 0.25;
    final oy = inner.bottom - inner.height * 0.22;
    final muted = _muted(isDarkBg);

    // Ejes
    _arrow(canvas, Offset(inner.left, oy), Offset(inner.right, oy), muted.withValues(alpha: 0.6), w: 1.3, head: 5);
    _arrow(canvas, Offset(ox, inner.bottom), Offset(ox, inner.top), muted.withValues(alpha: 0.6), w: 1.3, head: 5);
    _text(canvas, 'X', Offset(inner.right - 6, oy + 11), color: muted, size: 9.5, weight: FontWeight.w800);
    _text(canvas, 'Y', Offset(ox - 11, inner.top + 6), color: muted, size: 9.5, weight: FontWeight.w800);

    final rawVecs = (m['vectors'] as List?)?.whereType<Map>().toList() ??
        [
          {'dx': 4, 'dy': 1, 'label': 'A', 'color': '#2563EB'},
          {'dx': 1, 'dy': 3, 'label': 'B', 'color': '#10B981'},
        ];
    double maxCoord = 1.0;
    double sumX = 0, sumY = 0;
    for (final v in rawVecs) {
      final dx = _num(v['dx'] ?? v['x'], 3);
      final dy = _num(v['dy'] ?? v['y'], 2);
      sumX += dx;
      sumY += dy;
      maxCoord = math.max(maxCoord, math.max(dx.abs(), dy.abs()));
    }
    maxCoord = math.max(maxCoord, math.max(sumX.abs(), sumY.abs())) * 1.18;
    final scaleX = (inner.right - ox - 14) / maxCoord;
    final scaleY = (oy - inner.top - 14) / maxCoord;
    final s = math.min(scaleX, scaleY);

    Offset toPt(double x, double y) => Offset(ox + x * s, oy - y * s);
    final origin = Offset(ox, oy);

    // Vectores individuales + componentes si solo hay 1
    for (int i = 0; i < rawVecs.length; i++) {
      final v = rawVecs[i];
      final dx = _num(v['dx'] ?? v['x'], 3) * t;
      final dy = _num(v['dy'] ?? v['y'], 2) * t;
      final c = parseHexColor(v['color'], EasyJsonNormalizer.harmonicPalette[i % EasyJsonNormalizer.harmonicPalette.length]);
      final end = toPt(dx, dy);
      _arrow(canvas, origin, end, c, w: 2.6, head: 7);
      _text(canvas, (v['label'] ?? 'v${i + 1}').toString(), end + const Offset(10, -8), color: c, size: 11, weight: FontWeight.w900);

      if (rawVecs.length == 1 || m['components'] == true) {
        final px = toPt(dx, 0);
        canvas.drawLine(px, end, Paint()..color = c.withValues(alpha: 0.45)..strokeWidth = 1.4);
        _arrow(canvas, origin, px, const Color(0xFF0EA5E9), w: 1.8, head: 5);
        _text(canvas, 'Vx=${_fmt(dx)}', Offset((origin.dx + px.dx) / 2, oy + 12), color: const Color(0xFF0EA5E9), size: 9, weight: FontWeight.w800);
        _text(canvas, 'Vy=${_fmt(dy)}', Offset(end.dx + 18, (oy + end.dy) / 2), color: const Color(0xFFF59E0B), size: 9, weight: FontWeight.w800);
      }
    }

    // Resultante R = A + B
    if (rawVecs.length >= 2 && m['resultant'] != false) {
      final rEnd = toPt(sumX * t, sumY * t);
      for (final v in rawVecs.take(2)) {
        final end = toPt(_num(v['dx'] ?? v['x'], 0) * t, _num(v['dy'] ?? v['y'], 0) * t);
        canvas.drawLine(end, rEnd, Paint()..color = muted.withValues(alpha: 0.45)..strokeWidth = 1.2);
      }
      _arrow(canvas, origin, rEnd, const Color(0xFFEF4444), w: 3.0, head: 8);
      _text(
        canvas,
        (m['resultLabel'] ?? 'R=(${_fmt(sumX)}, ${_fmt(sumY)})').toString(),
        rEnd + const Offset(0, -13),
        color: const Color(0xFFEF4444),
        size: 10.5,
        weight: FontWeight.w900,
      );
    }
  }

  // ===========================================================================
  // 3. SET OPERATIONS (`set_operations`): A∪B, A∩B, A-B, A△B, Aᶜ sombreados
  // ===========================================================================
  static void _paintSetOperations(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final op = (m['op'] ?? m['operation'] ?? 'intersection').toString().toLowerCase();
    final aName = (m['a'] ?? 'A').toString();
    final bName = (m['b'] ?? 'B').toString();
    final ink = _ink(isDarkBg);
    final r = math.min(card.width * 0.24, card.height * 0.34);
    final cA = Offset(card.center.dx - r * 0.52, card.center.dy + 4);
    final cB = Offset(card.center.dx + r * 0.52, card.center.dy + 4);
    final pA = Path()..addOval(Rect.fromCircle(center: cA, radius: r));
    final pB = Path()..addOval(Rect.fromCircle(center: cB, radius: r));
    final pU = Path()..addRRect(RRect.fromRectAndRadius(card.deflate(14), const Radius.circular(10)));

    Path shaded;
    String sym;
    if (op.contains('union') || op == 'u') {
      shaded = Path.combine(PathOperation.union, pA, pB);
      sym = '$aName ∪ $bName';
    } else if (op.contains('diff') || op.contains('minus') || op == '-') {
      shaded = Path.combine(PathOperation.difference, pA, pB);
      sym = '$aName − $bName';
    } else if (op.contains('sym') || op.contains('xor') || op.contains('delta')) {
      shaded = Path.combine(PathOperation.xor, pA, pB);
      sym = '$aName △ $bName';
    } else if (op.contains('comp')) {
      shaded = Path.combine(PathOperation.difference, pU, pA);
      sym = '$aNameᶜ (Complemento)';
    } else {
      shaded = Path.combine(PathOperation.intersect, pA, pB);
      sym = '$aName ∩ $bName';
    }

    canvas.drawPath(shaded, Paint()..color = el.color.withValues(alpha: 0.38 * t));
    canvas.drawPath(pA, Paint()..color = const Color(0xFF2563EB)..style = PaintingStyle.stroke..strokeWidth = 2.2);
    if (!op.contains('comp')) {
      canvas.drawPath(pB, Paint()..color = const Color(0xFFEC4899)..style = PaintingStyle.stroke..strokeWidth = 2.2);
      _text(canvas, bName, cB + Offset(r * 0.42, 0), color: ink, size: 13, weight: FontWeight.w900);
    }
    _text(canvas, aName, cA - Offset(r * 0.42, 0), color: ink, size: 13, weight: FontWeight.w900);
    _text(canvas, (m['label'] ?? sym).toString(), Offset(card.center.dx, card.top + 16), color: el.color, size: 12.5, weight: FontWeight.w900);
  }

  // ===========================================================================
  // 4. LOGIC GATE (`logic_gate`): AND, OR, NOT, XOR, NAND, NOR animados
  // ===========================================================================
  static void _paintLogicGate(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double phase,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final gate = (m['gate'] ?? 'AND').toString().toUpperCase();
    final a = _num(m['a'], 1) > 0;
    final b = _num(m['b'], 1) > 0;
    bool out;
    switch (gate) {
      case 'OR':
        out = a || b;
        break;
      case 'NOT':
        out = !a;
        break;
      case 'XOR':
        out = a != b;
        break;
      case 'NAND':
        out = !(a && b);
        break;
      case 'NOR':
        out = !(a || b);
        break;
      case 'AND':
      default:
        out = a && b;
        break;
    }

    final c = card.center;
    final ink = _ink(isDarkBg);
    final onC = const Color(0xFF10B981);
    final offC = const Color(0xFF64748B);

    // Entradas
    if (gate == 'NOT') {
      canvas.drawLine(Offset(card.left + 32, c.dy), Offset(c.dx - 34, c.dy), Paint()..color = a ? onC : offC..strokeWidth = 3);
      _pill(canvas, Offset(card.left + 26, c.dy), 'A=${a ? 1 : 0}', a ? onC : offC, isDarkBg, w: 42);
    } else {
      canvas.drawLine(Offset(card.left + 32, c.dy - 22), Offset(c.dx - 34, c.dy - 22), Paint()..color = a ? onC : offC..strokeWidth = 3);
      canvas.drawLine(Offset(card.left + 32, c.dy + 22), Offset(c.dx - 34, c.dy + 22), Paint()..color = b ? onC : offC..strokeWidth = 3);
      _pill(canvas, Offset(card.left + 26, c.dy - 22), 'A=${a ? 1 : 0}', a ? onC : offC, isDarkBg, w: 42);
      _pill(canvas, Offset(card.left + 26, c.dy + 22), 'B=${b ? 1 : 0}', b ? onC : offC, isDarkBg, w: 42);
    }

    // Salida
    canvas.drawLine(Offset(c.dx + 38, c.dy), Offset(card.right - 34, c.dy), Paint()..color = out ? onC : offC..strokeWidth = 3);
    _pill(canvas, Offset(card.right - 28, c.dy), 'S=${out ? 1 : 0}', out ? onC : offC, isDarkBg, w: 44, filled: out);

    // Cuerpo de la compuerta
    final body = Rect.fromCenter(center: c, width: 72, height: 68);
    final rrect = RRect.fromRectAndCorners(
      body,
      topLeft: const Radius.circular(6),
      bottomLeft: const Radius.circular(6),
      topRight: const Radius.circular(34),
      bottomRight: const Radius.circular(34),
    );
    canvas.drawRRect(rrect, Paint()..color = el.color.withValues(alpha: 0.20 * t));
    canvas.drawRRect(rrect, Paint()..color = el.color..style = PaintingStyle.stroke..strokeWidth = 2.6);
    if (gate.startsWith('N')) {
      canvas.drawCircle(Offset(body.right + 5, c.dy), 5, Paint()..color = el.color..style = PaintingStyle.stroke..strokeWidth = 2.2);
    }
    _text(canvas, gate, c, color: ink, size: 13.5, weight: FontWeight.w900);
  }

  // ===========================================================================
  // 5. TRUTH TABLE (`truth_table`): lógica proposicional V/F coloreada
  // ===========================================================================
  static void _paintTruthTable(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final headers = ((m['headers'] ?? ['p', 'q', 'p ∧ q', 'p ⇒ q']) as List).map((e) => e.toString()).toList();
    final rowsRaw = (m['rows'] as List?) ??
        const [
          ['V', 'V', 'V', 'V'],
          ['V', 'F', 'F', 'F'],
          ['F', 'V', 'F', 'V'],
          ['F', 'F', 'F', 'V'],
        ];
    final rows = rowsRaw.whereType<List>().map((r) => r.map((v) => v.toString()).toList()).toList();
    final cols = headers.length.clamp(1, 6);
    final totalRows = rows.length + 1;
    final colW = rect.width / cols;
    final rowH = rect.height / totalRows;

    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(10));
    canvas.drawRRect(rr, Paint()..color = isDarkBg ? const Color(0xFF0F172A) : Colors.white);
    canvas.drawRRect(
      RRect.fromRectAndCorners(Rect.fromLTWH(rect.left, rect.top, rect.width, rowH), topLeft: const Radius.circular(10), topRight: const Radius.circular(10)),
      Paint()..color = el.color,
    );
    for (int c = 0; c < cols; c++) {
      _text(canvas, headers[c], Offset(rect.left + (c + 0.5) * colW, rect.top + rowH * 0.5), color: Colors.white, size: 11, weight: FontWeight.w800, maxWidth: colW - 4);
    }
    for (int r = 0; r < rows.length; r++) {
      final y = rect.top + (r + 1) * rowH;
      for (int c = 0; c < math.min(cols, rows[r].length); c++) {
        final v = rows[r][c].trim().toUpperCase();
        final isTrue = v == 'V' || v == 'T' || v == '1';
        final isFalse = v == 'F' || v == '0';
        final cellC = isTrue
            ? const Color(0xFF10B981)
            : (isFalse ? const Color(0xFFEF4444) : _ink(isDarkBg));
        if (c == cols - 1) {
          canvas.drawRect(Rect.fromLTWH(rect.left + c * colW, y, colW, rowH), Paint()..color = cellC.withValues(alpha: 0.14 * t));
        }
        _text(canvas, rows[r][c], Offset(rect.left + (c + 0.5) * colW, y + rowH * 0.5), color: cellC, size: 11.5, weight: FontWeight.w800);
      }
      canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), Paint()..color = const Color(0xFFCBD5E1).withValues(alpha: 0.5));
    }
    canvas.drawRRect(rr, Paint()..color = el.color..style = PaintingStyle.stroke..strokeWidth = 1.6);
  }

  // ===========================================================================
  // 6. PERIODIC TILE (`periodic_tile`): ficha de elemento(s) químico(s)
  // ===========================================================================
  static void _paintPeriodicTile(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final rawList = (m['elements'] as List?)?.whereType<Map>().toList() ??
        [
          {
            'z': m['z'] ?? 6,
            'symbol': m['symbol'] ?? 'C',
            'name': m['name'] ?? 'Carbono',
            'mass': m['mass'] ?? '12.011',
            'group': m['group'] ?? 'No metal',
            'color': m['color'] ?? '#10B981',
          }
        ];
    final n = rawList.length.clamp(1, 3);
    final inner = card.deflate(14);
    final slotW = inner.width / n;
    final tileW = math.min(132.0, slotW - 10);
    final tileH = math.min(160.0, inner.height - 16);

    for (int i = 0; i < n; i++) {
      final item = rawList[i];
      final color = parseHexColor(item['color'], EasyJsonNormalizer.harmonicPalette[i % EasyJsonNormalizer.harmonicPalette.length]);
      final cx = inner.left + (i + 0.5) * slotW;
      final tile = Rect.fromCenter(center: Offset(cx, inner.center.dy), width: tileW, height: tileH);
      final rr = RRect.fromRectAndRadius(tile, const Radius.circular(12));
      canvas.drawRRect(rr, Paint()..color = color.withValues(alpha: 0.16 * t));
      canvas.drawRRect(rr, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 2.6);

      _text(canvas, 'Z = ${item['z'] ?? ''}', Offset(tile.left + 26, tile.top + 16), color: color, size: 11, weight: FontWeight.w800);
      _text(canvas, (item['mass'] ?? '').toString(), Offset(tile.right - 26, tile.top + 16), color: _muted(isDarkBg), size: 9.5, weight: FontWeight.w700);
      _text(canvas, (item['symbol'] ?? 'X').toString(), tile.center + const Offset(0, -6), color: _ink(isDarkBg), size: n == 1 ? 42 : 28, weight: FontWeight.w900);
      _text(canvas, (item['name'] ?? '').toString(), Offset(tile.center.dx, tile.bottom - 30), color: _ink(isDarkBg), size: 12, weight: FontWeight.w800, maxWidth: tileW - 10);
      _text(canvas, (item['group'] ?? '').toString(), Offset(tile.center.dx, tile.bottom - 14), color: color, size: 9.5, weight: FontWeight.w700, maxWidth: tileW - 10);
    }
  }

  // ===========================================================================
  // 7. CHEMICAL REACTION (`chemical_reaction`): reactivos -> productos
  // ===========================================================================
  static void _paintChemicalReaction(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double phase,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final reactants = ((m['reactants'] ?? ['2 H₂', 'O₂']) as List).map((e) => e.toString()).toList();
    final products = ((m['products'] ?? ['2 H₂O']) as List).map((e) => e.toString()).toList();
    final catalyst = (m['catalyst'] ?? m['condition'] ?? 'Δ').toString();
    final inner = card.deflate(14);
    final cy = inner.center.dy;

    final leftRect = Rect.fromLTWH(inner.left, cy - 42, inner.width * 0.40, 84);
    final rightRect = Rect.fromLTWH(inner.right - inner.width * 0.40, cy - 42, inner.width * 0.40, 84);

    canvas.drawRRect(RRect.fromRectAndRadius(leftRect, const Radius.circular(10)), Paint()..color = const Color(0xFF2563EB).withValues(alpha: 0.14 * t));
    canvas.drawRRect(RRect.fromRectAndRadius(leftRect, const Radius.circular(10)), Paint()..color = const Color(0xFF2563EB)..style = PaintingStyle.stroke..strokeWidth = 1.8);
    _text(canvas, 'Reactivos', Offset(leftRect.center.dx, leftRect.top - 11), color: const Color(0xFF2563EB), size: 10, weight: FontWeight.w800);
    _text(canvas, reactants.join(' + '), leftRect.center, color: _ink(isDarkBg), size: 14, weight: FontWeight.w900, maxWidth: leftRect.width - 10);

    canvas.drawRRect(RRect.fromRectAndRadius(rightRect, const Radius.circular(10)), Paint()..color = const Color(0xFF10B981).withValues(alpha: 0.14 * t));
    canvas.drawRRect(RRect.fromRectAndRadius(rightRect, const Radius.circular(10)), Paint()..color = const Color(0xFF10B981)..style = PaintingStyle.stroke..strokeWidth = 1.8);
    _text(canvas, 'Productos', Offset(rightRect.center.dx, rightRect.top - 11), color: const Color(0xFF10B981), size: 10, weight: FontWeight.w800);
    _text(canvas, products.join(' + '), rightRect.center, color: _ink(isDarkBg), size: 14, weight: FontWeight.w900, maxWidth: rightRect.width - 10);

    _arrow(canvas, Offset(leftRect.right + 6, cy), Offset(rightRect.left - 6, cy), const Color(0xFFF59E0B), w: 2.8, head: 7);
    if (catalyst.isNotEmpty) {
      _text(canvas, catalyst, Offset(inner.center.dx, cy - 16), color: const Color(0xFFD97706), size: 10.5, weight: FontWeight.w800);
    }
    if (m['balance'] != null) {
      _text(canvas, m['balance'].toString(), Offset(inner.center.dx, inner.bottom - 14), color: _muted(isDarkBg), size: 10, weight: FontWeight.w700, maxWidth: inner.width);
    }
  }

  // ===========================================================================
  // 8. PHASE DIAGRAM / HEATING CURVE (`phase_diagram`)
  // ===========================================================================
  static void _paintPhaseDiagram(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double phase,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final p = Rect.fromLTRB(card.left + 32, card.top + 22, card.right - 16, card.bottom - 26);
    final muted = _muted(isDarkBg);
    _arrow(canvas, p.bottomLeft, p.topLeft, muted, w: 1.4, head: 5);
    _arrow(canvas, p.bottomLeft, p.bottomRight, muted, w: 1.4, head: 5);
    _text(canvas, (m['yLabel'] ?? 'T (°C)').toString(), Offset(p.left + 18, p.top - 10), color: muted, size: 9, weight: FontWeight.w800);
    _text(canvas, (m['xLabel'] ?? 'Calor (Q)').toString(), Offset(p.right - 26, p.bottom + 12), color: muted, size: 9, weight: FontWeight.w800);

    final pts = [
      Offset(p.left + 4, p.bottom - 8),
      Offset(p.left + p.width * 0.20, p.bottom - p.height * 0.32),
      Offset(p.left + p.width * 0.42, p.bottom - p.height * 0.32),
      Offset(p.left + p.width * 0.64, p.bottom - p.height * 0.72),
      Offset(p.left + p.width * 0.84, p.bottom - p.height * 0.72),
      Offset(p.right - 4, p.top + 8),
    ];
    final segColors = const [
      Color(0xFF3B82F6),
      Color(0xFF06B6D4),
      Color(0xFF10B981),
      Color(0xFFF59E0B),
      Color(0xFFEF4444),
    ];
    final labels = ((m['labels'] ?? ['Sólido', 'Fusión', 'Líquido', 'Ebullición', 'Gas']) as List)
        .map((e) => e.toString())
        .toList();

    for (int i = 0; i < pts.length - 1; i++) {
      final segT = ((t * 5) - i).clamp(0.0, 1.0);
      if (segT <= 0) continue;
      final b = Offset.lerp(pts[i], pts[i + 1], segT)!;
      canvas.drawLine(pts[i], b, Paint()..color = segColors[i]..strokeWidth = 3.0..strokeCap = StrokeCap.round);
      if (i < labels.length && segT > 0.6) {
        final mid = Offset.lerp(pts[i], pts[i + 1], 0.5)!;
        _text(canvas, labels[i], mid + Offset(0, i.isOdd ? -11 : 12), color: segColors[i], size: 9, weight: FontWeight.w800);
      }
    }
  }

  // ===========================================================================
  // 9. SIMPLE MACHINE (`simple_machine`): palanca, polea, plano inclinado
  // ===========================================================================
  static void _paintSimpleMachine(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double phase,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final kind = (m['kind'] ?? 'lever').toString().toLowerCase();
    final ink = _ink(isDarkBg);
    final cx = card.center.dx;
    final cy = card.center.dy + 12;

    if (kind.contains('pulley') || kind.contains('polea')) {
      final topY = card.top + 22;
      canvas.drawLine(Offset(cx - 50, topY), Offset(cx + 50, topY), Paint()..color = ink..strokeWidth = 3);
      final wheelC = Offset(cx, topY + 34);
      canvas.drawCircle(wheelC, 22, Paint()..color = el.color.withValues(alpha: 0.2));
      canvas.drawCircle(wheelC, 22, Paint()..color = el.color..style = PaintingStyle.stroke..strokeWidth = 2.8);
      final shift = math.sin(phase * 2 * math.pi) * 6;
      // Cuerdas y peso
      canvas.drawLine(Offset(cx - 22, wheelC.dy), Offset(cx - 22, cy + 36 + shift), Paint()..color = const Color(0xFFD97706)..strokeWidth = 2.2);
      canvas.drawLine(Offset(cx + 22, wheelC.dy), Offset(cx + 22, cy + 36 - shift), Paint()..color = const Color(0xFFD97706)..strokeWidth = 2.2);
      final box = Rect.fromCenter(center: Offset(cx - 22, cy + 50 + shift), width: 38, height: 28);
      canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(6)), Paint()..color = const Color(0xFFEF4444));
      _text(canvas, (m['load'] ?? 'P').toString(), box.center, color: Colors.white, size: 11, weight: FontWeight.w900);
      _arrow(canvas, Offset(cx + 22, cy + 36 - shift), Offset(cx + 22, cy + 68 - shift), const Color(0xFF10B981), w: 2.8, head: 7);
      _text(canvas, (m['effort'] ?? 'F').toString(), Offset(cx + 42, cy + 52 - shift), color: const Color(0xFF10B981), size: 11, weight: FontWeight.w900);
    } else {
      // Palanca con fulcro triangular
      final tilt = math.sin(phase * 2 * math.pi) * 0.06;
      final fulcX = cx + _num(m['fulcrumOffset'], 0).clamp(-40.0, 40.0);
      final tri = Path()
        ..moveTo(fulcX, cy + 6)
        ..lineTo(fulcX - 18, cy + 36)
        ..lineTo(fulcX + 18, cy + 36)
        ..close();
      canvas.drawPath(tri, Paint()..color = const Color(0xFFF59E0B));
      _text(canvas, 'Fulcro', Offset(fulcX, cy + 48), color: ink, size: 9.5, weight: FontWeight.w800);

      canvas.save();
      canvas.translate(fulcX, cy + 4);
      canvas.rotate(tilt);
      canvas.drawLine(const Offset(-110, 0), const Offset(110, 0), Paint()..color = el.color..strokeWidth = 5..strokeCap = StrokeCap.round);
      final loadBox = Rect.fromCenter(center: const Offset(-86, -18), width: 36, height: 28);
      canvas.drawRRect(RRect.fromRectAndRadius(loadBox, const Radius.circular(5)), Paint()..color = const Color(0xFFEF4444));
      _text(canvas, (m['load'] ?? 'R').toString(), loadBox.center, color: Colors.white, size: 11, weight: FontWeight.w900);
      _arrow(canvas, const Offset(86, -42), const Offset(86, -6), const Color(0xFF10B981), w: 2.8, head: 7);
      _text(canvas, (m['effort'] ?? 'F').toString(), const Offset(86, -54), color: const Color(0xFF10B981), size: 11, weight: FontWeight.w900);
      canvas.restore();
    }
  }

  // ===========================================================================
  // 10. SOLAR ORBIT (`solar_orbit`): sistema solar, órbitas, fases lunares
  // ===========================================================================
  static void _paintSolarOrbit(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double phase,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, true, el.color);
    final c = card.center;
    final bodies = ((m['bodies'] ?? ['Mercurio', 'Venus', 'Tierra', 'Marte']) as List).map((e) => e.toString()).toList();
    final sunLabel = (m['center'] ?? 'Sol').toString();

    // Sol central
    canvas.drawCircle(c, 22 * t, Paint()..color = const Color(0xFFF59E0B));
    canvas.drawCircle(c, 28 * t, Paint()..color = const Color(0xFFFDE047).withValues(alpha: 0.25));
    _text(canvas, sunLabel, c, color: const Color(0xFF78350F), size: 10, weight: FontWeight.w900);

    final maxR = math.min(card.width, card.height) * 0.44;
    final n = bodies.length.clamp(1, 6);
    for (int i = 0; i < n; i++) {
      final rx = 38 + (maxR - 38) * ((i + 1) / n);
      final ry = rx * 0.68;
      canvas.drawOval(
        Rect.fromCenter(center: c, width: rx * 2, height: ry * 2),
        Paint()..color = Colors.white.withValues(alpha: 0.22)..style = PaintingStyle.stroke..strokeWidth = 1.1,
      );
      final angle = phase * 2 * math.pi * (1.2 / (i + 1)) + i * 1.3;
      final px = c.dx + math.cos(angle) * rx;
      final py = c.dy + math.sin(angle) * ry;
      final pc = EasyJsonNormalizer.harmonicPalette[i % EasyJsonNormalizer.harmonicPalette.length];
      canvas.drawCircle(Offset(px, py), 6.5 * t, Paint()..color = pc);
      _text(canvas, bodies[i], Offset(px, py - 12), color: Colors.white, size: 8.5, weight: FontWeight.w700);
    }
  }

  // ===========================================================================
  // 11. CONCENTRIC LAYERS (`concentric_layers`): capas Tierra/atmósfera/suelo
  // ===========================================================================
  static void _paintConcentricLayers(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final layers = ((m['layers'] ?? ['Corteza', 'Manto', 'Núcleo Ext.', 'Núcleo Int.']) as List)
        .map((e) => e.toString())
        .toList();
    final colors = const [
      Color(0xFF0EA5E9),
      Color(0xFFF97316),
      Color(0xFFEF4444),
      Color(0xFFFACC15),
      Color(0xFF8B5CF6),
    ];
    final c = Offset(card.left + card.width * 0.40, card.center.dy);
    final maxR = math.min(card.width * 0.34, card.height * 0.42);
    final n = layers.length.clamp(1, 5);
    final ink = _ink(isDarkBg);

    for (int i = 0; i < n; i++) {
      final r = maxR * (1 - i / (n + 0.4)) * t;
      final col = colors[i % colors.length];
      canvas.drawCircle(c, r, Paint()..color = col.withValues(alpha: 0.82));
      canvas.drawCircle(c, r, Paint()..color = Colors.white.withValues(alpha: 0.6)..style = PaintingStyle.stroke..strokeWidth = 1.2);

      // Etiqueta limpia a la derecha
      final ly = card.top + 28 + i * ((card.height - 56) / math.max(1, n - 1));
      final lx = card.right - 66;
      final anchor = Offset(c.dx + r * 0.72, c.dy - r * 0.25 + i * 4);
      canvas.drawLine(anchor, Offset(lx - 42, ly), Paint()..color = col..strokeWidth = 1.4);
      _pill(canvas, Offset(lx, ly), layers[i], col, isDarkBg, w: 92, h: 22);
    }
    if (m['title'] != null) {
      _text(canvas, m['title'].toString(), Offset(card.center.dx, card.top + 13), color: ink, size: 11, weight: FontWeight.w800);
    }
  }

  // ===========================================================================
  // 12. DNA HELIX (`dna_helix`): doble hélice con pares de bases A-T / C-G
  // ===========================================================================
  static void _paintDnaHelix(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double phase,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final pairs = ((m['pairs'] ?? ['A-T', 'C-G', 'T-A', 'G-C', 'A-T', 'C-G']) as List).map((e) => e.toString()).toList();
    final inner = card.deflate(18);
    final midY = inner.center.dy;
    final amp = inner.height * 0.30;
    final n = pairs.length.clamp(3, 8);
    final p1 = Path();
    final p2 = Path();

    for (int i = 0; i <= 60; i++) {
      final frac = (i / 60) * t;
      final x = inner.left + frac * inner.width;
      final a = frac * 2.2 * math.pi + phase * 2 * math.pi;
      final y1 = midY + math.sin(a) * amp;
      final y2 = midY - math.sin(a) * amp;
      if (i == 0) {
        p1.moveTo(x, y1);
        p2.moveTo(x, y2);
      } else {
        p1.lineTo(x, y1);
        p2.lineTo(x, y2);
      }
    }

    for (int i = 0; i < n; i++) {
      final frac = (i + 1) / (n + 1);
      if (frac > t) continue;
      final x = inner.left + frac * inner.width;
      final a = frac * 2.2 * math.pi + phase * 2 * math.pi;
      final y1 = midY + math.sin(a) * amp;
      final y2 = midY - math.sin(a) * amp;
      final col = EasyJsonNormalizer.harmonicPalette[i % EasyJsonNormalizer.harmonicPalette.length];
      canvas.drawLine(Offset(x, y1), Offset(x, y2), Paint()..color = col..strokeWidth = 3.2..strokeCap = StrokeCap.round);
      _text(canvas, pairs[i], Offset(x, inner.bottom - 6), color: col, size: 9.5, weight: FontWeight.w800);
    }

    canvas.drawPath(p1, Paint()..color = const Color(0xFF2563EB)..style = PaintingStyle.stroke..strokeWidth = 3.2..isAntiAlias = true);
    canvas.drawPath(p2, Paint()..color = const Color(0xFFEC4899)..style = PaintingStyle.stroke..strokeWidth = 3.2..isAntiAlias = true);
    _text(canvas, (m['label'] ?? 'ADN • Pares de Bases').toString(), Offset(card.center.dx, card.top + 14), color: _ink(isDarkBg), size: 11, weight: FontWeight.w800);
  }

  // ===========================================================================
  // 13. BIO SYSTEM (`bio_system`): neurona, circulación, fotosíntesis, mitosis
  // ===========================================================================
  static void _paintBioSystem(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double phase,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final nodes = ((m['nodes'] ?? m['steps'] ?? ['Estímulo', 'Dendritas', 'Axón', 'Sinapsis']) as List)
        .map((e) => e.toString())
        .toList();
    final inner = card.deflate(16);
    final n = nodes.length.clamp(2, 6);
    final isCircular = m['circular'] == true;
    final ink = _ink(isDarkBg);

    if (isCircular) {
      final c = inner.center;
      final r = math.min(inner.width, inner.height) * 0.34;
      for (int i = 0; i < n; i++) {
        final a1 = (i / n) * 2 * math.pi - math.pi / 2;
        final a2 = ((i + 1) / n) * 2 * math.pi - math.pi / 2;
        final p1 = Offset(c.dx + math.cos(a1) * r, c.dy + math.sin(a1) * r);
        final p2 = Offset(c.dx + math.cos(a2) * r, c.dy + math.sin(a2) * r);
        final col = EasyJsonNormalizer.harmonicPalette[i % EasyJsonNormalizer.harmonicPalette.length];
        _arrow(canvas, Offset.lerp(p1, p2, 0.25)!, Offset.lerp(p1, p2, 0.75)!, col, w: 2.0, head: 5.5);
        _pill(canvas, p1, nodes[i], col, isDarkBg, w: 86, h: 26);
      }
    } else {
      final cols = n <= 3 ? n : (n / 2).ceil();
      final rows = (n / cols).ceil();
      final cw = inner.width / cols;
      final rh = inner.height / rows;
      Offset? prev;
      for (int i = 0; i < n; i++) {
        final r = i ~/ cols;
        final c = i % cols;
        final pos = Offset(inner.left + (c + 0.5) * cw, inner.top + (r + 0.5) * rh);
        final col = EasyJsonNormalizer.harmonicPalette[i % EasyJsonNormalizer.harmonicPalette.length];
        if (prev != null && r == (i - 1) ~/ cols) {
          _arrow(canvas, prev + Offset(cw * 0.36, 0), pos - Offset(cw * 0.36, 0), col, w: 2.0, head: 5.5);
        }
        _pill(canvas, pos, nodes[i], col, isDarkBg, w: math.min(104, cw - 12), h: 32);
        prev = pos;
      }
    }
    if (m['title'] != null) {
      _text(canvas, m['title'].toString(), Offset(card.center.dx, card.top + 13), color: ink, size: 11, weight: FontWeight.w800);
    }
  }

  // ===========================================================================
  // 14. GEO COMPASS / MAP (`geo_compass_map`): rosa de los vientos / regiones
  // ===========================================================================
  static void _paintGeoCompassMap(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double phase,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final c = card.center;
    final r = math.min(card.width, card.height) * 0.35;
    final ink = _ink(isDarkBg);
    final regions = (m['regions'] as List?)?.map((e) => e.toString()).toList();

    if (regions != null && regions.isNotEmpty) {
      // Mapa esquemático de zonas / regiones geográficas
      final n = regions.length.clamp(1, 4);
      final inner = card.deflate(18);
      final bandH = inner.height / n;
      final colors = const [Color(0xFF94A3B8), Color(0xFF22C55E), Color(0xFF10B981), Color(0xFF0EA5E9)];
      for (int i = 0; i < n; i++) {
        final bRect = Rect.fromLTWH(inner.left, inner.top + i * bandH + 3, inner.width, bandH - 6);
        final col = colors[i % colors.length];
        canvas.drawRRect(RRect.fromRectAndRadius(bRect, const Radius.circular(10)), Paint()..color = col.withValues(alpha: 0.22 * t));
        canvas.drawRRect(RRect.fromRectAndRadius(bRect, const Radius.circular(10)), Paint()..color = col..style = PaintingStyle.stroke..strokeWidth = 1.8);
        _text(canvas, regions[i], bRect.center, color: ink, size: 11.5, weight: FontWeight.w800, maxWidth: bRect.width - 14);
      }
      return;
    }

    // Rosa de los vientos y coordenadas
    canvas.drawCircle(c, r, Paint()..color = el.color.withValues(alpha: 0.10));
    canvas.drawCircle(c, r, Paint()..color = el.color..style = PaintingStyle.stroke..strokeWidth = 2.0);
    final dirs = const [('N', -math.pi / 2), ('E', 0.0), ('S', math.pi / 2), ('O', math.pi)];
    for (final d in dirs) {
      final tip = Offset(c.dx + math.cos(d.$2) * r * 0.82 * t, c.dy + math.sin(d.$2) * r * 0.82 * t);
      _arrow(canvas, c, tip, d.$1 == 'N' ? const Color(0xFFEF4444) : el.color, w: 2.4, head: 7);
      final lbl = Offset(c.dx + math.cos(d.$2) * (r + 14), c.dy + math.sin(d.$2) * (r + 14));
      _text(canvas, d.$1, lbl, color: d.$1 == 'N' ? const Color(0xFFEF4444) : ink, size: 12, weight: FontWeight.w900);
    }
    if (m['bearing'] != null) {
      _text(canvas, m['bearing'].toString(), Offset(card.center.dx, card.top + 14), color: el.color, size: 11, weight: FontWeight.w800);
    }
  }

  // ===========================================================================
  // 15. MUSIC STAFF (`music_staff`): pentagrama con notas musicales
  // ===========================================================================
  static void _paintMusicStaff(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final inner = card.deflate(18);
    final ink = _ink(isDarkBg);
    final spacing = 14.0;
    final topLineY = inner.center.dy - spacing * 2;
    for (int i = 0; i < 5; i++) {
      final y = topLineY + i * spacing;
      canvas.drawLine(Offset(inner.left, y), Offset(inner.right, y), Paint()..color = ink.withValues(alpha: 0.65)..strokeWidth = 1.2);
    }
    _text(canvas, '𝄞', Offset(inner.left + 14, inner.center.dy - 2), color: el.color, size: 34, weight: FontWeight.w700);

    final notes = ((m['notes'] ?? ['Do', 'Re', 'Mi', 'Fa', 'Sol', 'La', 'Si']) as List).map((e) => e.toString()).toList();
    const pitchMap = {'do': 5, 're': 4.5, 'mi': 4, 'fa': 3.5, 'sol': 3, 'la': 2.5, 'si': 2, 'c': 5, 'd': 4.5, 'e': 4, 'f': 3.5, 'g': 3, 'a': 2.5, 'b': 2};
    final stepW = (inner.width - 42) / math.max(1, notes.length);
    for (int i = 0; i < notes.length; i++) {
      final key = notes[i].toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
      final posIdx = pitchMap[key] ?? (5 - (i % 6) * 0.5);
      final nx = inner.left + 38 + (i + 0.5) * stepW;
      final ny = topLineY + posIdx * spacing;
      final col = EasyJsonNormalizer.harmonicPalette[i % EasyJsonNormalizer.harmonicPalette.length];
      canvas.drawOval(Rect.fromCenter(center: Offset(nx, ny), width: 14 * t, height: 10 * t), Paint()..color = col);
      canvas.drawLine(Offset(nx + 6, ny), Offset(nx + 6, ny - 28 * t), Paint()..color = col..strokeWidth = 2.0);
      _text(canvas, notes[i], Offset(nx, topLineY + 5.8 * spacing + 8), color: ink, size: 9.5, weight: FontWeight.w800);
    }
  }

  // ===========================================================================
  // 16. SYNTAX TREE (`syntax_tree`): análisis gramatical / oración
  // ===========================================================================
  static void _paintSyntaxTree(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final rawParts = (m['parts'] as List?)?.whereType<Map>().toList() ??
        [
          {'word': 'El estudiante', 'role': 'Sujeto', 'color': '#2563EB'},
          {'word': 'resuelve', 'role': 'Verbo', 'color': '#EF4444'},
          {'word': 'el problema', 'role': 'Objeto Directo', 'color': '#10B981'},
        ];
    final inner = card.deflate(14);
    final n = rawParts.length.clamp(1, 5);
    final colW = inner.width / n;
    final topNode = Offset(inner.center.dx, inner.top + 22);
    _pill(canvas, topNode, (m['root'] ?? 'Oración').toString(), el.color, isDarkBg, w: 96, h: 24, filled: true);

    for (int i = 0; i < n; i++) {
      final p = rawParts[i];
      final col = parseHexColor(p['color'], EasyJsonNormalizer.harmonicPalette[i % EasyJsonNormalizer.harmonicPalette.length]);
      final cx = inner.left + (i + 0.5) * colW;
      final rolePos = Offset(cx, inner.center.dy);
      final wordPos = Offset(cx, inner.bottom - 26);

      canvas.drawLine(topNode + const Offset(0, 12), rolePos - const Offset(0, 14), Paint()..color = col..strokeWidth = 1.6);
      canvas.drawLine(rolePos + const Offset(0, 14), wordPos - const Offset(0, 14), Paint()..color = col..strokeWidth = 1.6);
      _pill(canvas, rolePos, (p['role'] ?? '').toString(), col, isDarkBg, w: colW - 8, h: 26);
      _pill(canvas, wordPos, (p['word'] ?? '').toString(), col, isDarkBg, w: colW - 8, h: 28, filled: true);
    }
  }

  // ===========================================================================
  // 17. STORY ARC (`story_arc`): arco narrativo Freytag (Inicio -> Clímax -> Fin)
  // ===========================================================================
  static void _paintStoryArc(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final inner = card.deflate(20);
    final dataMap = m['data'] is Map ? m['data'] as Map : null;
    final rawList = (m['events'] ??
            dataMap?['events'] ??
            m['items'] ??
            dataMap?['items'] ??
            m['stages'] ??
            ['Inicio', 'Desarrollo', 'Clímax', 'Desenlace'])
        as List;
    final stages = rawList.map((e) {
      if (e is Map) {
        final yr = (e['year'] ?? e['date'] ?? '').toString().trim();
        final lbl = (e['title'] ?? e['label'] ?? e['name'] ?? '').toString().trim();
        if (yr.isNotEmpty && lbl.isNotEmpty) return '$yr $lbl';
        return yr.isNotEmpty ? yr : lbl;
      }
      return e.toString();
    }).where((s) => s.isNotEmpty).toList();
    final pts = [
      Offset(inner.left + 12, inner.bottom - 16),
      Offset(inner.left + inner.width * 0.34, inner.center.dy),
      Offset(inner.left + inner.width * 0.62, inner.top + 18),
      Offset(inner.right - 12, inner.bottom - 24),
    ];
    final path = Path()..moveTo(pts[0].dx, pts[0].dy);
    path.lineTo(pts[1].dx, pts[1].dy);
    path.lineTo(pts[2].dx, pts[2].dy);
    path.lineTo(pts[3].dx, pts[3].dy);
    canvas.drawPath(path, Paint()..color = el.color..style = PaintingStyle.stroke..strokeWidth = 3.0..strokeJoin = StrokeJoin.round);

    for (int i = 0; i < math.min(pts.length, stages.length); i++) {
      final col = EasyJsonNormalizer.harmonicPalette[i % EasyJsonNormalizer.harmonicPalette.length];
      canvas.drawCircle(pts[i], 6.5 * t, Paint()..color = col);
      _pill(canvas, pts[i] + Offset(0, i == 2 ? -18 : 20), stages[i], col, isDarkBg, w: 86, h: 22);
    }
  }

  // ===========================================================================
  // 18. GRAMMAR / CONCEPT CARDS (`grammar_cards`): tarjetas de clasificación
  // ===========================================================================
  static void _paintGrammarCards(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final raw = (m['cards'] ?? m['items'] ?? const []) as List;
    final items = <Map<String, String>>[];
    for (final r in raw) {
      if (r is Map) {
        items.add({
          'title': (r['title'] ?? r['label'] ?? '').toString(),
          'body': (r['body'] ?? r['text'] ?? r['example'] ?? '').toString(),
        });
      } else {
        final parts = r.toString().split(':');
        items.add({'title': parts.first.trim(), 'body': parts.length > 1 ? parts.sublist(1).join(':').trim() : ''});
      }
    }
    if (items.isEmpty) {
      items.addAll(const [
        {'title': 'Pasado', 'body': 'Estudié'},
        {'title': 'Presente', 'body': 'Estudio'},
        {'title': 'Futuro', 'body': 'Estudiaré'},
      ]);
    }
    final inner = card.deflate(10);
    final n = items.length.clamp(1, 6);
    final cols = n <= 3 ? n : 2;
    final rows = (n / cols).ceil();
    final cw = (inner.width - (cols - 1) * 8) / cols;
    final rh = (inner.height - (rows - 1) * 8) / rows;
    final ink = _ink(isDarkBg);

    for (int i = 0; i < n; i++) {
      final r = i ~/ cols;
      final c = i % cols;
      final box = Rect.fromLTWH(inner.left + c * (cw + 8), inner.top + r * (rh + 8), cw, rh);
      final col = EasyJsonNormalizer.harmonicPalette[i % EasyJsonNormalizer.harmonicPalette.length];
      canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(9)), Paint()..color = col.withValues(alpha: 0.14 * t));
      canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(9)), Paint()..color = col..style = PaintingStyle.stroke..strokeWidth = 1.6);
      final hdr = Rect.fromLTWH(box.left, box.top, box.width, 22);
      canvas.drawRRect(RRect.fromRectAndCorners(hdr, topLeft: const Radius.circular(9), topRight: const Radius.circular(9)), Paint()..color = col);
      _text(canvas, items[i]['title']!, hdr.center, color: Colors.white, size: 10, weight: FontWeight.w800, maxWidth: box.width - 8);
      _text(canvas, items[i]['body']!, Offset(box.center.dx, (hdr.bottom + box.bottom) / 2), color: ink, size: 10.5, weight: FontWeight.w700, maxWidth: box.width - 10);
    }
  }

  // ===========================================================================
  // 19. KANBAN BOARD (`kanban_board`): columnas organizadas
  // ===========================================================================
  static void _paintKanbanBoard(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final rawCols = (m['columns'] as List?)?.whereType<Map>().toList() ??
        [
          {'title': 'Por hacer', 'items': ['Leer tema', 'Anotar dudas']},
          {'title': 'En proceso', 'items': ['Practicar']},
          {'title': 'Listo', 'items': ['Simulacro']},
        ];
    final inner = card.deflate(10);
    final n = rawCols.length.clamp(1, 4);
    final colW = (inner.width - (n - 1) * 8) / n;
    final ink = _ink(isDarkBg);

    for (int i = 0; i < n; i++) {
      final cRect = Rect.fromLTWH(inner.left + i * (colW + 8), inner.top, colW, inner.height);
      final col = EasyJsonNormalizer.harmonicPalette[i % EasyJsonNormalizer.harmonicPalette.length];
      canvas.drawRRect(RRect.fromRectAndRadius(cRect, const Radius.circular(9)), Paint()..color = col.withValues(alpha: 0.10));
      final hdr = Rect.fromLTWH(cRect.left, cRect.top, cRect.width, 24);
      canvas.drawRRect(RRect.fromRectAndCorners(hdr, topLeft: const Radius.circular(9), topRight: const Radius.circular(9)), Paint()..color = col);
      _text(canvas, (rawCols[i]['title'] ?? '').toString(), hdr.center, color: Colors.white, size: 10, weight: FontWeight.w800, maxWidth: colW - 6);

      final items = ((rawCols[i]['items'] as List?) ?? const []).map((e) => e.toString()).toList();
      for (int j = 0; j < math.min(4, items.length); j++) {
        final tRect = Rect.fromLTWH(cRect.left + 5, hdr.bottom + 8 + j * 30, colW - 10, 24);
        canvas.drawRRect(RRect.fromRectAndRadius(tRect, const Radius.circular(6)), Paint()..color = isDarkBg ? const Color(0xFF1E293B) : Colors.white);
        _text(canvas, items[j], tRect.center, color: ink, size: 9.2, weight: FontWeight.w700, maxWidth: tRect.width - 6);
      }
    }
  }

  // ===========================================================================
  // 20. GANTT CHART (`gantt_chart`): cronograma de barras horizontales
  // ===========================================================================
  static void _paintGanttChart(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final tasks = (m['tasks'] as List?)?.whereType<Map>().toList() ??
        [
          {'label': 'Fase 1', 'start': 0, 'end': 3},
          {'label': 'Fase 2', 'start': 2, 'end': 6},
          {'label': 'Fase 3', 'start': 5, 'end': 10},
        ];
    final inner = card.deflate(12);
    final labelW = 72.0;
    final maxT = tasks.fold<double>(10.0, (mx, e) => math.max(mx, _num(e['end'], 10)));
    final rowH = (inner.height - 20) / math.max(1, tasks.length);
    final ink = _ink(isDarkBg);

    for (int i = 0; i < tasks.length; i++) {
      final s = _num(tasks[i]['start'], 0);
      final e = _num(tasks[i]['end'], 5);
      final y = inner.top + i * rowH + rowH * 0.5;
      final col = EasyJsonNormalizer.harmonicPalette[i % EasyJsonNormalizer.harmonicPalette.length];
      _text(canvas, (tasks[i]['label'] ?? 'T${i + 1}').toString(), Offset(inner.left + labelW * 0.48, y), color: ink, size: 9.5, weight: FontWeight.w700, maxWidth: labelW - 6);
      final barLeft = inner.left + labelW + (s / maxT) * (inner.width - labelW);
      final barW = math.max(12.0, ((e - s) / maxT) * (inner.width - labelW) * t);
      final bRect = Rect.fromLTWH(barLeft, y - 10, barW, 20);
      canvas.drawRRect(RRect.fromRectAndRadius(bRect, const Radius.circular(6)), Paint()..color = col);
    }
  }

  // ===========================================================================
  // 21. GRAPH NETWORK (`graph_network`): nodos y aristas ponderadas/dirigidas
  // ===========================================================================
  static void _paintGraphNetwork(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double phase,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final nodes = ((m['nodes'] ?? ['A', 'B', 'C', 'D', 'E']) as List).map((e) => e.toString()).toList();
    final edgesRaw = (m['edges'] as List?) ??
        const [
          [0, 1, '4'],
          [1, 2, '2'],
          [2, 3, '5'],
          [3, 4, '3'],
          [0, 4, '7'],
          [1, 3, '6'],
        ];
    final c = card.center;
    final r = math.min(card.width, card.height) * 0.34;
    final n = nodes.length.clamp(2, 8);
    final pos = <Offset>[];
    for (int i = 0; i < n; i++) {
      final a = (i / n) * 2 * math.pi - math.pi / 2;
      pos.add(Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r));
    }
    final directed = m['directed'] == true;
    final muted = _muted(isDarkBg);

    for (final e in edgesRaw) {
      int u = 0, v = 1;
      String wLbl = '';
      if (e is List && e.length >= 2) {
        u = _int(e[0], 0);
        v = _int(e[1], 1);
        if (e.length >= 3) wLbl = e[2].toString();
      } else if (e is Map) {
        u = _int(e['from'], 0);
        v = _int(e['to'], 1);
        wLbl = (e['weight'] ?? e['label'] ?? '').toString();
      }
      if (u < 0 || u >= n || v < 0 || v >= n) continue;
      if (directed) {
        _arrow(canvas, Offset.lerp(pos[u], pos[v], 0.16)!, Offset.lerp(pos[u], pos[v], 0.84)!, muted, w: 1.8, head: 5.5);
      } else {
        canvas.drawLine(pos[u], pos[v], Paint()..color = muted.withValues(alpha: 0.7)..strokeWidth = 1.8);
      }
      if (wLbl.isNotEmpty) {
        final mid = Offset.lerp(pos[u], pos[v], 0.5)!;
        _text(canvas, wLbl, mid + const Offset(0, -8), color: el.color, size: 9.5, weight: FontWeight.w900);
      }
    }

    for (int i = 0; i < n; i++) {
      final col = EasyJsonNormalizer.harmonicPalette[i % EasyJsonNormalizer.harmonicPalette.length];
      canvas.drawCircle(pos[i], 16 * t, Paint()..color = col);
      canvas.drawCircle(pos[i], 16 * t, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 2);
      _text(canvas, nodes[i], pos[i], color: Colors.white, size: 10.5, weight: FontWeight.w900, maxWidth: 28);
    }
  }

  // ===========================================================================
  // 22. BINARY TREE (`binary_tree`): BST / Heap / factores primos / genealogía
  // ===========================================================================
  static void _paintBinaryTree(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final values = ((m['values'] ?? m['nodes'] ?? ['12', '6', '2', '3', '2']) as List).map((e) => e.toString()).toList();
    final inner = card.deflate(16);
    final n = values.length.clamp(1, 7);
    final positions = <Offset>[
      Offset(inner.center.dx, inner.top + 22),
      Offset(inner.left + inner.width * 0.28, inner.center.dy),
      Offset(inner.left + inner.width * 0.72, inner.center.dy),
      Offset(inner.left + inner.width * 0.14, inner.bottom - 22),
      Offset(inner.left + inner.width * 0.42, inner.bottom - 22),
      Offset(inner.left + inner.width * 0.58, inner.bottom - 22),
      Offset(inner.left + inner.width * 0.86, inner.bottom - 22),
    ];

    for (int i = 1; i < n; i++) {
      final parent = (i - 1) ~/ 2;
      canvas.drawLine(positions[parent], positions[i], Paint()..color = el.color.withValues(alpha: 0.65)..strokeWidth = 2.0);
    }
    for (int i = 0; i < n; i++) {
      final col = EasyJsonNormalizer.harmonicPalette[i % EasyJsonNormalizer.harmonicPalette.length];
      canvas.drawCircle(positions[i], 17 * t, Paint()..color = col);
      canvas.drawCircle(positions[i], 17 * t, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 2);
      _text(canvas, values[i], positions[i], color: Colors.white, size: 11, weight: FontWeight.w900, maxWidth: 30);
    }
  }

  // ===========================================================================
  // 23. GAUSSIAN CURVE (`gaussian_curve`): campana normal μ ± σ (68-95-99.7%)
  // ===========================================================================
  static void _paintGaussianCurve(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final p = Rect.fromLTRB(card.left + 16, card.top + 24, card.right - 16, card.bottom - 28);
    final mu = _num(m['mean'] ?? m['mu'], 0);
    final sd = _num(m['sd'] ?? m['sigma'], 1);
    final shadeZ = _num(m['z'] ?? m['shadeSigma'], 1.0).clamp(0.5, 3.0);
    final muted = _muted(isDarkBg);

    Offset toPt(double z) {
      final x = p.left + ((z + 3.2) / 6.4) * p.width;
      final y = p.bottom - math.exp(-0.5 * z * z) * p.height * 0.88 * t;
      return Offset(x, y);
    }

    // Área sombreada [-shadeZ, +shadeZ]
    final shadePath = Path()..moveTo(toPt(-shadeZ).dx, p.bottom);
    for (int i = 0; i <= 40; i++) {
      final z = -shadeZ + (2 * shadeZ) * (i / 40);
      final pt = toPt(z);
      shadePath.lineTo(pt.dx, pt.dy);
    }
    shadePath.lineTo(toPt(shadeZ).dx, p.bottom);
    shadePath.close();
    canvas.drawPath(shadePath, Paint()..color = el.color.withValues(alpha: 0.25));

    // Curva completa
    final curve = Path();
    for (int i = 0; i <= 80; i++) {
      final z = -3.2 + 6.4 * (i / 80);
      final pt = toPt(z);
      if (i == 0) {
        curve.moveTo(pt.dx, pt.dy);
      } else {
        curve.lineTo(pt.dx, pt.dy);
      }
    }
    canvas.drawPath(curve, Paint()..color = el.color..style = PaintingStyle.stroke..strokeWidth = 2.6..isAntiAlias = true);
    canvas.drawLine(p.bottomLeft, p.bottomRight, Paint()..color = muted..strokeWidth = 1.4);

    for (final z in [-2, -1, 0, 1, 2]) {
      final pt = toPt(z.toDouble());
      _text(canvas, _fmt(mu + z * sd), Offset(pt.dx, p.bottom + 12), color: muted, size: 9, weight: FontWeight.w700);
    }
    final pct = shadeZ <= 1.05 ? '68.2%' : (shadeZ <= 2.05 ? '95.4%' : '99.7%');
    _text(canvas, (m['areaLabel'] ?? 'Área: $pct').toString(), Offset(p.center.dx, p.center.dy + 12), color: el.color, size: 12, weight: FontWeight.w900);
  }

  // ===========================================================================
  // 24. SUPPLY & DEMAND (`supply_demand`): curvas de oferta/demanda + equilibrio
  // ===========================================================================
  static void _paintSupplyDemand(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final p = Rect.fromLTRB(card.left + 32, card.top + 20, card.right - 18, card.bottom - 26);
    final muted = _muted(isDarkBg);
    _arrow(canvas, p.bottomLeft, p.topLeft, muted, w: 1.5, head: 5);
    _arrow(canvas, p.bottomLeft, p.bottomRight, muted, w: 1.5, head: 5);
    _text(canvas, (m['yLabel'] ?? 'Precio (P)').toString(), Offset(p.left + 26, p.top - 9), color: muted, size: 9, weight: FontWeight.w800);
    _text(canvas, (m['xLabel'] ?? 'Cantidad (Q)').toString(), Offset(p.right - 28, p.bottom + 12), color: muted, size: 9, weight: FontWeight.w800);

    // Demanda (descendente roja) y Oferta (ascendente verde)
    final d1 = Offset(p.left + 14, p.top + 14);
    final d2 = Offset(p.right - 14, p.bottom - 14);
    final s1 = Offset(p.left + 14, p.bottom - 14);
    final s2 = Offset(p.right - 14, p.top + 14);

    canvas.drawLine(d1, Offset.lerp(d1, d2, t)!, Paint()..color = const Color(0xFFEF4444)..strokeWidth = 2.8..strokeCap = StrokeCap.round);
    canvas.drawLine(s1, Offset.lerp(s1, s2, t)!, Paint()..color = const Color(0xFF10B981)..strokeWidth = 2.8..strokeCap = StrokeCap.round);
    _text(canvas, 'Demanda', d2 + const Offset(-16, -12), color: const Color(0xFFEF4444), size: 9.5, weight: FontWeight.w800);
    _text(canvas, 'Oferta', s2 + const Offset(-16, 12), color: const Color(0xFF10B981), size: 9.5, weight: FontWeight.w800);

    final eq = p.center;
    canvas.drawCircle(eq, 6 * t, Paint()..color = el.color);
    canvas.drawLine(Offset(p.left, eq.dy), eq, Paint()..color = el.color.withValues(alpha: 0.45)..strokeWidth = 1.2);
    canvas.drawLine(Offset(eq.dx, p.bottom), eq, Paint()..color = el.color.withValues(alpha: 0.45)..strokeWidth = 1.2);
    _text(canvas, (m['eq'] ?? 'Equilibrio E').toString(), eq + const Offset(0, -16), color: el.color, size: 10.5, weight: FontWeight.w900);
  }

  // ===========================================================================
  // 25. PROBABILITY VISUAL (`probability_visual`): dados / urnas / monedas
  // ===========================================================================
  static void _paintProbabilityVisual(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final kind = (m['kind'] ?? 'urn').toString().toLowerCase();
    final ink = _ink(isDarkBg);

    if (kind.contains('dice') || kind.contains('dado')) {
      final faces = ((m['faces'] ?? [3, 5]) as List).map((e) => _int(e, 1).clamp(1, 6)).toList();
      final n = faces.length.clamp(1, 3);
      final gap = 18.0;
      const s = 62.0;
      final startX = card.center.dx - (n * s + (n - 1) * gap) / 2;
      for (int i = 0; i < n; i++) {
        final dRect = Rect.fromLTWH(startX + i * (s + gap), card.center.dy - s / 2, s, s);
        canvas.drawRRect(RRect.fromRectAndRadius(dRect, const Radius.circular(12)), Paint()..color = Colors.white);
        canvas.drawRRect(RRect.fromRectAndRadius(dRect, const Radius.circular(12)), Paint()..color = el.color..style = PaintingStyle.stroke..strokeWidth = 2.4);
        _drawDicePips(canvas, dRect, faces[i], el.color);
      }
      return;
    }

    // Urna con bolas de colores
    final balls = (m['balls'] as List?)?.whereType<Map>().toList() ??
        [
          {'color': '#EF4444', 'count': 3, 'label': 'Rojas'},
          {'color': '#3B82F6', 'count': 4, 'label': 'Azules'},
          {'color': '#10B981', 'count': 2, 'label': 'Verdes'},
        ];
    final allColors = <Color>[];
    for (final b in balls) {
      final c = parseHexColor(b['color'], el.color);
      final cnt = _int(b['count'], 1).clamp(1, 8);
      for (int k = 0; k < cnt; k++) {
        allColors.add(c);
      }
    }
    final urn = Rect.fromCenter(center: card.center + const Offset(0, -6), width: 170, height: 112);
    canvas.drawRRect(RRect.fromRectAndRadius(urn, const Radius.circular(16)), Paint()..color = ink.withValues(alpha: 0.08));
    canvas.drawRRect(RRect.fromRectAndRadius(urn, const Radius.circular(16)), Paint()..color = ink.withValues(alpha: 0.45)..style = PaintingStyle.stroke..strokeWidth = 2.2);

    const perRow = 5;
    for (int i = 0; i < math.min(15, allColors.length); i++) {
      final r = i ~/ perRow;
      final c = i % perRow;
      final bx = urn.left + 26 + c * 29;
      final by = urn.bottom - 22 - r * 28;
      canvas.drawCircle(Offset(bx, by), 11 * t, Paint()..color = allColors[i]);
    }
    final summary = balls.map((b) => '${b['count']} ${b['label'] ?? ''}').join(' • ');
    _text(canvas, summary, Offset(card.center.dx, urn.bottom + 18), color: ink, size: 10.5, weight: FontWeight.w800, maxWidth: card.width - 20);
  }

  static void _drawDicePips(Canvas canvas, Rect r, int face, Color color) {
    final c = r.center;
    final dx = r.width * 0.26;
    final dy = r.height * 0.26;
    final pts = <Offset>[
      if (face.isOdd) c,
      if (face >= 2) ...[Offset(c.dx - dx, c.dy - dy), Offset(c.dx + dx, c.dy + dy)],
      if (face >= 4) ...[Offset(c.dx + dx, c.dy - dy), Offset(c.dx - dx, c.dy + dy)],
      if (face == 6) ...[Offset(c.dx - dx, c.dy), Offset(c.dx + dx, c.dy)],
    ];
    for (final p in pts) {
      canvas.drawCircle(p, 5.2, Paint()..color = color);
    }
  }

  // ===========================================================================
  // 26. COORDINATE TRANSFORM (`coordinate_transform`): tablero/traslación/rotación
  // ===========================================================================
  static void _paintCoordinateTransform(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final inner = card.deflate(18);
    final muted = _muted(isDarkBg);
    final cols = _int(m['cols'], 6).clamp(3, 8);
    final rows = _int(m['rows'], 6).clamp(3, 8);
    final cell = math.min(inner.width / cols, inner.height / rows);
    final gx = inner.center.dx - (cell * cols) / 2;
    final gy = inner.center.dy - (cell * rows) / 2;

    for (int r = 0; r <= rows; r++) {
      canvas.drawLine(Offset(gx, gy + r * cell), Offset(gx + cols * cell, gy + r * cell), Paint()..color = muted.withValues(alpha: 0.35));
    }
    for (int c = 0; c <= cols; c++) {
      canvas.drawLine(Offset(gx + c * cell, gy), Offset(gx + c * cell, gy + rows * cell), Paint()..color = muted.withValues(alpha: 0.35));
    }

    // Figura original y transformada
    final orig = Rect.fromLTWH(gx + cell * 0.5, gy + cell * 1.0, cell * 1.5, cell * 1.5);
    final dx = _num(m['dx'], 2.5) * cell * t;
    final dy = _num(m['dy'], 1.2) * cell * t;
    final moved = orig.shift(Offset(dx, dy));

    canvas.drawRect(orig, Paint()..color = const Color(0xFF3B82F6).withValues(alpha: 0.28));
    canvas.drawRect(orig, Paint()..color = const Color(0xFF3B82F6)..style = PaintingStyle.stroke..strokeWidth = 2);
    _text(canvas, 'A', orig.center, color: const Color(0xFF3B82F6), size: 12, weight: FontWeight.w900);

    canvas.drawRect(moved, Paint()..color = const Color(0xFF10B981).withValues(alpha: 0.32));
    canvas.drawRect(moved, Paint()..color = const Color(0xFF10B981)..style = PaintingStyle.stroke..strokeWidth = 2);
    _text(canvas, "A'", moved.center, color: const Color(0xFF10B981), size: 12, weight: FontWeight.w900);
    _arrow(canvas, orig.center, moved.center, const Color(0xFFF59E0B), w: 2.0, head: 6);
  }

  // ===========================================================================
  // 27. MEASUREMENT GAUGE (`measurement_gauge`): termómetro / transportador / regla
  // ===========================================================================
  static void _paintMeasurementGauge(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final kind = (m['kind'] ?? 'thermometer').toString().toLowerCase();
    final val = _num(m['value'], 37);
    final maxV = _num(m['max'], 100);
    final minV = _num(m['min'], 0);
    final unit = (m['unit'] ?? (kind.contains('angle') ? '°' : '°C')).toString();
    final ink = _ink(isDarkBg);

    if (kind.contains('protractor') || kind.contains('angle')) {
      final c = Offset(card.center.dx, card.bottom - 34);
      final r = math.min(card.width * 0.42, card.height * 0.65);
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), math.pi, math.pi, true, Paint()..color = el.color.withValues(alpha: 0.14));
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), math.pi, math.pi, true, Paint()..color = el.color..style = PaintingStyle.stroke..strokeWidth = 2.0);
      final deg = val.clamp(0, 180) * t;
      final rad = -deg * math.pi / 180;
      canvas.drawArc(Rect.fromCircle(center: c, radius: r * 0.65), 0, rad, true, Paint()..color = const Color(0xFFF59E0B).withValues(alpha: 0.35));
      _arrow(canvas, c, Offset(c.dx + math.cos(rad) * r * 0.92, c.dy + math.sin(rad) * r * 0.92), const Color(0xFFEF4444), w: 2.6, head: 7);
      _text(canvas, '${deg.toStringAsFixed(0)}°', Offset(c.dx, c.dy - r * 0.35), color: ink, size: 15, weight: FontWeight.w900);
      return;
    }

    // Termómetro o regla graduada
    final frac = ((val - minV) / math.max(1e-6, maxV - minV)).clamp(0.0, 1.0) * t;
    final tube = Rect.fromCenter(center: card.center, width: 26, height: card.height * 0.68);
    canvas.drawRRect(RRect.fromRectAndRadius(tube, const Radius.circular(13)), Paint()..color = ink.withValues(alpha: 0.10));
    final fillH = tube.height * frac;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(tube.left + 4, tube.bottom - fillH, tube.width - 8, fillH), const Radius.circular(9)),
      Paint()..color = const Color(0xFFEF4444),
    );
    canvas.drawCircle(Offset(tube.center.dx, tube.bottom + 8), 18, Paint()..color = const Color(0xFFEF4444));
    _text(canvas, '${_fmt(val)} $unit', Offset(tube.right + 44, tube.bottom - fillH), color: const Color(0xFFEF4444), size: 13, weight: FontWeight.w900);
  }

  // ===========================================================================
  // 28. VENN THREE (`venn_three`): Diagrama de Venn de 3 conjuntos A, B, C
  // ===========================================================================
  static void _paintVennThree(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final c = card.center + const Offset(0, 6);
    final r = math.min(card.width, card.height) * 0.25 * t;
    final d = r * 0.68;
    final ink = _ink(isDarkBg);
    final centers = [
      Offset(c.dx, c.dy - d * 0.85),
      Offset(c.dx - d, c.dy + d * 0.65),
      Offset(c.dx + d, c.dy + d * 0.65),
    ];
    final cols = const [Color(0xFF3B82F6), Color(0xFF10B981), Color(0xFFF59E0B)];
    final labels = [
      (m['a'] ?? 'A').toString(),
      (m['b'] ?? 'B').toString(),
      (m['c'] ?? 'C').toString(),
    ];

    for (int i = 0; i < 3; i++) {
      canvas.drawCircle(centers[i], r, Paint()..color = cols[i].withValues(alpha: 0.22));
      canvas.drawCircle(centers[i], r, Paint()..color = cols[i]..style = PaintingStyle.stroke..strokeWidth = 2.0);
    }
    _text(canvas, labels[0], centers[0] + Offset(0, -r * 0.45), color: ink, size: 10.5, weight: FontWeight.w900);
    _text(canvas, labels[1], centers[1] + Offset(-r * 0.42, r * 0.28), color: ink, size: 10.5, weight: FontWeight.w900);
    _text(canvas, labels[2], centers[2] + Offset(r * 0.42, r * 0.28), color: ink, size: 10.5, weight: FontWeight.w900);
    if (m['abc'] != null) {
      _text(canvas, m['abc'].toString(), c + const Offset(0, 4), color: ink, size: 11, weight: FontWeight.w900);
    }
  }

  // ===========================================================================
  // 29. ISHIKAWA FISHBONE (`ishikawa_fishbone`): diagrama causa-efecto
  // ===========================================================================
  static void _paintIshikawa(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final inner = card.deflate(14);
    final effect = (m['effect'] ?? 'Efecto').toString();
    final causes = ((m['causes'] ?? ['Causa 1', 'Causa 2', 'Causa 3', 'Causa 4']) as List).map((e) => e.toString()).toList();
    final spineY = inner.center.dy;
    final headX = inner.right - 66;

    _arrow(canvas, Offset(inner.left + 8, spineY), Offset(headX - 4, spineY), el.color, w: 2.8, head: 7);
    _pill(canvas, Offset(headX + 30, spineY), effect, const Color(0xFFEF4444), isDarkBg, w: 66, h: 34, filled: true);

    final n = causes.length.clamp(2, 6);
    final spineLen = headX - inner.left - 24;
    for (int i = 0; i < n; i++) {
      final isTop = i.isEven;
      final bx = inner.left + 20 + spineLen * ((i + 0.5) / n);
      final tipY = isTop ? inner.top + 22 : inner.bottom - 22;
      final col = EasyJsonNormalizer.harmonicPalette[i % EasyJsonNormalizer.harmonicPalette.length];
      canvas.drawLine(Offset(bx - 16, tipY), Offset(bx, spineY), Paint()..color = col..strokeWidth = 2.0);
      _pill(canvas, Offset(bx - 14, tipY), causes[i], col, isDarkBg, w: 86, h: 22);
    }
  }

  // ===========================================================================
  // 30. KPI INFOGRAPHIC (`kpi_infographic`): tarjetas numéricas de impacto
  // ===========================================================================
  static void _paintKpiInfographic(
    Canvas canvas,
    Rect rect,
    CanvasElement el,
    double t,
    bool isDarkBg,
  ) {
    final m = el.meta;
    final card = _drawShell(canvas, rect, isDarkBg, el.color);
    final raw = (m['metrics'] ?? m['items'] ?? const []) as List;
    final metrics = <Map<String, String>>[];
    for (final r in raw) {
      if (r is Map) {
        metrics.add({
          'value': (r['value'] ?? r['v'] ?? '').toString(),
          'label': (r['label'] ?? r['k'] ?? '').toString(),
        });
      } else {
        final parts = r.toString().split(':');
        metrics.add({'label': parts.first.trim(), 'value': parts.length > 1 ? parts.sublist(1).join(':').trim() : ''});
      }
    }
    if (metrics.isEmpty) {
      metrics.addAll(const [
        {'value': '95%', 'label': 'Precisión'},
        {'value': '3×', 'label': 'Velocidad'},
        {'value': '100%', 'label': 'Visual'},
      ]);
    }
    final inner = card.deflate(10);
    final n = metrics.length.clamp(1, 4);
    final cols = n <= 2 ? n : 2;
    final rows = (n / cols).ceil();
    final cw = (inner.width - (cols - 1) * 8) / cols;
    final rh = (inner.height - (rows - 1) * 8) / rows;
    final ink = _ink(isDarkBg);

    for (int i = 0; i < n; i++) {
      final r = i ~/ cols;
      final c = i % cols;
      final b = Rect.fromLTWH(inner.left + c * (cw + 8), inner.top + r * (rh + 8), cw, rh);
      final col = EasyJsonNormalizer.harmonicPalette[i % EasyJsonNormalizer.harmonicPalette.length];
      canvas.drawRRect(RRect.fromRectAndRadius(b, const Radius.circular(10)), Paint()..color = col.withValues(alpha: 0.16 * t));
      canvas.drawRRect(RRect.fromRectAndRadius(b, const Radius.circular(10)), Paint()..color = col..style = PaintingStyle.stroke..strokeWidth = 1.8);
      _text(canvas, metrics[i]['value']!, Offset(b.center.dx, b.center.dy - 9), color: col, size: 18, weight: FontWeight.w900, maxWidth: cw - 10);
      _text(canvas, metrics[i]['label']!, Offset(b.center.dx, b.center.dy + 13), color: ink, size: 10, weight: FontWeight.w700, maxWidth: cw - 10);
    }
  }

  // ===========================================================================
  // HELPERS COMPACTOS
  // ===========================================================================
  static Rect _drawShell(Canvas canvas, Rect rect, bool isDarkBg, Color accent) {
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(12));
    canvas.drawRRect(
      rr,
      Paint()..color = isDarkBg ? const Color(0xFF0F172A).withValues(alpha: 0.78) : Colors.white.withValues(alpha: 0.94),
    );
    canvas.drawRRect(
      rr,
      Paint()..color = accent.withValues(alpha: isDarkBg ? 0.55 : 0.25)..style = PaintingStyle.stroke..strokeWidth = 1.4,
    );
    return rect;
  }

  static void _pill(
    Canvas canvas,
    Offset c,
    String text,
    Color col,
    bool isDarkBg, {
    double w = 74,
    double h = 24,
    bool filled = false,
  }) {
    final rr = RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: w, height: h), const Radius.circular(999));
    canvas.drawRRect(rr, Paint()..color = filled ? col : (isDarkBg ? const Color(0xFF1E293B) : Colors.white));
    canvas.drawRRect(rr, Paint()..color = col..style = PaintingStyle.stroke..strokeWidth = 1.6);
    _text(canvas, text, c, color: filled ? Colors.white : _ink(isDarkBg), size: 9.5, weight: FontWeight.w800, maxWidth: w - 8);
  }

  static void _arrow(Canvas canvas, Offset a, Offset b, Color c, {double w = 2.0, double head = 6.0}) {
    canvas.drawLine(a, b, Paint()..color = c..strokeWidth = w..strokeCap = StrokeCap.round..isAntiAlias = true);
    final ang = math.atan2(b.dy - a.dy, b.dx - a.dx);
    final p1 = Offset(b.dx - head * math.cos(ang - 0.45), b.dy - head * math.sin(ang - 0.45));
    final p2 = Offset(b.dx - head * math.cos(ang + 0.45), b.dy - head * math.sin(ang + 0.45));
    canvas.drawPath(Path()..moveTo(b.dx, b.dy)..lineTo(p1.dx, p1.dy)..lineTo(p2.dx, p2.dy)..close(), Paint()..color = c..isAntiAlias = true);
  }

  static void _text(
    Canvas canvas,
    String text,
    Offset c, {
    required Color color,
    double size = 11,
    FontWeight weight = FontWeight.w600,
    double maxWidth = 150,
  }) {
    if (text.isEmpty) return;
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(color: color, fontSize: size, fontWeight: weight, height: 1.15)),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      maxLines: 2,
      ellipsis: '…',
    )..layout(maxWidth: math.max(14, maxWidth));
    tp.paint(canvas, Offset(c.dx - tp.width / 2, c.dy - tp.height / 2));
  }

  static Color _ink(bool dark) => dark ? Colors.white : const Color(0xFF0F172A);
  static Color _muted(bool dark) => dark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
  static double _num(dynamic v, double fb) => v is num ? v.toDouble() : (double.tryParse(v?.toString() ?? '') ?? fb);
  static int _int(dynamic v, int fb) => v is int ? v : (v is num ? v.round() : (int.tryParse(v?.toString() ?? '') ?? fb));
  static String _fmt(double v) => (v - v.roundToDouble()).abs() < 0.05 ? v.round().toString() : v.toStringAsFixed(1);
}
