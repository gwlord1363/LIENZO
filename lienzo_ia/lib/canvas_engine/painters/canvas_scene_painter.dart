import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/ai_response_model.dart';
import '../utils/collision_resolver.dart';
import '../utils/math_text_sanitizer.dart';
import 'chart_vector_painter.dart';
import 'extended_vector_tool_painter.dart';
import 'stem_tool_painter.dart';

/// Dibuja todas las capas vectoriales, geométricas, estadísticas y conceptuales
/// de una [CanvasScene] con micro-animaciones fluidas:
/// - **Figuras y tarjetas**: entrada `fade + scale (0.92 -> 1.0)`.
/// - **Líneas, flechas, diagonales, vectores y arcos**: trazado progresivo
///   (`0.0 -> 1.0`) mediante `Path.computeMetrics()`.
/// - **Badge de resultado final**: efecto elástico (`Curves.elasticOut`) en la
///   escena final resuelta.
/// - **Anti-colisión**: todas las etiquetas flotantes pasan por [CollisionResolver].
class CanvasScenePainter extends CustomPainter {
  final CanvasScene scene;
  final double animationPhase;
  final double entryProgress;
  final double resultBounceProgress;
  final bool isFinalScene;

  const CanvasScenePainter({
    required this.scene,
    this.animationPhase = 0.0,
    this.entryProgress = 1.0,
    this.resultBounceProgress = 1.0,
    this.isFinalScene = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / scene.width;
    final scaleY = size.height / scene.height;
    final scale = math.min(scaleX, scaleY);

    canvas.save();
    canvas.scale(scale, scale);

    // 1. Fondo temático rico (naturaleza, espacio, cuaderno, pizarra, océano, etc.)
    _drawSceneBackdrop(canvas, scene.width, scene.height);

    // Pre-cálculo de círculos que se intersectan (Venn legacy) y CollisionResolver
    final intersectingCircles = _findIntersectingCircleIndices(scene.elements);
    final resolver = CollisionResolver(
      bounds: Size(scene.width, scene.height),
      edgeMargin: 6.0,
    );

    final totalCount = math.max(1, scene.elements.length);
    final lastBadgeIdx = _findFinalHighlightBadgeIndex(scene.elements);

    // 2. Renderizado de elementos con micro-animaciones progresivas
    for (int i = 0; i < scene.elements.length; i++) {
      final el = scene.elements[i];
      // Pequeño escalonamiento suave que termina completo al llegar a entryProgress = 1.0
      final staggerStart = (i / totalCount) * 0.22;
      final localT = entryProgress >= 0.999
          ? 1.0
          : ((entryProgress - staggerStart) / (1.0 - staggerStart)).clamp(0.0, 1.0);

      switch (el.type) {
        case 'rect':
          _withShapeEntry(
            canvas,
            Rect.fromLTWH(el.x, el.y, el.width, el.height),
            localT,
            () => _drawRect(canvas, el, index: i),
          );
          break;
        case 'circle':
          _withShapeEntry(
            canvas,
            Rect.fromCircle(center: Offset(el.x, el.y), radius: el.radius),
            localT,
            () => _drawCircle(
              canvas,
              el,
              index: i,
              isIntersecting: intersectingCircles.contains(i),
            ),
          );
          break;
        case 'venn_circle':
          _withShapeEntry(
            canvas,
            Rect.fromCircle(center: Offset(el.x, el.y), radius: el.radius),
            localT,
            () => _drawVennCircle(canvas, el),
          );
          break;
        case 'triangle':
          _withShapeEntry(
            canvas,
            Rect.fromLTWH(el.x, el.y, el.width, el.height),
            localT,
            () => _drawTriangle(canvas, el),
          );
          break;
        case 'right_triangle':
          _withShapeEntry(
            canvas,
            Rect.fromLTWH(el.x, el.y, el.width, el.height),
            localT,
            () => _drawRightTriangle(canvas, el),
          );
          break;
        case 'regular_polygon':
          _withShapeEntry(
            canvas,
            Rect.fromCircle(center: Offset(el.x, el.y), radius: el.radius),
            localT,
            () => _drawRegularPolygon(canvas, el),
          );
          break;
        case 'angle_arc':
          _drawAngleArc(canvas, el, progress: localT, resolver: resolver);
          break;
        case 'line':
        case 'dashed_line':
          _drawLine(
            canvas,
            el,
            dashed: el.type == 'dashed_line',
            progress: localT,
          );
          break;
        case 'arrow':
          _drawArrow(
            canvas,
            el,
            progress: localT,
            resolver: resolver,
          );
          break;
        case 'curved_arrow':
          _drawCurvedArrow(
            canvas,
            el,
            progress: localT,
            resolver: resolver,
          );
          break;
        case 'bracket':
          _drawBracket(
            canvas,
            el,
            progress: localT,
            resolver: resolver,
          );
          break;
        case 'slot':
          _withShapeEntry(
            canvas,
            Rect.fromLTWH(el.x, el.y, el.width, el.height),
            localT,
            () => _drawSequenceSlot(canvas, el),
          );
          break;
        case 'card':
          _withShapeEntry(
            canvas,
            Rect.fromLTWH(el.x, el.y, el.width, el.height),
            localT,
            () => _drawCard(canvas, el),
          );
          break;
        case 'balance_scale':
          _withShapeEntry(
            canvas,
            Rect.fromLTWH(el.x, el.y, el.width, el.height),
            localT,
            () => _drawBalanceScale(canvas, el),
          );
          break;
        case 'fraction_grid':
          _withShapeEntry(
            canvas,
            Rect.fromLTWH(el.x, el.y, el.width, el.height),
            localT,
            () => _drawFractionGrid(canvas, el),
          );
          break;
        case 'pie_chart':
          _withShapeEntry(
            canvas,
            Rect.fromLTWH(0, 0, scene.width, scene.height),
            localT,
            () => _drawPieChart(canvas, el, progress: localT),
          );
          break;
        case 'matrix_table':
          _withShapeEntry(
            canvas,
            Rect.fromLTWH(el.x, el.y, el.width, el.height),
            localT,
            () => _drawMatrixTable(canvas, el),
          );
          break;
        case 'track_axis':
          _drawTrackAxis(canvas, el, progress: localT);
          break;
        case 'badge':
          final bounce = (el.isResultBadge || (isFinalScene && i == lastBadgeIdx))
              ? resultBounceProgress
              : 1.0;
          _drawBadge(
            canvas,
            el,
            resolver: resolver,
            entryT: localT,
            bounceScale: bounce,
          );
          break;
        case 'text':
          _drawTextElement(
            canvas,
            el,
            resolver: resolver,
            entryT: localT,
          );
          break;
        case 'heat_waves':
          _drawHeatWaves(canvas, el);
          break;
        case 'speech_bubble':
          _withShapeEntry(
            canvas,
            Rect.fromLTWH(el.x, el.y, el.width, el.height),
            localT,
            () => _drawSpeechBubble(canvas, el, isThought: false),
          );
          break;
        case 'thought_bubble':
          _withShapeEntry(
            canvas,
            Rect.fromLTWH(el.x, el.y, el.width, el.height),
            localT,
            () => _drawSpeechBubble(canvas, el, isThought: true),
          );
          break;
        case 'blob':
        case 'organic_shape':
          _withShapeEntry(
            canvas,
            Rect.fromLTWH(el.x, el.y, el.width, el.height),
            localT,
            () => _drawOrganicBlob(canvas, el),
          );
          break;
        case 'pill_node':
          _withShapeEntry(
            canvas,
            Rect.fromLTWH(el.x, el.y, el.width, el.height),
            localT,
            () => _drawPillNode(canvas, el),
          );
          break;
        case 'hex_node':
          _withShapeEntry(
            canvas,
            Rect.fromCircle(center: Offset(el.x, el.y), radius: el.radius),
            localT,
            () => _drawHexNode(canvas, el),
          );
          break;
        case 'cloud_node':
          _withShapeEntry(
            canvas,
            Rect.fromLTWH(el.x, el.y, el.width, el.height),
            localT,
            () => _drawCloudNode(canvas, el),
          );
          break;
        case 'ribbon_banner':
          _withShapeEntry(
            canvas,
            Rect.fromLTWH(el.x, el.y, el.width, el.height),
            localT,
            () => _drawRibbonBanner(canvas, el),
          );
          break;
        case 'pyramid_layer':
          _withShapeEntry(
            canvas,
            Rect.fromLTWH(el.x, el.y, el.width, el.height),
            localT,
            () => _drawPyramidLayer(canvas, el),
          );
          break;
        case 'cartesian_plot':
          ChartVectorPainter.drawCartesianPlot(
            canvas,
            el,
            progress: localT,
            isDarkBg: scene.backgroundColor.computeLuminance() < 0.35,
          );
          break;
        case 'line_chart':
          ChartVectorPainter.drawLineChart(
            canvas,
            el,
            progress: localT,
            isDarkBg: scene.backgroundColor.computeLuminance() < 0.35,
          );
          break;
        case 'number_line':
          ChartVectorPainter.drawNumberLine(
            canvas,
            el,
            progress: localT,
            isDarkBg: scene.backgroundColor.computeLuminance() < 0.35,
          );
          break;
        case 'radar_chart':
          ChartVectorPainter.drawRadarChart(
            canvas,
            el,
            progress: localT,
            isDarkBg: scene.backgroundColor.computeLuminance() < 0.35,
          );
          break;
        case 'gauge_meter':
          ChartVectorPainter.drawGaugeMeter(
            canvas,
            el,
            progress: localT,
            isDarkBg: scene.backgroundColor.computeLuminance() < 0.35,
          );
          break;
        case 'scatter_plot':
          ChartVectorPainter.drawScatterPlot(
            canvas,
            el,
            progress: localT,
            isDarkBg: scene.backgroundColor.computeLuminance() < 0.35,
          );
          break;
        case 'progress_bars':
          ChartVectorPainter.drawProgressBars(
            canvas,
            el,
            progress: localT,
            isDarkBg: scene.backgroundColor.computeLuminance() < 0.35,
          );
          break;
        case 'donut_chart':
          ChartVectorPainter.drawDonutChart(
            canvas,
            el,
            progress: localT,
            isDarkBg: scene.backgroundColor.computeLuminance() < 0.35,
          );
          break;
        default:
          if (StemToolPainter.handles(el.type)) {
            StemToolPainter.paint(
              canvas,
              el,
              phase: animationPhase,
              entryT: localT,
              isDarkBg: scene.backgroundColor.computeLuminance() < 0.35,
            );
          } else if (ExtendedVectorToolPainter.handles(el.type)) {
            ExtendedVectorToolPainter.paint(
              canvas,
              el,
              phase: animationPhase,
              entryT: localT,
              isDarkBg: scene.backgroundColor.computeLuminance() < 0.35,
            );
          }
          break;
      }
    }

    canvas.restore();
  }

  /// Aplica micro-animación ligera `scale (0.94 -> 1.0)` centrada en [bounds]
  /// SIN `canvas.saveLayer` (evita asignar texturas GPU offscreen por figura en
  /// teléfonos de gama baja). Cuando [t] completó (`>= 0.999`), dibuja directo.
  void _withShapeEntry(
    Canvas canvas,
    Rect bounds,
    double t,
    VoidCallback draw,
  ) {
    if (t >= 0.999) {
      draw();
      return;
    }
    if (t <= 0.01) return;

    final scale = 0.94 + 0.06 * t;
    final center = bounds.center;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale, scale);
    canvas.translate(-center.dx, -center.dy);
    draw();
    canvas.restore();
  }

  int _findFinalHighlightBadgeIndex(List<CanvasElement> elements) {
    for (int i = elements.length - 1; i >= 0; i--) {
      if (elements[i].isResultBadge) return i;
    }
    for (int i = elements.length - 1; i >= 0; i--) {
      if (elements[i].type == 'badge') return i;
    }
    return -1;
  }

  /// Extrae y dibuja un [Path] progresivamente (`0.0 -> 1.0`) usando `PathMetrics`.
  void _drawProgressivePath(
    Canvas canvas,
    Path path,
    Paint paint,
    double progress,
  ) {
    if (progress <= 0.01) return;
    if (progress >= 0.999) {
      canvas.drawPath(path, paint);
      return;
    }
    final metrics = path.computeMetrics().toList();
    double totalLen = 0.0;
    for (final m in metrics) {
      totalLen += m.length;
    }
    if (totalLen <= 0.0) return;

    var remaining = totalLen * progress.clamp(0.0, 1.0);
    for (final m in metrics) {
      if (remaining <= 0) break;
      final drawLen = math.min(m.length, remaining);
      final sub = m.extractPath(0, drawLen);
      canvas.drawPath(sub, paint);
      remaining -= drawLen;
    }
  }

  void _drawSceneBackdrop(Canvas canvas, double w, double h) {
    final rect = Rect.fromLTWH(0, 0, w, h);
    final t = animationPhase * 2 * math.pi;

    switch (scene.theme) {
      case 'nature':
        final sky = Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFBAE6FD), Color(0xFFE0F2FE), Color(0xFFDCFCE7)],
            stops: [0.0, 0.65, 1.0],
          ).createShader(rect);
        canvas.drawRect(rect, sky);
        // Colinas orgánicas suaves al fondo
        final hill1 = Path()
          ..moveTo(0, h)
          ..lineTo(0, h * 0.78)
          ..quadraticBezierTo(w * 0.28, h * 0.66, w * 0.56, h * 0.78)
          ..quadraticBezierTo(w * 0.80, h * 0.86, w, h * 0.74)
          ..lineTo(w, h)
          ..close();
        canvas.drawPath(hill1, Paint()..color = const Color(0xFF86EFAC).withValues(alpha: 0.55)..isAntiAlias = true);
        final hill2 = Path()
          ..moveTo(0, h)
          ..lineTo(0, h * 0.85)
          ..quadraticBezierTo(w * 0.45, h * 0.76, w, h * 0.86)
          ..lineTo(w, h)
          ..close();
        canvas.drawPath(hill2, Paint()..color = const Color(0xFF4ADE80).withValues(alpha: 0.45)..isAntiAlias = true);
        break;

      case 'space':
        final cosmos = Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF090D24), Color(0xFF1E1B4B), Color(0xFF0F172A)],
          ).createShader(rect);
        canvas.drawRect(rect, cosmos);
        // Estrellas parpadeando suavemente a 60fps
        const stars = [
          Offset(0.08, 0.14), Offset(0.18, 0.32), Offset(0.28, 0.12),
          Offset(0.42, 0.22), Offset(0.58, 0.10), Offset(0.72, 0.26),
          Offset(0.86, 0.14), Offset(0.92, 0.42), Offset(0.14, 0.72),
          Offset(0.82, 0.76), Offset(0.35, 0.82), Offset(0.65, 0.84),
        ];
        for (int i = 0; i < stars.length; i++) {
          final pulse = 0.35 + 0.65 * ((math.sin(t * 2 + i * 1.1) + 1) / 2);
          canvas.drawCircle(
            Offset(stars[i].dx * w, stars[i].dy * h),
            (i.isEven ? 1.8 : 1.2),
            Paint()..color = Colors.white.withValues(alpha: pulse)..isAntiAlias = true,
          );
        }
        break;

      case 'sunset':
        final grad = Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFEDD5), Color(0xFFFFE4E6), Color(0xFFFDF2F8)],
          ).createShader(rect);
        canvas.drawRect(rect, grad);
        canvas.drawCircle(
          Offset(w * 0.82, h * 0.24),
          32,
          Paint()..color = const Color(0xFFFDBA74).withValues(alpha: 0.35)..isAntiAlias = true,
        );
        break;

      case 'ocean':
        final sea = Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFE0F7FA), Color(0xFFBAE6FD), Color(0xFF7DD3FC)],
          ).createShader(rect);
        canvas.drawRect(rect, sea);
        // Burbujas ascendentes suaves
        for (int i = 0; i < 7; i++) {
          final bx = w * (0.10 + i * 0.13);
          final by = h - (((animationPhase + i * 0.17) % 1.0) * h);
          canvas.drawCircle(
            Offset(bx + math.sin(t + i) * 4, by),
            3.0 + (i % 3) * 1.4,
            Paint()
              ..color = Colors.white.withValues(alpha: 0.48)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2
              ..isAntiAlias = true,
          );
        }
        break;

      case 'chalkboard':
        canvas.drawRect(rect, Paint()..color = const Color(0xFF0F3D2E));
        final chalkFrame = Paint()
          ..color = const Color(0xFF92400E).withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4;
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect.deflate(2), const Radius.circular(6)),
          chalkFrame,
        );
        break;

      case 'blueprint':
        canvas.drawRect(rect, Paint()..color = const Color(0xFF0B2545));
        final bpPaint = Paint()
          ..color = const Color(0xFF38BDF8).withValues(alpha: 0.18)
          ..strokeWidth = 0.7;
        for (double x = 20; x < w; x += 20) {
          canvas.drawLine(Offset(x, 0), Offset(x, h), bpPaint);
        }
        for (double y = 20; y < h; y += 20) {
          canvas.drawLine(Offset(0, y), Offset(w, y), bpPaint);
        }
        break;

      case 'notebook':
        canvas.drawRect(rect, Paint()..color = const Color(0xFFFFFDF7));
        final linePaint = Paint()
          ..color = const Color(0xFF93C5FD).withValues(alpha: 0.35)
          ..strokeWidth = 0.8;
        for (double y = 24; y < h; y += 22) {
          canvas.drawLine(Offset(0, y), Offset(w, y), linePaint);
        }
        canvas.drawLine(
          const Offset(26, 0),
          Offset(26, h),
          Paint()..color = const Color(0xFFFCA5A5).withValues(alpha: 0.55)..strokeWidth = 1.2,
        );
        break;

      case 'laboratory':
        canvas.drawRect(rect, Paint()..color = const Color(0xFFF0FDFA));
        final dotPaint = Paint()
          ..color = const Color(0xFF14B8A6).withValues(alpha: 0.22)
          ..isAntiAlias = true;
        for (double x = 16; x < w; x += 22) {
          for (double y = 16; y < h; y += 22) {
            canvas.drawCircle(Offset(x, y), 1.3, dotPaint);
          }
        }
        break;

      case 'comic':
        canvas.drawRect(rect, Paint()..color = const Color(0xFFFEFCE8));
        // Rayos radiales suaves tipo cómic
        final center = Offset(w / 2, h / 2);
        final rayPaint = Paint()
          ..color = const Color(0xFFFDE047).withValues(alpha: 0.22)
          ..isAntiAlias = true;
        for (int i = 0; i < 12; i++) {
          final a1 = (i * 2 * math.pi / 12);
          final a2 = a1 + (math.pi / 16);
          final p = Path()
            ..moveTo(center.dx, center.dy)
            ..lineTo(center.dx + w * math.cos(a1), center.dy + w * math.sin(a1))
            ..lineTo(center.dx + w * math.cos(a2), center.dy + w * math.sin(a2))
            ..close();
          canvas.drawPath(p, rayPaint);
        }
        break;

      case 'minimal':
        canvas.drawRect(rect, Paint()..color = scene.backgroundColor);
        // Formas orgánicas sutiles en las esquinas
        canvas.drawCircle(
          Offset(w * 0.08, h * 0.12),
          48,
          Paint()..color = const Color(0xFF6366F1).withValues(alpha: 0.05)..isAntiAlias = true,
        );
        canvas.drawCircle(
          Offset(w * 0.92, h * 0.88),
          56,
          Paint()..color = const Color(0xFF10B981).withValues(alpha: 0.05)..isAntiAlias = true,
        );
        break;

      default:
        canvas.drawRect(rect, Paint()..color = scene.backgroundColor);
        if (scene.showGrid) {
          _drawGrid(canvas, w, h);
        }
        break;
    }
  }

  void _drawSpeechBubble(Canvas canvas, CanvasElement el, {required bool isThought}) {
    final rect = Rect.fromLTWH(el.x, el.y, el.width, el.height);
    final fill = Paint()
      ..color = Colors.white.withValues(alpha: 0.96)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final stroke = Paint()
      ..color = el.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(isThought ? 16 : 12));
    canvas.drawRRect(rrect, fill);
    canvas.drawRRect(rrect, stroke);

    if (isThought) {
      canvas.drawCircle(Offset(rect.center.dx - 4, rect.bottom + 5), 3.2, fill);
      canvas.drawCircle(Offset(rect.center.dx - 4, rect.bottom + 5), 3.2, stroke);
      canvas.drawCircle(Offset(rect.center.dx - 8, rect.bottom + 11), 2.0, fill);
      canvas.drawCircle(Offset(rect.center.dx - 8, rect.bottom + 11), 2.0, stroke);
    } else {
      final tailSide = (el.meta['tailSide'] ?? 'bottom').toString();
      final Path tail;
      if (tailSide == 'left') {
        final cy = rect.center.dy;
        tail = Path()
          ..moveTo(rect.left + 1, cy - 5)
          ..lineTo(rect.left - 8, cy)
          ..lineTo(rect.left + 1, cy + 5);
      } else if (tailSide == 'right') {
        final cy = rect.center.dy;
        tail = Path()
          ..moveTo(rect.right - 1, cy - 5)
          ..lineTo(rect.right + 8, cy)
          ..lineTo(rect.right - 1, cy + 5);
      } else {
        tail = Path()
          ..moveTo(rect.center.dx - 6, rect.bottom - 1)
          ..lineTo(rect.center.dx, rect.bottom + 8)
          ..lineTo(rect.center.dx + 6, rect.bottom - 1);
      }
      canvas.drawPath(tail, fill);
      canvas.drawPath(tail, stroke);
    }

    if (el.label != null && el.label!.isNotEmpty) {
      _paintFittedText(
        canvas,
        el.label!,
        rect.center,
        color: const Color(0xFF0F172A),
        maxWidth: math.max(16, rect.width - 12),
        maxHeight: math.max(12, rect.height - 6),
        preferredFontSize: el.fontSize,
        fontWeight: FontWeight.w700,
      );
    }
  }

  void _drawOrganicBlob(Canvas canvas, CanvasElement el) {
    final cx = el.x + el.width / 2;
    final cy = el.y + el.height / 2;
    final rx = el.width / 2;
    final ry = el.height / 2;
    final path = Path()
      ..moveTo(cx, cy - ry)
      ..cubicTo(cx + rx * 0.85, cy - ry * 1.05, cx + rx * 1.05, cy - ry * 0.45, cx + rx, cy)
      ..cubicTo(cx + rx * 0.96, cy + ry * 0.65, cx + rx * 0.55, cy + ry * 1.05, cx, cy + ry)
      ..cubicTo(cx - rx * 0.65, cy + ry * 0.98, cx - rx * 1.04, cy + ry * 0.52, cx - rx, cy)
      ..cubicTo(cx - rx * 0.96, cy - ry * 0.58, cx - rx * 0.58, cy - ry * 0.98, cx, cy - ry)
      ..close();

    canvas.drawPath(path, Paint()..color = el.color.withValues(alpha: 0.16)..isAntiAlias = true);
    canvas.drawPath(
      path,
      Paint()
        ..color = el.strokeColor ?? el.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = el.highlighted ? 2.6 : 1.8
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true,
    );

    if (el.label != null && el.label!.isNotEmpty) {
      _paintFittedText(
        canvas,
        el.label!,
        Offset(cx, cy),
        color: const Color(0xFF0F172A),
        maxWidth: math.max(18, el.width * 0.78),
        maxHeight: math.max(14, el.height * 0.68),
        preferredFontSize: el.fontSize,
        fontWeight: FontWeight.w700,
      );
    }
  }

  void _drawPillNode(Canvas canvas, CanvasElement el) {
    final rect = Rect.fromLTWH(el.x, el.y, el.width, el.height);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(el.height / 2));
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = el.highlighted ? el.color : Color.lerp(Colors.white, el.color, 0.16)!
        ..isAntiAlias = true,
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = el.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = el.highlighted ? 2.4 : 1.8
        ..isAntiAlias = true,
    );
    if (el.label != null && el.label!.isNotEmpty) {
      _paintFittedText(
        canvas,
        el.label!,
        rect.center,
        color: el.highlighted ? Colors.white : const Color(0xFF0F172A),
        maxWidth: math.max(16, el.width - 16),
        maxHeight: math.max(12, el.height - 8),
        preferredFontSize: el.fontSize,
        fontWeight: FontWeight.w700,
      );
    }
  }

  void _drawHexNode(Canvas canvas, CanvasElement el) {
    final center = Offset(el.x, el.y);
    final r = el.radius;
    final path = Path();
    for (int i = 0; i < 6; i++) {
      final a = -math.pi / 2 + (math.pi / 3) * i;
      final p = Offset(center.dx + r * math.cos(a), center.dy + r * math.sin(a));
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..color = el.highlighted ? el.color : Color.lerp(Colors.white, el.color, 0.18)!
        ..isAntiAlias = true,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = el.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true,
    );
    if (el.label != null && el.label!.isNotEmpty) {
      _paintFittedText(
        canvas,
        el.label!,
        center,
        color: el.highlighted ? Colors.white : const Color(0xFF0F172A),
        maxWidth: r * 1.5,
        maxHeight: r * 1.1,
        preferredFontSize: el.fontSize,
        fontWeight: FontWeight.w700,
      );
    }
  }

  void _drawCloudNode(Canvas canvas, CanvasElement el) {
    final rect = Rect.fromLTWH(el.x, el.y, el.width, el.height);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(20));
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.95)
        ..isAntiAlias = true,
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = el.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..isAntiAlias = true,
    );
    if (el.label != null && el.label!.isNotEmpty) {
      _paintFittedText(
        canvas,
        el.label!,
        rect.center,
        color: const Color(0xFF0F172A),
        maxWidth: math.max(16, el.width - 14),
        maxHeight: math.max(12, el.height - 8),
        preferredFontSize: el.fontSize,
        fontWeight: FontWeight.w700,
      );
    }
  }

  void _drawRibbonBanner(Canvas canvas, CanvasElement el) {
    final rect = Rect.fromLTWH(el.x, el.y, el.width, el.height);
    final path = Path()
      ..moveTo(rect.left + 8, rect.top)
      ..lineTo(rect.right - 8, rect.top)
      ..lineTo(rect.right, rect.center.dy)
      ..lineTo(rect.right - 8, rect.bottom)
      ..lineTo(rect.left + 8, rect.bottom)
      ..lineTo(rect.left, rect.center.dy)
      ..close();
    canvas.drawPath(path, Paint()..color = el.color..isAntiAlias = true);
    if (el.label != null && el.label!.isNotEmpty) {
      _paintFittedText(
        canvas,
        el.label!,
        rect.center,
        color: Colors.white,
        maxWidth: math.max(16, rect.width - 20),
        maxHeight: math.max(12, rect.height - 6),
        preferredFontSize: el.fontSize,
        fontWeight: FontWeight.w800,
      );
    }
  }

  void _drawPyramidLayer(Canvas canvas, CanvasElement el) {
    final topInset = (el.meta['topInset'] as num?)?.toDouble() ?? 14.0;
    final path = Path()
      ..moveTo(el.x + topInset, el.y)
      ..lineTo(el.x + el.width - topInset, el.y)
      ..lineTo(el.x + el.width, el.y + el.height)
      ..lineTo(el.x, el.y + el.height)
      ..close();
    canvas.drawPath(path, Paint()..color = el.color..isAntiAlias = true);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true,
    );
    if (el.label != null && el.label!.isNotEmpty) {
      _paintFittedText(
        canvas,
        el.label!,
        Offset(el.x + el.width / 2, el.y + el.height / 2),
        color: Colors.white,
        maxWidth: math.max(20, el.width - topInset * 2 - 8),
        maxHeight: math.max(12, el.height - 4),
        preferredFontSize: el.fontSize,
        fontWeight: FontWeight.w800,
      );
    }
  }

  void _drawGrid(Canvas canvas, double w, double h) {
    final gridPaint = Paint()
      ..color = const Color(0xFFE2E8F0).withValues(alpha: 0.55)
      ..strokeWidth = 0.7;

    const step = 20.0;
    for (double x = step; x < w; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), gridPaint);
    }
    for (double y = step; y < h; y += step) {
      canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
    }
  }

  void _drawRect(Canvas canvas, CanvasElement el, {required int index}) {
    canvas.save();
    final rect = Rect.fromLTWH(el.x, el.y, el.width, el.height);
    final center = rect.center;
    if (el.rotation != 0) {
      canvas.translate(center.dx, center.dy);
      canvas.rotate(el.rotation * math.pi / 180);
      canvas.translate(-center.dx, -center.dy);
    }

    final radius = el.meta['sharpCorners'] == true ? 2.0 : 8.0;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    canvas.drawRRect(rrect, Paint()..color = el.color);

    // Sombreado geométrico opcional (región sombreada con achurado suave)
    final shaded = el.meta['shadedRegion']?.toString();
    if (shaded != null && shaded.isNotEmpty) {
      _drawDiagonalHatch(
        canvas,
        Path()..addRRect(rrect),
        (el.strokeColor ?? el.color).withValues(alpha: 0.25),
      );
    }

    if (el.strokeColor != null || el.highlighted) {
      final strokePaint = Paint()
        ..color = el.strokeColor ?? const Color(0xFF1E293B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = el.highlighted ? 2.6 : el.strokeWidth;
      canvas.drawRRect(rrect, strokePaint);
    }

    if (el.label != null && el.label!.isNotEmpty) {
      final cover = _findCoveringLaterShapeBounds(index, center);
      var labelCenter = center;
      var labelMaxH = math.max(10.0, el.height - 8.0);

      if (cover != null) {
        final topRoom = (cover.top - el.y).clamp(0.0, el.height).toDouble();
        final bottomRoom =
            ((el.y + el.height) - cover.bottom).clamp(0.0, el.height).toDouble();
        if (topRoom >= bottomRoom) {
          final bandH = math.max(14.0, topRoom);
          labelCenter = Offset(center.dx, el.y + math.min(13.0, bandH / 2 + 2));
          labelMaxH = math.max(12.0, bandH - 4.0);
        } else {
          final bandH = math.max(14.0, bottomRoom);
          labelCenter = Offset(
            center.dx,
            el.y + el.height - math.min(13.0, bandH / 2 + 2),
          );
          labelMaxH = math.max(12.0, bandH - 4.0);
        }
      }

      _paintFittedText(
        canvas,
        el.label!,
        labelCenter,
        color: _contrastText(el.color),
        maxWidth: math.max(12.0, el.width - 10.0),
        maxHeight: labelMaxH,
        preferredFontSize: el.fontSize,
        fontWeight: FontWeight.w700,
      );
    }
    canvas.restore();
  }

  void _drawCircle(
    Canvas canvas,
    CanvasElement el, {
    required int index,
    required bool isIntersecting,
  }) {
    final center = Offset(el.x, el.y);
    final effectiveColor = isIntersecting
        ? el.color.withValues(alpha: math.min(el.color.a, 0.82))
        : el.color;
    canvas.drawCircle(center, el.radius, Paint()..color = effectiveColor);

    final shaded = el.meta['shadedRegion']?.toString();
    if (shaded != null && shaded.isNotEmpty) {
      _drawDiagonalHatch(
        canvas,
        Path()..addOval(Rect.fromCircle(center: center, radius: el.radius)),
        (el.strokeColor ?? el.color).withValues(alpha: 0.25),
      );
    }

    if (el.strokeColor != null || el.highlighted || isIntersecting) {
      final strokePaint = Paint()
        ..color = el.strokeColor ??
            (isIntersecting
                ? el.color.withValues(alpha: 0.95)
                : const Color(0xFF1E293B))
        ..style = PaintingStyle.stroke
        ..strokeWidth = el.highlighted ? 2.8 : math.max(1.6, el.strokeWidth);
      canvas.drawCircle(center, el.radius, strokePaint);
    }

    if (el.label != null && el.label!.isNotEmpty) {
      var labelCenter = center;
      var innerW = math.max(14.0, el.radius * 2 - 10.0);
      var innerH = innerW * 0.85;

      final cover = _findCoveringLaterShapeBounds(index, center);
      if (cover != null) {
        final circleTop = el.y - el.radius;
        final circleBottom = el.y + el.radius;
        final topRoom =
            (cover.top - circleTop).clamp(0.0, el.radius * 2).toDouble();
        final bottomRoom =
            (circleBottom - cover.bottom).clamp(0.0, el.radius * 2).toDouble();
        final offsetY = math.max(12.0, el.radius * 0.62);
        labelCenter = topRoom >= bottomRoom
            ? Offset(center.dx, center.dy - offsetY)
            : Offset(center.dx, center.dy + offsetY);
        final chordHalf = math.sqrt(
          math.max(16.0, el.radius * el.radius - offsetY * offsetY * 0.72),
        );
        innerW = math.max(16.0, chordHalf * 2 - 8.0);
        innerH = math.max(14.0, el.radius * 0.42);
      }

      _paintFittedText(
        canvas,
        el.label!,
        labelCenter,
        color: _contrastText(el.color),
        maxWidth: innerW,
        maxHeight: innerH,
        preferredFontSize: el.fontSize,
        minFontSize: 6.0,
        fontWeight: FontWeight.w700,
      );
    }
  }

  /// Círculo especializado para Diagramas de Venn con opacidad `0.82` sobre
  /// tinte luminoso (máxima legibilidad en intersecciones de 2 y 3 conjuntos).
  void _drawVennCircle(Canvas canvas, CanvasElement el) {
    final center = Offset(el.x, el.y);
    final softTint = Color.lerp(Colors.white, el.color, 0.32)!;
    final fillPaint = Paint()
      ..color = softTint.withValues(alpha: el.opacity.clamp(0.25, 0.82))
      ..blendMode = BlendMode.multiply;
    canvas.drawCircle(center, el.radius, fillPaint);

    final strokePaint = Paint()
      ..color = (el.strokeColor ?? el.color).withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = el.strokeWidth;
    canvas.drawCircle(center, el.radius, strokePaint);
  }

  void _drawTriangle(Canvas canvas, CanvasElement el) {
    final path = Path()
      ..moveTo(el.x + el.width / 2, el.y)
      ..lineTo(el.x + el.width, el.y + el.height)
      ..lineTo(el.x, el.y + el.height)
      ..close();

    canvas.drawPath(path, Paint()..color = el.color);
    if (el.meta['shadedRegion'] != null) {
      _drawDiagonalHatch(
        canvas,
        path,
        (el.strokeColor ?? el.color).withValues(alpha: 0.25),
      );
    }

    if (el.strokeColor != null || el.highlighted) {
      canvas.drawPath(
        path,
        Paint()
          ..color = el.strokeColor ?? const Color(0xFF1E293B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = el.strokeWidth
          ..strokeJoin = StrokeJoin.round,
      );
    }

    if (el.label != null && el.label!.isNotEmpty) {
      _paintFittedText(
        canvas,
        el.label!,
        Offset(el.x + el.width / 2, el.y + el.height * 0.68),
        color: _contrastText(el.color),
        maxWidth: math.max(12.0, el.width * 0.60),
        maxHeight: math.max(10.0, el.height * 0.42),
        preferredFontSize: el.fontSize,
        fontWeight: FontWeight.w700,
      );
    }
  }

  /// Triángulo rectángulo verdadero con **marca cuadrada real de 90°** en la
  /// esquina indicada (`bl`, `br`, `tl`, `tr`).
  void _drawRightTriangle(Canvas canvas, CanvasElement el) {
    final corner = (el.meta['corner'] ?? 'bl').toString().toLowerCase();
    final l = el.x;
    final t = el.y;
    final r = el.x + el.width;
    final b = el.y + el.height;

    late Offset rightVertex;
    late Offset v1;
    late Offset v2;
    late Offset markDx;
    late Offset markDy;

    switch (corner) {
      case 'br':
        rightVertex = Offset(r, b);
        v1 = Offset(l, b);
        v2 = Offset(r, t);
        markDx = const Offset(-1, 0);
        markDy = const Offset(0, -1);
        break;
      case 'tl':
        rightVertex = Offset(l, t);
        v1 = Offset(r, t);
        v2 = Offset(l, b);
        markDx = const Offset(1, 0);
        markDy = const Offset(0, 1);
        break;
      case 'tr':
        rightVertex = Offset(r, t);
        v1 = Offset(l, t);
        v2 = Offset(r, b);
        markDx = const Offset(-1, 0);
        markDy = const Offset(0, 1);
        break;
      case 'bl':
      default:
        rightVertex = Offset(l, b);
        v1 = Offset(r, b);
        v2 = Offset(l, t);
        markDx = const Offset(1, 0);
        markDy = const Offset(0, -1);
        break;
    }

    final path = Path()
      ..moveTo(rightVertex.dx, rightVertex.dy)
      ..lineTo(v1.dx, v1.dy)
      ..lineTo(v2.dx, v2.dy)
      ..close();

    canvas.drawPath(path, Paint()..color = el.color);
    if (el.meta['shadedRegion'] != null) {
      _drawDiagonalHatch(
        canvas,
        path,
        (el.strokeColor ?? el.color).withValues(alpha: 0.25),
      );
    }

    final strokeColor = el.strokeColor ?? const Color(0xFF1E293B);
    canvas.drawPath(
      path,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = el.strokeWidth
        ..strokeJoin = StrokeJoin.round,
    );

    // Marca geométrica real de ángulo recto (90°)
    final sq = math.min(14.0, math.min(el.width, el.height) * 0.20);
    final pA = rightVertex + markDx * sq;
    final pB = rightVertex + markDx * sq + markDy * sq;
    final pC = rightVertex + markDy * sq;

    final rightAngleFill = Path()
      ..moveTo(rightVertex.dx, rightVertex.dy)
      ..lineTo(pA.dx, pA.dy)
      ..lineTo(pB.dx, pB.dy)
      ..lineTo(pC.dx, pC.dy)
      ..close();
    canvas.drawPath(
      rightAngleFill,
      Paint()..color = const Color(0xFFEF4444).withValues(alpha: 0.18),
    );
    final rightAngleStroke = Path()
      ..moveTo(pA.dx, pA.dy)
      ..lineTo(pB.dx, pB.dy)
      ..lineTo(pC.dx, pC.dy);
    canvas.drawPath(
      rightAngleStroke,
      Paint()
        ..color = const Color(0xFFEF4444)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Etiqueta central desplazada al baricentro real del triángulo
    if (el.label != null && el.label!.isNotEmpty) {
      final centroid = Offset(
        (rightVertex.dx + v1.dx + v2.dx) / 3,
        (rightVertex.dy + v1.dy + v2.dy) / 3,
      );
      _paintFittedText(
        canvas,
        el.label!,
        centroid,
        color: _contrastText(el.color),
        maxWidth: math.max(14.0, el.width * 0.52),
        maxHeight: math.max(12.0, el.height * 0.40),
        preferredFontSize: el.fontSize,
        fontWeight: FontWeight.w700,
      );
    }
  }

  /// Polígono regular de `N` lados (`sides`: 3..12).
  void _drawRegularPolygon(Canvas canvas, CanvasElement el) {
    final sides = ((el.meta['sides'] as num?)?.toInt() ?? 6).clamp(3, 12);
    final center = Offset(el.x, el.y);
    final r = el.radius;
    final path = Path();
    // Alineación simétrica con base horizontal cuando corresponde
    final startAngle = -math.pi / 2 + (sides.isEven ? math.pi / sides : 0.0);

    for (int i = 0; i < sides; i++) {
      final a = startAngle + (2 * math.pi * i) / sides;
      final px = center.dx + r * math.cos(a);
      final py = center.dy + r * math.sin(a);
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    path.close();

    canvas.drawPath(path, Paint()..color = el.color);
    if (el.meta['shadedRegion'] != null) {
      _drawDiagonalHatch(
        canvas,
        path,
        (el.strokeColor ?? el.color).withValues(alpha: 0.25),
      );
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = el.strokeColor ?? const Color(0xFF1E293B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = el.strokeWidth
        ..strokeJoin = StrokeJoin.round,
    );

    if (el.label != null && el.label!.isNotEmpty) {
      _paintFittedText(
        canvas,
        el.label!,
        center,
        color: _contrastText(el.color),
        maxWidth: math.max(16.0, r * 1.45),
        maxHeight: math.max(14.0, r * 1.15),
        preferredFontSize: el.fontSize,
        fontWeight: FontWeight.w700,
      );
    }
  }

  /// Arco angular geométrico dibujado progresivamente (`0.0 -> 1.0`).
  void _drawAngleArc(
    Canvas canvas,
    CanvasElement el, {
    required double progress,
    required CollisionResolver resolver,
  }) {
    if (progress <= 0.01) return;
    final center = Offset(el.x, el.y);
    final r = el.radius;
    final startDeg = (el.meta['startAngle'] as num?)?.toDouble() ?? 0.0;
    final sweepDeg = (el.meta['sweepAngle'] as num?)?.toDouble() ?? 60.0;
    final startRad = -startDeg * math.pi / 180.0;
    final sweepRad = -sweepDeg * math.pi / 180.0 * progress;

    // Rayos de referencia del ángulo
    final rayLen = r * 1.45 * progress;
    final rayPaint = Paint()
      ..color = const Color(0xFF475569)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      center,
      Offset(center.dx + rayLen * math.cos(startRad), center.dy + rayLen * math.sin(startRad)),
      rayPaint,
    );
    final endRadFull = -(startDeg + sweepDeg) * math.pi / 180.0;
    canvas.drawLine(
      center,
      Offset(center.dx + rayLen * math.cos(endRadFull), center.dy + rayLen * math.sin(endRadFull)),
      rayPaint,
    );

    // Sector sombreado y arco
    final rect = Rect.fromCircle(center: center, radius: r);
    final sector = Path()
      ..moveTo(center.dx, center.dy)
      ..arcTo(rect, startRad, sweepRad, false)
      ..close();
    canvas.drawPath(sector, Paint()..color = el.color.withValues(alpha: 0.18));

    final arcPath = Path()..addArc(rect, startRad, sweepRad);
    canvas.drawPath(
      arcPath,
      Paint()
        ..color = el.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = el.strokeWidth
        ..strokeCap = StrokeCap.round,
    );

    if (el.label != null && el.label!.isNotEmpty && progress > 0.5) {
      final midRad = -(startDeg + sweepDeg / 2) * math.pi / 180.0;
      final lx = center.dx + (r + 16.0) * math.cos(midRad);
      final ly = center.dy + (r + 16.0) * math.sin(midRad);
      _paintPillLabel(
        canvas,
        el.label!,
        Offset(lx, ly),
        bgColor: Colors.white.withValues(alpha: 0.94),
        textColor: el.color,
        borderColor: el.color.withValues(alpha: 0.45),
        fontSize: 10.5,
        resolver: resolver,
      );
    }
  }

  void _drawDiagonalHatch(Canvas canvas, Path clipPath, Color color) {
    final bounds = clipPath.getBounds();
    canvas.save();
    canvas.clipPath(clipPath);
    final hatchPaint = Paint()
      ..color = color
      ..strokeWidth = 1.2;
    const step = 9.0;
    for (double d = -bounds.height; d < bounds.width + bounds.height; d += step) {
      canvas.drawLine(
        Offset(bounds.left + d, bounds.bottom),
        Offset(bounds.left + d + bounds.height, bounds.top),
        hatchPaint,
      );
    }
    canvas.restore();
  }

  void _drawLine(
    Canvas canvas,
    CanvasElement el, {
    required bool dashed,
    required double progress,
  }) {
    if (progress <= 0.01) return;
    final paint = Paint()
      ..color = el.color
      ..strokeWidth = el.strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final p1 = Offset(el.x, el.y);
    final p2Full = Offset(el.x2, el.y2);
    final p2 = Offset.lerp(p1, p2Full, progress.clamp(0.0, 1.0))!;

    if (!dashed) {
      final path = Path()
        ..moveTo(p1.dx, p1.dy)
        ..lineTo(p2Full.dx, p2Full.dy);
      _drawProgressivePath(canvas, path, paint, progress);
      return;
    }

    final total = (p2 - p1).distance;
    if (total == 0) return;
    final dir = (p2 - p1) / total;
    const dashLen = 6.0;
    const gapLen = 4.0;
    double dist = 0;
    while (dist < total) {
      final end = math.min(dist + dashLen, total);
      canvas.drawLine(p1 + dir * dist, p1 + dir * end, paint);
      dist += dashLen + gapLen;
    }
  }

  void _drawArrow(
    Canvas canvas,
    CanvasElement el, {
    required double progress,
    required CollisionResolver resolver,
  }) {
    if (progress <= 0.01) return;
    final p1 = Offset(el.x, el.y);
    final p2Full = Offset(el.x2, el.y2);
    final p2 = Offset.lerp(p1, p2Full, progress.clamp(0.0, 1.0))!;

    final paint = Paint()
      ..color = el.color
      ..strokeWidth = el.strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(p1.dx, p1.dy)
      ..lineTo(p2Full.dx, p2Full.dy);
    _drawProgressivePath(canvas, path, paint, progress);

    if (progress > 0.25) {
      _drawArrowHead(canvas, p1, p2, el.color, headSize: 9 * math.min(1.0, progress * 1.2));
      if (el.doubleHead && progress > 0.65) {
        _drawArrowHead(canvas, p2, p1, el.color, headSize: 9);
      }
    }

    // Partículas de energía/velocidad viajando a 60fps sobre flechas animadas
    if (el.animated && progress >= 0.85) {
      const particleCount = 3;
      for (int i = 0; i < particleCount; i++) {
        final t = (animationPhase * 1.4 + i / particleCount) % 1.0;
        final pos = Offset.lerp(p1, p2Full, t)!;
        canvas.drawCircle(
          pos,
          4.0,
          Paint()..color = Colors.white.withValues(alpha: 0.9),
        );
        canvas.drawCircle(pos, 2.4, Paint()..color = el.color);
      }
    }

    if (el.label != null && el.label!.isNotEmpty && progress > 0.45) {
      final mid = Offset((p1.dx + p2Full.dx) / 2, (p1.dy + p2Full.dy) / 2);
      final isMostlyVertical = (p2Full.dy - p1.dy).abs() > (p2Full.dx - p1.dx).abs();
      final labelOffset = isMostlyVertical
          ? Offset(mid.dx + 22, mid.dy)
          : Offset(mid.dx, mid.dy - 12);

      _paintPillLabel(
        canvas,
        el.label!,
        labelOffset,
        bgColor: Colors.white.withValues(alpha: 0.92),
        textColor: el.color,
        borderColor: el.color.withValues(alpha: 0.35),
        fontSize: el.fontSize > 0 ? el.fontSize - 1.5 : 11,
        resolver: resolver,
      );
    }
  }

  /// Flecha curva cuadrática (ideal para transferencias `+X / -X` o relaciones circulares)
  /// con trazado progresivo real mediante `PathMetrics`.
  void _drawCurvedArrow(
    Canvas canvas,
    CanvasElement el, {
    required double progress,
    required CollisionResolver resolver,
  }) {
    if (progress <= 0.01) return;
    final p1 = Offset(el.x, el.y);
    final p2 = Offset(el.x2, el.y2);
    final ctrlX = (el.meta['ctrlX'] as num?)?.toDouble() ?? (p1.dx + p2.dx) / 2;
    final ctrlY = (el.meta['ctrlY'] as num?)?.toDouble() ?? math.min(p1.dy, p2.dy) - 28.0;
    final ctrl = Offset(ctrlX, ctrlY);

    final path = Path()
      ..moveTo(p1.dx, p1.dy)
      ..quadraticBezierTo(ctrl.dx, ctrl.dy, p2.dx, p2.dy);

    final paint = Paint()
      ..color = el.color
      ..strokeWidth = el.strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    _drawProgressivePath(canvas, path, paint, progress);

    final metrics = path.computeMetrics().toList();
    if (metrics.isNotEmpty) {
      final m = metrics.first;
      final tipDist = m.length * progress.clamp(0.0, 1.0);
      final tipTangent = m.getTangentForOffset(tipDist);
      if (tipTangent != null && progress > 0.25) {
        final backPoint = tipTangent.position - tipTangent.vector * 10.0;
        _drawArrowHead(canvas, backPoint, tipTangent.position, el.color, headSize: 8.5);
      }

      // Partícula animada viajando por la curva
      if (el.animated && progress >= 0.85) {
        final pos = m.getTangentForOffset((animationPhase * 1.3 % 1.0) * m.length)?.position;
        if (pos != null) {
          canvas.drawCircle(pos, 3.8, Paint()..color = Colors.white);
          canvas.drawCircle(pos, 2.3, Paint()..color = el.color);
        }
      }

      if (el.label != null && el.label!.isNotEmpty && progress > 0.45) {
        final midPoint = m.getTangentForOffset(m.length * 0.5)?.position ??
            Offset(ctrl.dx, ctrl.dy);
        _paintPillLabel(
          canvas,
          el.label!,
          Offset(midPoint.dx, midPoint.dy - 10),
          bgColor: Colors.white.withValues(alpha: 0.94),
          textColor: el.color,
          borderColor: el.color.withValues(alpha: 0.40),
          fontSize: 10.5,
          resolver: resolver,
        );
      }
    }
  }

  void _drawArrowHead(
    Canvas canvas,
    Offset from,
    Offset to,
    Color color, {
    double headSize = 8,
  }) {
    final angle = math.atan2(to.dy - from.dy, to.dx - from.dx);
    const spread = 0.45;
    final path = Path()
      ..moveTo(to.dx, to.dy)
      ..lineTo(
        to.dx - headSize * math.cos(angle - spread),
        to.dy - headSize * math.sin(angle - spread),
      )
      ..lineTo(
        to.dx - headSize * math.cos(angle + spread),
        to.dy - headSize * math.sin(angle + spread),
      )
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _drawBracket(
    Canvas canvas,
    CanvasElement el, {
    required double progress,
    required CollisionResolver resolver,
  }) {
    if (progress <= 0.01) return;
    final y = el.y;
    final x1 = math.min(el.x, el.x2);
    final x2 = math.max(el.x, el.x2);
    final tickDir = el.height >= 0 ? 1.0 : -1.0;
    const tickLen = 7.0;

    final paint = Paint()
      ..color = el.color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(x1, y - tickLen * tickDir)
      ..lineTo(x1, y)
      ..lineTo(x2, y)
      ..lineTo(x2, y - tickLen * tickDir);
    _drawProgressivePath(canvas, path, paint, progress);

    if (el.label != null && el.label!.isNotEmpty && progress > 0.45) {
      _paintPillLabel(
        canvas,
        el.label!,
        Offset((x1 + x2) / 2, y + (tickDir > 0 ? 13 : -14)),
        bgColor: el.color.withValues(alpha: 0.12),
        textColor: el.color,
        borderColor: el.color.withValues(alpha: 0.35),
        fontSize: 10.5,
        resolver: resolver,
      );
    }
  }

  void _drawSequenceSlot(Canvas canvas, CanvasElement el) {
    final rect = Rect.fromLTWH(el.x, el.y, el.width, el.height);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(10));

    final bgColor = el.highlighted
        ? el.color.withValues(alpha: 0.16)
        : Colors.white;
    canvas.drawRRect(rrect, Paint()..color = bgColor);

    final borderPaint = Paint()
      ..color = el.highlighted ? el.color : const Color(0xFFCBD5E1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = el.highlighted ? 2.4 : 1.6;
    canvas.drawRRect(rrect, borderPaint);

    if (el.label != null) {
      _paintFittedText(
        canvas,
        el.label!,
        rect.center,
        color: el.highlighted ? el.color : const Color(0xFF0F172A),
        maxWidth: math.max(12.0, el.width - 10.0),
        maxHeight: math.max(12.0, el.height - 8.0),
        preferredFontSize: el.fontSize + 2,
        fontWeight: FontWeight.w800,
      );
    }

    if (el.sublabel != null && el.sublabel!.isNotEmpty) {
      _paintFittedText(
        canvas,
        el.sublabel!,
        Offset(rect.center.dx, rect.bottom + 11),
        color: const Color(0xFF64748B),
        maxWidth: math.max(el.width + 16.0, 64.0),
        maxHeight: 16.0,
        preferredFontSize: 10,
        minFontSize: 7.5,
        maxLines: 1,
        fontWeight: FontWeight.w600,
      );
    }
  }

  /// Tarjeta conceptual estilizada (para mapas conceptuales, procesos,
  /// cuadros comparativos y líneas de tiempo).
  void _drawCard(Canvas canvas, CanvasElement el) {
    final rect = Rect.fromLTWH(el.x, el.y, el.width, el.height);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(10));
    final cardStyle = el.meta['cardStyle']?.toString() ?? 'standard';
    final isFilled = cardStyle == 'filled';
    final points = (el.meta['points'] as List?)
            ?.map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const <String>[];

    // Sombra suave
    canvas.drawRRect(
      rrect.shift(const Offset(0, 2)),
      Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.06),
    );

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = isFilled
            ? el.color
            : (el.highlighted ? el.color.withValues(alpha: 0.10) : Colors.white),
    );

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = isFilled
            ? el.color
            : (el.highlighted ? el.color : el.color.withValues(alpha: 0.45))
        ..style = PaintingStyle.stroke
        ..strokeWidth = el.highlighted ? 2.2 : 1.4,
    );

    if (!isFilled) {
      // Franja superior de color
      final headerStrip = RRect.fromRectAndCorners(
        Rect.fromLTWH(rect.left, rect.top, rect.width, math.min(5.0, rect.height * 0.14)),
        topLeft: const Radius.circular(10),
        topRight: const Radius.circular(10),
      );
      canvas.drawRRect(headerStrip, Paint()..color = el.color);
    }

    // Círculo numerado opcional en esquina superior derecha
    if (el.badge != null && el.badge!.isNotEmpty) {
      final bc = Offset(rect.right - 11, rect.top + 11);
      canvas.drawCircle(bc, 8.5, Paint()..color = el.color);
      _paintFittedText(
        canvas,
        el.badge!,
        bc,
        color: _contrastText(el.color),
        maxWidth: 15,
        maxHeight: 14,
        preferredFontSize: 8.5,
        maxLines: 1,
        fontWeight: FontWeight.w800,
      );
    }

    if (points.isNotEmpty) {
      // Modo tarjeta comparativa: título arriba + viñetas limpias debajo
      final headerH = math.min(24.0, rect.height * 0.28);
      if (el.label != null) {
        _paintFittedText(
          canvas,
          el.label!,
          Offset(rect.center.dx, rect.top + 6 + headerH / 2),
          color: isFilled ? _contrastText(el.color) : el.color,
          maxWidth: math.max(16.0, rect.width - 14.0),
          maxHeight: headerH,
          preferredFontSize: el.fontSize,
          maxLines: 2,
          fontWeight: FontWeight.w800,
        );
      }
      final divY = rect.top + headerH + 8;
      canvas.drawLine(
        Offset(rect.left + 8, divY),
        Offset(rect.right - 8, divY),
        Paint()
          ..color = el.color.withValues(alpha: 0.22)
          ..strokeWidth = 1.0,
      );

      final availH = math.max(16.0, rect.bottom - divY - 6);
      final rowH = availH / points.length;
      for (int p = 0; p < points.length; p++) {
        final py = divY + 3 + rowH * (p + 0.5);
        _paintFittedText(
          canvas,
          '• ${points[p]}',
          Offset(rect.center.dx, py),
          color: const Color(0xFF334155),
          maxWidth: math.max(16.0, rect.width - 12.0),
          maxHeight: math.max(10.0, rowH - 2.0),
          preferredFontSize: 9.8,
          minFontSize: 6.5,
          maxLines: 2,
          fontWeight: FontWeight.w600,
        );
      }
      return;
    }

    // Modo tarjeta estándar: título + subtítulo opcional
    final hasSub = el.sublabel != null && el.sublabel!.isNotEmpty;
    if (el.label != null) {
      _paintFittedText(
        canvas,
        el.label!,
        Offset(
          rect.center.dx,
          hasSub ? rect.top + rect.height * 0.38 : rect.center.dy + 2,
        ),
        color: isFilled ? _contrastText(el.color) : const Color(0xFF0F172A),
        maxWidth: math.max(14.0, rect.width - 12.0),
        maxHeight: hasSub ? rect.height * 0.44 : rect.height - 12.0,
        preferredFontSize: el.fontSize,
        minFontSize: 6.5,
        maxLines: 2,
        fontWeight: FontWeight.w800,
      );
    }
    if (hasSub) {
      _paintFittedText(
        canvas,
        el.sublabel!,
        Offset(rect.center.dx, rect.top + rect.height * 0.74),
        color: isFilled
            ? _contrastText(el.color).withValues(alpha: 0.88)
            : const Color(0xFF475569),
        maxWidth: math.max(14.0, rect.width - 12.0),
        maxHeight: rect.height * 0.34,
        preferredFontSize: math.max(8.5, el.fontSize - 1.5),
        minFontSize: 6.5,
        maxLines: 2,
        fontWeight: FontWeight.w600,
      );
    }
  }

  /// Balanza algebraica visual (izquierda = derecha) para Familia B.
  void _drawBalanceScale(Canvas canvas, CanvasElement el) {
    final rect = Rect.fromLTWH(el.x, el.y, el.width, el.height);
    final cx = rect.center.dx;
    final baseY = rect.bottom - 10;
    final pivotY = rect.top + rect.height * 0.44;
    final tiltDeg = (el.meta['tiltDeg'] as num?)?.toDouble() ?? 0.0;
    final tiltRad = tiltDeg * math.pi / 180.0;

    final leftColor = Color((el.meta['leftColor'] as int?) ?? 0xFF2563EB);
    final rightColor = Color((el.meta['rightColor'] as int?) ?? 0xFF10B981);
    final leftLabel = (el.meta['leftLabel'] ?? '').toString();
    final rightLabel = (el.meta['rightLabel'] ?? '').toString();
    final op = (el.meta['operator'] ?? '=').toString();
    final leftItems = (el.meta['leftItems'] as List?)?.map((e) => e.toString()).toList() ?? const [];
    final rightItems = (el.meta['rightItems'] as List?)?.map((e) => e.toString()).toList() ?? const [];

    // Base y columna central
    final basePaint = Paint()..color = const Color(0xFF334155);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, baseY), width: 96, height: 10),
        const Radius.circular(5),
      ),
      basePaint,
    );
    final fulcrum = Path()
      ..moveTo(cx, pivotY)
      ..lineTo(cx - 20, baseY - 4)
      ..lineTo(cx + 20, baseY - 4)
      ..close();
    canvas.drawPath(fulcrum, Paint()..color = const Color(0xFF475569));

    // Barra inclinable
    final halfBeam = rect.width * 0.40;
    final leftTip = Offset(
      cx - halfBeam * math.cos(tiltRad),
      pivotY - halfBeam * math.sin(tiltRad),
    );
    final rightTip = Offset(
      cx + halfBeam * math.cos(tiltRad),
      pivotY + halfBeam * math.sin(tiltRad),
    );
    canvas.drawLine(
      leftTip,
      rightTip,
      Paint()
        ..color = const Color(0xFF1E293B)
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round,
    );

    // Operador central (=, ≠, >, <)
    canvas.drawCircle(Offset(cx, pivotY), 13, Paint()..color = el.color);
    _paintFittedText(
      canvas,
      op,
      Offset(cx, pivotY),
      color: Colors.white,
      maxWidth: 22,
      maxHeight: 20,
      preferredFontSize: 13,
      fontWeight: FontWeight.w800,
    );

    // Platillos y cajas de contenido
    void drawPan(Offset tip, Color color, String label, List<String> items) {
      final panY = tip.dy + 26;
      final panW = math.min(108.0, rect.width * 0.36);
      final stringPaint = Paint()
        ..color = const Color(0xFF64748B)
        ..strokeWidth = 1.5;
      canvas.drawLine(tip, Offset(tip.dx - panW * 0.38, panY), stringPaint);
      canvas.drawLine(tip, Offset(tip.dx + panW * 0.38, panY), stringPaint);

      // Platillo
      final tray = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(tip.dx, panY + 3), width: panW, height: 7),
        const Radius.circular(4),
      );
      canvas.drawRRect(tray, Paint()..color = const Color(0xFF475569));

      // Bloque o bloques sobre el platillo
      if (items.isNotEmpty) {
        final chipGap = 4.0;
        final chipW = math.min(44.0, (panW - 4 - chipGap * (items.length - 1)) / items.length);
        final startX = tip.dx - (chipW * items.length + chipGap * (items.length - 1)) / 2;
        for (int i = 0; i < items.length; i++) {
          final r = Rect.fromLTWH(startX + i * (chipW + chipGap), panY - 26, chipW, 24);
          canvas.drawRRect(
            RRect.fromRectAndRadius(r, const Radius.circular(6)),
            Paint()..color = color,
          );
          _paintFittedText(
            canvas,
            items[i],
            r.center,
            color: Colors.white,
            maxWidth: chipW - 4,
            maxHeight: 20,
            preferredFontSize: 10.5,
            fontWeight: FontWeight.w800,
          );
        }
      } else {
        final box = Rect.fromCenter(
          center: Offset(tip.dx, panY - 16),
          width: panW * 0.88,
          height: 28,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(box, const Radius.circular(8)),
          Paint()..color = color,
        );
        _paintFittedText(
          canvas,
          label,
          box.center,
          color: _contrastText(color),
          maxWidth: box.width - 8,
          maxHeight: 24,
          preferredFontSize: 12,
          fontWeight: FontWeight.w800,
        );
      }
    }

    drawPan(leftTip, leftColor, leftLabel, leftItems);
    drawPan(rightTip, rightColor, rightLabel, rightItems);
  }

  /// Grilla visual de fracciones / porcentajes para Familia B.
  void _drawFractionGrid(Canvas canvas, CanvasElement el) {
    final rows = ((el.meta['rows'] as num?)?.toInt() ?? 2).clamp(1, 10);
    final cols = ((el.meta['cols'] as num?)?.toInt() ?? 5).clamp(1, 10);
    final filled = ((el.meta['filled'] as num?)?.toInt() ?? 0).clamp(0, rows * cols);
    final cellW = el.width / cols;
    final cellH = el.height / rows;
    final emptyColor = el.strokeColor ?? const Color(0xFFE2E8F0);

    int idx = 0;
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final cellRect = Rect.fromLTWH(
          el.x + c * cellW + 1.5,
          el.y + r * cellH + 1.5,
          math.max(4.0, cellW - 3.0),
          math.max(4.0, cellH - 3.0),
        );
        final isFilled = idx < filled;
        final rrect = RRect.fromRectAndRadius(cellRect, const Radius.circular(4));
        canvas.drawRRect(rrect, Paint()..color = isFilled ? el.color : emptyColor);
        canvas.drawRRect(
          rrect,
          Paint()
            ..color = isFilled
                ? Colors.white.withValues(alpha: 0.7)
                : const Color(0xFFCBD5E1)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0,
        );
        idx++;
      }
    }
  }

  /// Gráfico circular (Pie Chart) con porcentajes y leyenda lateral limpia.
  void _drawPieChart(
    Canvas canvas,
    CanvasElement el, {
    required double progress,
  }) {
    final slicesRaw = el.meta['slices'] as List? ?? const [];
    if (slicesRaw.isEmpty) return;

    final slices = slicesRaw.whereType<Map<String, dynamic>>().toList();
    final total = slices
        .map((s) => (s['value'] as num?)?.toDouble() ?? 0.0)
        .fold<double>(0.0, (a, b) => a + b);
    if (total <= 0) return;

    final center = Offset(el.x, el.y);
    final r = el.radius;
    final rect = Rect.fromCircle(center: center, radius: r);
    final sweepFactor = progress.clamp(0.05, 1.0);
    double startAngle = -math.pi / 2;

    for (final s in slices) {
      final val = (s['value'] as num?)?.toDouble() ?? 0.0;
      final frac = val / total;
      final sweep = 2 * math.pi * frac * sweepFactor;
      final col = Color((s['color'] as int?) ?? 0xFF2563EB);
      final highlighted = s['highlighted'] == true;
      final midAngle = startAngle + sweep / 2;
      final shift = highlighted
          ? Offset(math.cos(midAngle) * 5.0, math.sin(midAngle) * 5.0)
          : Offset.zero;

      final sliceRect = rect.shift(shift);
      canvas.drawArc(sliceRect, startAngle, sweep, true, Paint()..color = col);
      canvas.drawArc(
        sliceRect,
        startAngle,
        sweep,
        true,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );

      if (frac >= 0.10 && progress > 0.6) {
        final pct = '${(frac * 100).round()}%';
        final tx = center.dx + shift.dx + r * 0.60 * math.cos(midAngle);
        final ty = center.dy + shift.dy + r * 0.60 * math.sin(midAngle);
        _paintFittedText(
          canvas,
          pct,
          Offset(tx, ty),
          color: _contrastText(col),
          maxWidth: r * 0.65,
          maxHeight: 16,
          preferredFontSize: 10.5,
          fontWeight: FontWeight.w800,
        );
      }

      startAngle += sweep;
    }

    // Leyenda a la derecha sin solapes
    final legendX = (el.meta['legendX'] as num?)?.toDouble() ?? (center.dx + r + 18);
    final legendW = (el.meta['legendWidth'] as num?)?.toDouble() ?? 130.0;
    final rowH = math.min(24.0, (scene.height - 46) / math.max(1, slices.length));
    final startY = center.dy - (slices.length * rowH) / 2 + rowH / 2;

    for (int i = 0; i < slices.length; i++) {
      final s = slices[i];
      final val = (s['value'] as num?)?.toDouble() ?? 0.0;
      final pct = ((val / total) * 100).round();
      final col = Color((s['color'] as int?) ?? 0xFF2563EB);
      final ly = startY + i * rowH;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(legendX + 6, ly), width: 10, height: 10),
          const Radius.circular(3),
        ),
        Paint()..color = col,
      );

      final rawLabel = (s['label'] ?? '').toString().trim();
      final label = rawLabel.contains('%') ? rawLabel : '$rawLabel ($pct%)';
      final fitted = CollisionResolver.fitText(
        label,
        color: const Color(0xFF1E293B),
        maxWidth: math.max(30.0, legendW - 18),
        maxHeight: rowH - 2,
        preferredFontSize: 10.5,
        minFontSize: 7.0,
        maxLines: 1,
        fontWeight: FontWeight.w700,
        textAlign: TextAlign.left,
      );
      fitted?.painter.paint(
        canvas,
        Offset(legendX + 16, ly - fitted.size.height / 2),
      );
    }
  }

  /// Tabla matricial de decisiones lógicas (Sí / No / ✓ / ✗) para Familia B.
  void _drawMatrixTable(Canvas canvas, CanvasElement el) {
    final headers = (el.meta['headers'] as List?)?.map((e) => e.toString()).toList() ?? const [];
    final rows = (el.meta['rows'] as List?)?.map((e) => e.toString()).toList() ?? const [];
    final cells = (el.meta['cells'] as List?)
            ?.map((r) => (r as List).map((c) => c.toString()).toList())
            .toList() ??
        const <List<String>>[];
    final cornerLabel = (el.meta['cornerLabel'] ?? '').toString();
    final hiRow = (el.meta['highlightRow'] as num?)?.toInt() ?? -1;
    final hiCol = (el.meta['highlightCol'] as num?)?.toInt() ?? -1;

    final colCount = math.max(1, headers.length + 1);
    final rowCount = math.max(1, rows.length + 1);
    final firstColW = math.min(el.width * 0.30, el.width / colCount + 16.0);
    final dataColW = colCount > 1 ? (el.width - firstColW) / (colCount - 1) : el.width;
    final rowH = el.height / rowCount;

    final outer = RRect.fromRectAndRadius(
      Rect.fromLTWH(el.x, el.y, el.width, el.height),
      const Radius.circular(10),
    );
    canvas.drawRRect(outer, Paint()..color = Colors.white);

    // Encabezado superior
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(el.x, el.y, el.width, rowH),
        topLeft: const Radius.circular(10),
        topRight: const Radius.circular(10),
      ),
      Paint()..color = el.color,
    );

    if (cornerLabel.isNotEmpty) {
      _paintFittedText(
        canvas,
        cornerLabel,
        Offset(el.x + firstColW / 2, el.y + rowH / 2),
        color: Colors.white,
        maxWidth: firstColW - 6,
        maxHeight: rowH - 4,
        preferredFontSize: 10,
        fontWeight: FontWeight.w800,
      );
    }

    for (int c = 0; c < headers.length; c++) {
      final cx = el.x + firstColW + c * dataColW + dataColW / 2;
      _paintFittedText(
        canvas,
        headers[c],
        Offset(cx, el.y + rowH / 2),
        color: Colors.white,
        maxWidth: math.max(14.0, dataColW - 6),
        maxHeight: rowH - 4,
        preferredFontSize: 10.5,
        fontWeight: FontWeight.w800,
      );
    }

    final gridLinePaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1.0;

    for (int r = 0; r < rows.length; r++) {
      final ry = el.y + (r + 1) * rowH;
      final isHiRow = r == hiRow;
      if (isHiRow) {
        canvas.drawRect(
          Rect.fromLTWH(el.x, ry, el.width, rowH),
          Paint()..color = const Color(0xFFDCFCE7).withValues(alpha: 0.55),
        );
      } else if (r.isOdd) {
        canvas.drawRect(
          Rect.fromLTWH(el.x, ry, el.width, rowH),
          Paint()..color = const Color(0xFFF8FAFC),
        );
      }

      canvas.drawLine(Offset(el.x, ry), Offset(el.x + el.width, ry), gridLinePaint);

      _paintFittedText(
        canvas,
        rows[r],
        Offset(el.x + firstColW / 2, ry + rowH / 2),
        color: const Color(0xFF0F172A),
        maxWidth: firstColW - 8,
        maxHeight: rowH - 4,
        preferredFontSize: 10.5,
        fontWeight: FontWeight.w700,
      );

      for (int c = 0; c < headers.length; c++) {
        final cx = el.x + firstColW + c * dataColW;
        if (c == hiCol && !isHiRow) {
          canvas.drawRect(
            Rect.fromLTWH(cx, ry, dataColW, rowH),
            Paint()..color = const Color(0xFFE0E7FF).withValues(alpha: 0.45),
          );
        }
        final rawVal = (r < cells.length && c < cells[r].length) ? cells[r][c] : '';
        final lower = rawVal.toLowerCase().trim();
        final cellCenter = Offset(cx + dataColW / 2, ry + rowH / 2);

        if (lower == 'si' || lower == 'sí' || lower == '✓' || lower == 'yes' || lower == 'v') {
          _drawMiniStatusChip(canvas, cellCenter, '✓', const Color(0xFFDCFCE7), const Color(0xFF15803D));
        } else if (lower == 'no' || lower == '✗' || lower == 'x' || lower == 'f') {
          _drawMiniStatusChip(canvas, cellCenter, '✗', const Color(0xFFFEE2E2), const Color(0xFFB91C1C));
        } else if (lower == '?') {
          _drawMiniStatusChip(canvas, cellCenter, '?', const Color(0xFFFEF3C7), const Color(0xFFB45309));
        } else if (rawVal.isNotEmpty) {
          _paintFittedText(
            canvas,
            rawVal,
            cellCenter,
            color: const Color(0xFF334155),
            maxWidth: math.max(12.0, dataColW - 6),
            maxHeight: rowH - 4,
            preferredFontSize: 10,
            fontWeight: FontWeight.w600,
          );
        }
      }
    }

    // Líneas verticales divisorias y borde exterior
    canvas.drawLine(
      Offset(el.x + firstColW, el.y),
      Offset(el.x + firstColW, el.y + el.height),
      gridLinePaint,
    );
    for (int c = 1; c < headers.length; c++) {
      final vx = el.x + firstColW + c * dataColW;
      canvas.drawLine(Offset(vx, el.y + rowH), Offset(vx, el.y + el.height), gridLinePaint);
    }

    canvas.drawRRect(
      outer,
      Paint()
        ..color = const Color(0xFFCBD5E1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  void _drawMiniStatusChip(
    Canvas canvas,
    Offset center,
    String symbol,
    Color bg,
    Color fg,
  ) {
    final rrect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: 22, height: 18),
      const Radius.circular(6),
    );
    canvas.drawRRect(rrect, Paint()..color = bg);
    _paintFittedText(
      canvas,
      symbol,
      center,
      color: fg,
      maxWidth: 18,
      maxHeight: 16,
      preferredFontSize: 11,
      fontWeight: FontWeight.w900,
    );
  }

  /// Pista graduada de física / cinemática dibujada progresivamente.
  void _drawTrackAxis(
    Canvas canvas,
    CanvasElement el, {
    required double progress,
  }) {
    if (progress <= 0.01) return;
    final p1 = Offset(el.x, el.y);
    final p2Full = Offset(el.x2, el.y2);

    final axisPath = Path()
      ..moveTo(p1.dx, p1.dy)
      ..lineTo(p2Full.dx, p2Full.dy);
    _drawProgressivePath(
      canvas,
      axisPath,
      Paint()
        ..color = el.color
        ..strokeWidth = el.strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
      progress,
    );

    final ticks = ((el.meta['ticks'] as num?)?.toInt() ?? 5).clamp(2, 10);
    final minVal = (el.meta['min'] as num?)?.toDouble() ?? 0.0;
    final maxVal = (el.meta['max'] as num?)?.toDouble() ?? 100.0;
    final unit = (el.meta['unit'] ?? '').toString();
    final showLabels = el.meta['showLabels'] != false;

    final tickPaint = Paint()
      ..color = el.color.withValues(alpha: 0.75)
      ..strokeWidth = 1.6;

    for (int i = 0; i < ticks; i++) {
      final frac = i / (ticks - 1);
      if (frac > progress + 0.05) continue;
      final tx = p1.dx + (p2Full.dx - p1.dx) * frac;
      canvas.drawLine(Offset(tx, p1.dy - 5), Offset(tx, p1.dy + 5), tickPaint);
      if (showLabels) {
        final v = minVal + (maxVal - minVal) * frac;
        final txt = v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);
        final suffix = (i == ticks - 1 && unit.isNotEmpty) ? ' $unit' : '';
        _paintFittedText(
          canvas,
          '$txt$suffix',
          Offset(tx, p1.dy + 13),
          color: const Color(0xFF475569),
          maxWidth: 44,
          maxHeight: 14,
          preferredFontSize: 9.0,
          maxLines: 1,
          fontWeight: FontWeight.w600,
        );
      }
    }
  }

  void _drawBadge(
    Canvas canvas,
    CanvasElement el, {
    required CollisionResolver resolver,
    required double entryT,
    required double bounceScale,
  }) {
    if (el.label == null || entryT <= 0.01) return;
    final totalScale = (0.92 + 0.08 * entryT) * bounceScale;

    canvas.save();
    if ((totalScale - 1.0).abs() > 0.002) {
      canvas.translate(el.x, el.y);
      canvas.scale(totalScale, totalScale);
      canvas.translate(-el.x, -el.y);
    }
    _paintPillLabel(
      canvas,
      el.label!,
      Offset(el.x, el.y),
      bgColor: el.color,
      textColor: _contrastText(el.color),
      borderColor: el.isResultBadge ? Colors.white.withValues(alpha: 0.65) : el.color,
      fontSize: el.isResultBadge ? el.fontSize : el.fontSize - 1,
      resolver: resolver,
    );
    canvas.restore();
  }

  void _drawTextElement(
    Canvas canvas,
    CanvasElement el, {
    required CollisionResolver resolver,
    required double entryT,
  }) {
    if (el.label == null || entryT <= 0.01) return;
    final fitted = CollisionResolver.fitText(
      el.label!,
      color: el.color.withValues(alpha: (el.color.a * entryT).clamp(0.0, 1.0)),
      maxWidth: math.max(40.0, scene.width - 24.0),
      maxHeight: 40.0,
      preferredFontSize: el.fontSize,
      fontWeight: el.highlighted ? FontWeight.w800 : FontWeight.w600,
    );
    if (fitted == null) return;

    final resolved = resolver.resolveAndRegister(
      Offset(el.x, el.y),
      fitted.size,
      padding: 2.0,
    );
    fitted.painter.paint(canvas, resolved.topLeft);
  }

  void _drawHeatWaves(Canvas canvas, CanvasElement el) {
    final t = animationPhase * 2 * math.pi;
    const count = 3;
    final wavePaint = Paint()
      ..color = el.color.withValues(alpha: 0.78)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < count; i++) {
      final baseX = el.x + (el.width / (count + 1)) * (i + 1);
      final shiftY = ((animationPhase + i * 0.33) % 1.0) * 10.0;
      final path = Path();
      const steps = 10;
      for (int s = 0; s <= steps; s++) {
        final frac = s / steps;
        final py = el.y + el.height - frac * el.height - shiftY;
        final px = baseX + math.sin(frac * 2.5 * math.pi + t * 2 + i) * 4.5;
        if (s == 0) {
          path.moveTo(px, py);
        } else {
          path.lineTo(px, py);
        }
      }
      canvas.drawPath(path, wavePaint);
    }
  }

  Set<int> _findIntersectingCircleIndices(List<CanvasElement> elements) {
    final result = <int>{};
    for (int i = 0; i < elements.length; i++) {
      final a = elements[i];
      if (a.type != 'circle') continue;
      for (int j = i + 1; j < elements.length; j++) {
        final b = elements[j];
        if (b.type != 'circle') continue;
        final dist = (Offset(a.x, a.y) - Offset(b.x, b.y)).distance;
        if (dist < (a.radius + b.radius) - 2.0 && dist > 1.0) {
          result.add(i);
          result.add(j);
        }
      }
    }
    return result;
  }

  Rect? _findCoveringLaterShapeBounds(int index, Offset center) {
    for (int j = index + 1; j < scene.elements.length; j++) {
      final other = scene.elements[j];
      Rect? bounds;
      switch (other.type) {
        case 'circle':
        case 'regular_polygon':
          if ((Offset(other.x, other.y) - center).distance <=
              other.radius + 4.0) {
            bounds = Rect.fromCircle(
              center: Offset(other.x, other.y),
              radius: other.radius,
            );
          }
          break;
        case 'rect':
        case 'card':
          final r = Rect.fromLTWH(other.x, other.y, other.width, other.height);
          if (r.inflate(4.0).contains(center)) {
            bounds = r;
          }
          break;
        case 'triangle':
        case 'right_triangle':
          final r = Rect.fromLTWH(other.x, other.y, other.width, other.height);
          if (r.inflate(2.0).contains(center)) {
            bounds = r;
          }
          break;
      }
      if (bounds != null) return bounds;
    }
    return null;
  }

  Rect? _paintFittedText(
    Canvas canvas,
    String rawText,
    Offset center, {
    required Color color,
    required double maxWidth,
    required double maxHeight,
    double preferredFontSize = 12,
    double minFontSize = 6.0,
    int maxLines = 2,
    FontWeight fontWeight = FontWeight.w600,
  }) {
    final fitted = CollisionResolver.fitText(
      rawText,
      color: color,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      preferredFontSize: preferredFontSize,
      minFontSize: minFontSize,
      maxLines: maxLines,
      fontWeight: fontWeight,
    );
    if (fitted == null) return null;

    final origin = Offset(
      center.dx - fitted.size.width / 2,
      center.dy - fitted.size.height / 2,
    );
    fitted.painter.paint(canvas, origin);
    return Rect.fromLTWH(origin.dx, origin.dy, fitted.size.width, fitted.size.height);
  }

  void _paintPillLabel(
    Canvas canvas,
    String rawText,
    Offset center, {
    required Color bgColor,
    required Color textColor,
    required Color borderColor,
    double fontSize = 11,
    required CollisionResolver resolver,
  }) {
    final text = MathTextSanitizer.sanitize(rawText);
    if (text.isEmpty) return;

    const padH = 10.0;
    const padV = 4.0;
    final maxAllowedTextW = math.max(40.0, scene.width - padH * 2 - 16.0);

    final fitted = CollisionResolver.fitText(
      text,
      color: textColor,
      maxWidth: maxAllowedTextW,
      maxHeight: 36.0,
      preferredFontSize: fontSize,
      minFontSize: 7.5,
      maxLines: 2,
      fontWeight: FontWeight.w700,
    );
    if (fitted == null) return;

    final pillW = fitted.size.width + padH * 2;
    final pillH = fitted.size.height + padV * 2;
    final rect = resolver.resolveAndRegister(
      center,
      Size(pillW, pillH),
      padding: 2.5,
    );

    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(999));
    canvas.drawRRect(rrect, Paint()..color = bgColor);
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    fitted.painter.paint(
      canvas,
      Offset(
        rect.center.dx - fitted.size.width / 2,
        rect.center.dy - fitted.size.height / 2,
      ),
    );
  }

  Color _contrastText(Color bg) {
    // Si el fondo es muy translúcido (ej. figura geométrica rellena al 16%),
    // el lienzo subyacente es claro -> usar texto oscuro de alto contraste.
    if (bg.a < 0.45) return const Color(0xFF0F172A);
    return bg.computeLuminance() > 0.55
        ? const Color(0xFF0F172A)
        : Colors.white;
  }

  @override
  bool shouldRepaint(covariant CanvasScenePainter oldDelegate) {
    return oldDelegate.scene != scene ||
        oldDelegate.animationPhase != animationPhase ||
        oldDelegate.entryProgress != entryProgress ||
        oldDelegate.resultBounceProgress != resultBounceProgress ||
        oldDelegate.isFinalScene != isFinalScene;
  }
}
