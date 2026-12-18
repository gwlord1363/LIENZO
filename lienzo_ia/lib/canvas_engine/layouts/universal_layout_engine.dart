import 'dart:math' as math;
import 'dart:ui';
import '../library/reusable_chart_toolkit.dart';
import '../models/ai_response_model.dart';
import '../services/user_avatar_preference_service.dart';
import '../utils/math_text_sanitizer.dart';

/// Motor Determinístico Universal de 6 Familias de Layouts (Auto-Anclados).
///
/// En lugar de que la IA adivine coordenadas píxel por píxel, recibe
/// descripciones semánticas por materia (Geometría, Cuantitativo/Álgebra,
/// Lógica/Conjuntos, Cinemática/Líneas de Tiempo, Mapas Conceptuales o
/// Grilla 12×8) y calcula geométricamente cada figura, vértice, ángulo,
/// flecha y etiqueta sin desalineaciones ni solapamientos.
class UniversalLayoutEngine {
  UniversalLayoutEngine._();

  static const Set<String> supportedFamilies = {
    'geometry_scene',
    'quantitative_scene',
    'logic_set_scene',
    'track_timeline_scene',
    'conceptual_scene',
    'free_grid_scene',
    'radial_mindmap',
    'cycle_diagram',
    'funnel_pyramid',
    'chart_tool',
  };

  static const List<Color> _palette = [
    Color(0xFF2563EB), // Blue
    Color(0xFF10B981), // Emerald
    Color(0xFFF59E0B), // Amber
    Color(0xFF7C3AED), // Violet
    Color(0xFFEF4444), // Red
    Color(0xFF06B6D4), // Cyan
    Color(0xFFEC4899), // Pink
  ];

  static bool isUniversalFamily(String type) =>
      supportedFamilies.contains(type.trim().toLowerCase());

  /// Expande cualquiera de las familias universales en una lista ordenada de [CanvasElement].
  /// Cuando `hasChar == true`, reserva automáticamente una franja inferior limpia
  /// para el personaje + globo de diálogo y coloca el `resultBadge` al pie final,
  /// garantizando CERO solapamientos con tablas, diagramas o ejes.
  static List<CanvasElement> expand(
    Map<String, dynamic> raw, {
    required double canvasWidth,
    required double canvasHeight,
  }) {
    final type = (raw['type'] ?? raw['layout'] ?? '').toString().trim().toLowerCase();
    if (type == 'chart_tool') {
      return ReusableChartToolkit.expandVectorChartTool(
        raw,
        canvasWidth: canvasWidth,
        canvasHeight: canvasHeight,
      );
    }

    final hasChar = raw['hasChar'] == true;
    final deferredResultBadge = hasChar ? _str(raw['resultBadge']) : null;
    final effectiveRaw = hasChar
        ? (Map<String, dynamic>.from(raw)..remove('resultBadge'))
        : raw;
    final charBandH = canvasHeight >= 320 ? 88.0 : 62.0;
    final resBandH = deferredResultBadge != null ? 50.0 : 10.0;
    final effectiveH = hasChar
        ? math.max(120.0, canvasHeight - charBandH - resBandH)
        : canvasHeight;

    List<CanvasElement> elements;
    switch (type) {
      case 'geometry_scene':
        elements = _expandGeometryScene(effectiveRaw, canvasWidth, effectiveH);
        break;
      case 'quantitative_scene':
        elements = _expandQuantitativeScene(effectiveRaw, canvasWidth, effectiveH);
        break;
      case 'logic_set_scene':
        elements = _expandLogicSetScene(effectiveRaw, canvasWidth, effectiveH);
        break;
      case 'track_timeline_scene':
        elements = _expandTrackTimelineScene(effectiveRaw, canvasWidth, effectiveH);
        break;
      case 'conceptual_scene':
        elements = _expandConceptualScene(effectiveRaw, canvasWidth, effectiveH);
        break;
      case 'free_grid_scene':
        elements = _expandFreeGridScene(effectiveRaw, canvasWidth, effectiveH);
        break;
      case 'radial_mindmap':
        elements = _expandRadialMindmap(effectiveRaw, canvasWidth, effectiveH);
        break;
      case 'cycle_diagram':
        elements = _expandCycleDiagram(effectiveRaw, canvasWidth, effectiveH);
        break;
      case 'funnel_pyramid':
        elements = _expandFunnelPyramid(effectiveRaw, canvasWidth, effectiveH);
        break;
      default:
        return const [];
    }

    if (deferredResultBadge != null) {
      final out = List<CanvasElement>.from(elements);
      out.add(
        CanvasElement(
          id: 'common_result_badge',
          type: 'badge',
          x: canvasWidth / 2,
          y: canvasHeight - 18,
          color: const Color(0xFF10B981),
          label: deferredResultBadge,
          fontSize: 12.0,
          highlighted: true,
          isResultBadge: true,
        ),
      );
      return out;
    }

    return elements;
  }

  // ===========================================================================
  // FAMILIA A: GEOMETRÍA Y ESPACIO (`geometry_scene`)
  // ===========================================================================
  static List<CanvasElement> _expandGeometryScene(
    Map<String, dynamic> raw,
    double w,
    double h,
  ) {
    final out = <CanvasElement>[];
    final dataMap = raw['data'] is Map<String, dynamic>
        ? raw['data'] as Map<String, dynamic>
        : null;
    final shapesRaw = raw['shapes'] ??
        raw['draw'] ??
        raw['figures'] ??
        raw['primitives'] ??
        raw['items'] ??
        raw['objects'] ??
        dataMap?['shapes'] ??
        dataMap?['figures'];
    final shapes = <Map<String, dynamic>>[];

    if (shapesRaw is List) {
      for (final item in shapesRaw) {
        if (item is Map<String, dynamic>) shapes.add(item);
      }
    } else if (raw['shape'] is Map<String, dynamic>) {
      shapes.add(raw['shape'] as Map<String, dynamic>);
    } else if (raw['primitive'] != null) {
      shapes.add({
        ...raw,
        'type': raw['primitive'],
      });
    }

    // Red de seguridad anti-cuaderno-en-blanco: si la IA llamó `tool: "geometry"`
    // sin enviar `shapes`, construimos una figura geométrica coherente a partir
    // de las pistas disponibles (ej. `d = L` -> cuadrado con círculo inscrito).
    if (shapes.isEmpty) {
      final hint = '${raw['topBadge'] ?? ''} ${raw['resultBadge'] ?? ''} ${raw['label'] ?? ''}'
          .toLowerCase();
      if (hint.contains('triang') || hint.contains('90') || hint.contains('pitág') || hint.contains('pitag')) {
        shapes.add({
          'type': 'right_triangle',
          'color': '#4F46E5',
          'bottomLabel': 'a',
          'leftLabel': 'b',
          'hypotenuseLabel': 'c',
        });
      } else {
        shapes.add({
          'type': 'square',
          'color': '#2563EB',
          'bottomLabel': 'L',
          'leftLabel': 'L',
          'nested': [
            {
              'type': 'circle',
              'color': '#10B981',
              'label': 'd = L',
            },
          ],
        });
      }
    }

    final hasTopBadge = _str(raw['topBadge']) != null;
    final hasResultBadge = _str(raw['resultBadge']) != null;
    final topSafe = hasTopBadge ? 34.0 : 18.0;
    final bottomSafe = hasResultBadge ? 34.0 : 20.0;
    final usableH = math.max(90.0, h - topSafe - bottomSafe);
    final usableW = w - 44.0;

    if (shapes.isNotEmpty) {
      // Distribuir figuras raíz (excluyendo line_segment/angle_arc globales)
      final rootShapes = <Map<String, dynamic>>[];
      final auxShapes = <Map<String, dynamic>>[];
      for (final s in shapes) {
        final kind = _str(s['type'] ?? s['shape'] ?? s['primitive'])?.toLowerCase() ?? 'rect';
        if (kind == 'line_segment' || kind == 'angle_arc') {
          auxShapes.add(s);
        } else {
          rootShapes.add(s);
        }
      }

      final count = rootShapes.length;
      if (count > 0) {
        final gap = count > 1 ? 26.0 : 0.0;
        final slotW = (usableW - gap * (count - 1)) / count;

        for (int i = 0; i < count; i++) {
          final slotLeft = 22.0 + i * (slotW + gap);
          final slotRect = Rect.fromLTWH(slotLeft, topSafe, slotW, usableH);
          _emitGeometryPrimitive(
            rootShapes[i],
            slotRect,
            out,
            index: i,
            isNested: false,
            canvasWidth: w,
            canvasHeight: h,
          );
        }
      }

      // Segmentos y arcos angulares independientes
      for (int i = 0; i < auxShapes.length; i++) {
        _emitAuxGeometry(auxShapes[i], out, w, h, index: i);
      }
    }

    _appendCommonBadges(raw, out, w, h);
    return out;
  }

  static void _emitGeometryPrimitive(
    Map<String, dynamic> spec,
    Rect slot,
    List<CanvasElement> out, {
    required int index,
    required bool isNested,
    required double canvasWidth,
    required double canvasHeight,
  }) {
    final rawKind = (_str(spec['type'] ?? spec['shape'] ?? spec['primitive']) ?? 'rect')
        .toLowerCase();
    final kind = switch (rawKind) {
      'cuadrado' => 'square',
      'rectangulo' || 'rectángulo' => 'rect',
      'circulo' || 'círculo' || 'circulo_inscrito' || 'inscribed_circle' => 'circle',
      'triangulo' || 'triángulo' => 'triangle',
      'triangulo_rectangulo' || 'triángulo_rectángulo' => 'right_triangle',
      'poligono' || 'polígono' => 'regular_polygon',
      _ => rawKind,
    };
    final color = parseHexColor(
      spec['color'],
      isNested ? const Color(0xFF10B981) : _palette[index % _palette.length],
    );
    final strokeColor = spec['strokeColor'] != null
        ? parseHexColor(spec['strokeColor'], const Color(0xFF1E293B))
        : color;
    final shadedRegion = _str(spec['shadedRegion']);
    final highlighted = spec['highlighted'] == true;

    final nestedList = _extractNestedList(spec['nested']);
    final hasNested = nestedList.isNotEmpty;

    final topLabel = _str(spec['topLabel']);
    final bottomLabel = _str(spec['bottomLabel']);
    final leftLabel = _str(spec['leftLabel']);
    final rightLabel = _str(spec['rightLabel']);
    final hypotenuseLabel = _str(spec['hypotenuseLabel']);
    final diagonalLabel = _str(spec['diagonalLabel']);
    final radiusLabel = _str(spec['radiusLabel']);
    final diameterLabel = _str(spec['diameterLabel']);
    final centerLabel = _str(spec['centerLabel'] ?? spec['label']);

    // Reservar margen interno en el slot para etiquetas externas de cotas
    final padL = isNested ? 6.0 : (leftLabel != null ? 36.0 : 18.0);
    final padR = isNested ? 6.0 : (rightLabel != null ? 36.0 : 18.0);
    final padT = isNested ? 6.0 : (topLabel != null ? 20.0 : 10.0);
    final padB = isNested ? 6.0 : (bottomLabel != null ? 22.0 : 12.0);

    final availW = math.max(36.0, slot.width - padL - padR);
    final availH = math.max(36.0, slot.height - padT - padB);
    final center = Offset(
      slot.left + padL + availW / 2,
      slot.top + padT + availH / 2,
    );

    final aspect = _toDouble(spec['aspect'] ?? spec['ratio'], 0);
    final opacity = _toDouble(
      spec['opacity'],
      shadedRegion != null ? 0.28 : (isNested ? 0.22 : 0.16),
    ).clamp(0.08, 1.0);

    late Rect shapeBounds;

    switch (kind) {
      case 'circle':
        final r = math.min(availW, availH) * (isNested ? 0.48 : 0.46);
        shapeBounds = Rect.fromCircle(center: center, radius: r);
        out.add(
          CanvasElement(
            id: _str(spec['id']) ?? 'geo_circle_${isNested ? "n_" : ""}$index',
            type: 'circle',
            x: center.dx,
            y: center.dy,
            radius: r,
            color: color.withValues(alpha: opacity),
            strokeColor: strokeColor,
            strokeWidth: highlighted ? 2.8 : 2.2,
            highlighted: highlighted,
            label: hasNested ? null : centerLabel,
            fontSize: isNested ? 10.5 : 12.0,
            meta: {
              'shadedRegion': ?shadedRegion,
              'geoStroke': true,
            },
          ),
        );

        // Si hay figura anidada, desplazar etiqueta del contenedor al borde libre superior
        if (hasNested && centerLabel != null) {
          out.add(
            CanvasElement(
              type: 'badge',
              x: center.dx,
              y: math.max(14.0, shapeBounds.top - 10.0),
              color: strokeColor,
              label: centerLabel,
              fontSize: 10.5,
            ),
          );
        }

        if (radiusLabel != null) {
          // Radio del centro hacia borde derecho-superior (30°) para limpieza visual
          final angle = -math.pi / 6;
          final rx = center.dx + r * math.cos(angle);
          final ry = center.dy + r * math.sin(angle);
          out.add(
            CanvasElement(
              type: 'line',
              x: center.dx,
              y: center.dy,
              x2: rx,
              y2: ry,
              color: const Color(0xFFEF4444),
              strokeWidth: 2.2,
              label: radiusLabel,
            ),
          );
          out.add(
            CanvasElement(
              type: 'badge',
              x: (center.dx + rx) / 2 + 8,
              y: (center.dy + ry) / 2 - 12,
              color: const Color(0xFFEF4444),
              label: radiusLabel,
              fontSize: 10.5,
            ),
          );
        }

        if (diameterLabel != null) {
          out.add(
            CanvasElement(
              type: 'dashed_line',
              x: center.dx - r,
              y: center.dy,
              x2: center.dx + r,
              y2: center.dy,
              color: const Color(0xFF475569),
              strokeWidth: 1.8,
            ),
          );
          out.add(
            CanvasElement(
              type: 'badge',
              x: center.dx,
              y: center.dy + 14,
              color: const Color(0xFF334155),
              label: diameterLabel,
              fontSize: 10.5,
            ),
          );
        }

        // Anidación dentro del círculo (cuadrado/triángulo/círculo inscrito)
        if (hasNested) {
          final inscribedSide = r * math.sqrt2 * 0.96;
          final innerSlot = Rect.fromCenter(
            center: center,
            width: inscribedSide,
            height: inscribedSide,
          );
          for (int n = 0; n < nestedList.length; n++) {
            _emitGeometryPrimitive(
              nestedList[n],
              innerSlot,
              out,
              index: index * 10 + n + 1,
              isNested: true,
              canvasWidth: canvasWidth,
              canvasHeight: canvasHeight,
            );
          }
        }
        break;

      case 'right_triangle':
        final triW = aspect > 0
            ? math.min(availW, availH * aspect)
            : math.min(availW * 0.88, availH * 1.25);
        final triH = aspect > 0
            ? math.min(availH, triW / aspect)
            : math.min(availH * 0.88, triW * 0.82);
        shapeBounds = Rect.fromCenter(center: center, width: triW, height: triH);
        final corner = (_str(spec['rightAngleCorner'] ?? spec['orientation']) ?? 'bl')
            .toLowerCase();

        out.add(
          CanvasElement(
            id: _str(spec['id']) ?? 'geo_rtri_$index',
            type: 'right_triangle',
            x: shapeBounds.left,
            y: shapeBounds.top,
            width: shapeBounds.width,
            height: shapeBounds.height,
            color: color.withValues(alpha: opacity),
            strokeColor: strokeColor,
            strokeWidth: highlighted ? 2.8 : 2.3,
            highlighted: highlighted,
            label: hasNested ? null : centerLabel,
            fontSize: 11.5,
            meta: {
              'corner': corner,
              'shadedRegion': ?shadedRegion,
              if (spec['angles'] is Map) 'angles': spec['angles'],
            },
          ),
        );

        // Etiqueta de hipotenusa auto-anclada al punto medio exterior de la hipotenusa
        if (hypotenuseLabel != null) {
          final isRightCornerOnLeft = corner == 'bl' || corner == 'tl';
          final hx = isRightCornerOnLeft
              ? shapeBounds.center.dx + shapeBounds.width * 0.16
              : shapeBounds.center.dx - shapeBounds.width * 0.16;
          final hy = (corner == 'bl' || corner == 'br')
              ? shapeBounds.center.dy - shapeBounds.height * 0.16
              : shapeBounds.center.dy + shapeBounds.height * 0.16;
          out.add(
            CanvasElement(
              type: 'badge',
              x: hx,
              y: hy,
              color: const Color(0xFF4F46E5),
              label: hypotenuseLabel,
              fontSize: 11,
            ),
          );
        }

        if (hasNested && centerLabel != null) {
          out.add(
            CanvasElement(
              type: 'badge',
              x: shapeBounds.center.dx,
              y: math.max(14.0, shapeBounds.top - 12),
              color: strokeColor,
              label: centerLabel,
              fontSize: 10.5,
            ),
          );
        }
        break;

      case 'triangle':
        final triW = math.min(availW * 0.88, availH * 1.25);
        final triH = math.min(availH * 0.88, triW * 0.86);
        shapeBounds = Rect.fromCenter(center: center, width: triW, height: triH);
        out.add(
          CanvasElement(
            id: _str(spec['id']) ?? 'geo_tri_$index',
            type: 'triangle',
            x: shapeBounds.left,
            y: shapeBounds.top,
            width: shapeBounds.width,
            height: shapeBounds.height,
            color: color.withValues(alpha: opacity),
            strokeColor: strokeColor,
            strokeWidth: highlighted ? 2.8 : 2.3,
            highlighted: highlighted,
            label: hasNested ? null : centerLabel,
            fontSize: 11.5,
            meta: {
              'shadedRegion': ?shadedRegion,
            },
          ),
        );

        final heightLabel = _str(spec['heightLabel']);
        if (heightLabel != null) {
          out.add(
            CanvasElement(
              type: 'dashed_line',
              x: shapeBounds.center.dx,
              y: shapeBounds.top,
              x2: shapeBounds.center.dx,
              y2: shapeBounds.bottom,
              color: const Color(0xFFEF4444),
              strokeWidth: 1.8,
            ),
          );
          out.add(
            CanvasElement(
              type: 'badge',
              x: shapeBounds.center.dx + 18,
              y: shapeBounds.center.dy + 6,
              color: const Color(0xFFEF4444),
              label: heightLabel,
              fontSize: 10.5,
            ),
          );
        }
        break;

      case 'regular_polygon':
        final sides = _toInt(spec['sides'], 6).clamp(3, 12);
        final r = math.min(availW, availH) * 0.45;
        shapeBounds = Rect.fromCircle(center: center, radius: r);
        out.add(
          CanvasElement(
            id: _str(spec['id']) ?? 'geo_poly_$index',
            type: 'regular_polygon',
            x: center.dx,
            y: center.dy,
            radius: r,
            color: color.withValues(alpha: opacity),
            strokeColor: strokeColor,
            strokeWidth: highlighted ? 2.8 : 2.2,
            highlighted: highlighted,
            label: hasNested ? null : centerLabel,
            fontSize: 11.5,
            meta: {
              'sides': sides,
              'shadedRegion': ?shadedRegion,
            },
          ),
        );

        final sideLabel = _str(spec['sideLabel']);
        if (sideLabel != null) {
          out.add(
            CanvasElement(
              type: 'badge',
              x: center.dx,
              y: math.min(canvasHeight - 12, shapeBounds.bottom + 12),
              color: strokeColor,
              label: sideLabel,
              fontSize: 10.5,
            ),
          );
        }

        final apothemLabel = _str(spec['apothemLabel']);
        if (apothemLabel != null) {
          final apothemY = center.dy + r * math.cos(math.pi / sides);
          out.add(
            CanvasElement(
              type: 'dashed_line',
              x: center.dx,
              y: center.dy,
              x2: center.dx,
              y2: apothemY,
              color: const Color(0xFFEF4444),
              strokeWidth: 1.8,
            ),
          );
          out.add(
            CanvasElement(
              type: 'badge',
              x: center.dx + 22,
              y: (center.dy + apothemY) / 2,
              color: const Color(0xFFEF4444),
              label: apothemLabel,
              fontSize: 10,
            ),
          );
        }
        break;

      case 'rect':
      case 'square':
      default:
        final isSquare = kind == 'square' || spec['isSquare'] == true;
        final rw = isSquare
            ? math.min(availW, availH) * (isNested ? 0.96 : 0.86)
            : (aspect > 0
                ? math.min(availW * 0.9, availH * aspect)
                : math.min(availW * 0.88, availH * 1.45));
        final rh = isSquare
            ? rw
            : (aspect > 0
                ? math.min(availH * 0.88, rw / aspect)
                : math.min(availH * 0.84, rw * 0.68));
        shapeBounds = Rect.fromCenter(center: center, width: rw, height: rh);

        out.add(
          CanvasElement(
            id: _str(spec['id']) ?? 'geo_rect_${isNested ? "n_" : ""}$index',
            type: 'rect',
            x: shapeBounds.left,
            y: shapeBounds.top,
            width: shapeBounds.width,
            height: shapeBounds.height,
            color: color.withValues(alpha: opacity),
            strokeColor: strokeColor,
            strokeWidth: highlighted ? 2.8 : 2.2,
            highlighted: highlighted,
            label: hasNested ? null : centerLabel,
            fontSize: isNested ? 10.5 : 12.0,
            meta: {
              'shadedRegion': ?shadedRegion,
              'sharpCorners': true,
            },
          ),
        );

        // Si tiene figura anidada, mover etiqueta del contenedor a borde libre
        if (hasNested && centerLabel != null) {
          final preferTop = topLabel == null;
          out.add(
            CanvasElement(
              type: 'badge',
              x: shapeBounds.center.dx,
              y: preferTop
                  ? math.max(14.0, shapeBounds.top - 11.0)
                  : math.min(canvasHeight - 12.0, shapeBounds.bottom + 12.0),
              color: strokeColor,
              label: centerLabel,
              fontSize: 10.5,
            ),
          );
        }

        if (diagonalLabel != null) {
          out.add(
            CanvasElement(
              type: 'dashed_line',
              x: shapeBounds.left,
              y: shapeBounds.bottom,
              x2: shapeBounds.right,
              y2: shapeBounds.top,
              color: const Color(0xFFEF4444),
              strokeWidth: 2.2,
            ),
          );
          out.add(
            CanvasElement(
              type: 'badge',
              x: shapeBounds.center.dx,
              y: shapeBounds.center.dy - 10,
              color: const Color(0xFFEF4444),
              label: diagonalLabel,
              fontSize: 10.5,
            ),
          );
        }

        if (hasNested) {
          final inset = math.min(shapeBounds.width, shapeBounds.height) * 0.04;
          final innerSlot = shapeBounds.deflate(inset);
          for (int n = 0; n < nestedList.length; n++) {
            _emitGeometryPrimitive(
              nestedList[n],
              innerSlot,
              out,
              index: index * 10 + n + 1,
              isNested: true,
              canvasWidth: canvasWidth,
              canvasHeight: canvasHeight,
            );
          }
        }
        break;
    }

    // Etiquetas auto-ancladas a los 4 lados reales del bounding box de la figura
    if (topLabel != null) {
      out.add(
        CanvasElement(
          type: 'text',
          x: shapeBounds.center.dx,
          y: math.max(12.0, shapeBounds.top - 12.0),
          color: const Color(0xFF1E293B),
          label: topLabel,
          fontSize: 11.5,
          highlighted: true,
        ),
      );
    }
    if (bottomLabel != null) {
      out.add(
        CanvasElement(
          type: 'text',
          x: shapeBounds.center.dx,
          y: math.min(canvasHeight - 10.0, shapeBounds.bottom + 13.0),
          color: const Color(0xFF1E293B),
          label: bottomLabel,
          fontSize: 11.5,
          highlighted: true,
        ),
      );
    }
    if (leftLabel != null) {
      out.add(
        CanvasElement(
          type: 'text',
          x: math.max(24.0, shapeBounds.left - 22.0),
          y: shapeBounds.center.dy,
          color: const Color(0xFF1E293B),
          label: leftLabel,
          fontSize: 11.5,
          highlighted: true,
        ),
      );
    }
    if (rightLabel != null) {
      out.add(
        CanvasElement(
          type: 'text',
          x: math.min(canvasWidth - 24.0, shapeBounds.right + 22.0),
          y: shapeBounds.center.dy,
          color: const Color(0xFF1E293B),
          label: rightLabel,
          fontSize: 11.5,
          highlighted: true,
        ),
      );
    }
  }

  static void _emitAuxGeometry(
    Map<String, dynamic> spec,
    List<CanvasElement> out,
    double w,
    double h, {
    required int index,
  }) {
    final kind = (_str(spec['type']) ?? 'line_segment').toLowerCase();
    final color = parseHexColor(spec['color'], const Color(0xFF4F46E5));

    if (kind == 'angle_arc') {
      final cx = _normCoord(spec['x'], w, 0.5);
      final cy = _normCoord(spec['y'], h, 0.55);
      final radius = _toDouble(spec['r'] ?? spec['radius'], 28.0).clamp(12.0, 70.0);
      final startDeg = _toDouble(spec['startAngle'], 0.0);
      final sweepDeg = _toDouble(spec['sweepAngle'], 60.0);
      out.add(
        CanvasElement(
          id: _str(spec['id']) ?? 'geo_angle_$index',
          type: 'angle_arc',
          x: cx,
          y: cy,
          radius: radius,
          color: color,
          strokeWidth: 2.2,
          label: _str(spec['label']),
          meta: {
            'startAngle': startDeg,
            'sweepAngle': sweepDeg,
            'isRightAngle': spec['isRightAngle'] == true || (sweepDeg.abs() - 90).abs() < 0.5,
          },
        ),
      );
      return;
    }

    // line_segment
    final x1 = _normCoord(spec['x1'] ?? spec['x'], w, 0.2);
    final y1 = _normCoord(spec['y1'] ?? spec['y'], h, 0.55);
    final x2 = _normCoord(spec['x2'], w, 0.8);
    final y2 = _normCoord(spec['y2'], h, 0.55);
    final dashed = spec['dashed'] == true;
    final label = _str(spec['label']);

    out.add(
      CanvasElement(
        id: _str(spec['id']) ?? 'geo_seg_$index',
        type: dashed ? 'dashed_line' : (spec['arrow'] == true ? 'arrow' : 'line'),
        x: x1,
        y: y1,
        x2: x2,
        y2: y2,
        color: color,
        strokeWidth: _toDouble(spec['strokeWidth'], 2.4),
        doubleHead: spec['doubleHead'] == true,
        label: label,
      ),
    );
    if (label != null && spec['arrow'] != true) {
      out.add(
        CanvasElement(
          type: 'badge',
          x: (x1 + x2) / 2,
          y: (y1 + y2) / 2 - 12,
          color: color,
          label: label,
          fontSize: 10.5,
        ),
      );
    }
  }

  // ===========================================================================
  // FAMILIA B: CANTIDADES, ÁLGEBRA Y ESTADÍSTICA (`quantitative_scene`)
  // ===========================================================================
  static List<CanvasElement> _expandQuantitativeScene(
    Map<String, dynamic> raw,
    double w,
    double h,
  ) {
    final mode = (_str(raw['mode'] ?? raw['subtype'] ?? raw['variant'] ?? raw['kind']) ??
            _inferQuantitativeMode(raw))
        .toLowerCase();
    final out = <CanvasElement>[];

    switch (mode) {
      case 'equation_balance':
      case 'balance':
        _emitEquationBalance(raw, out, w, h);
        break;
      case 'fraction_grid':
        _emitFractionGrid(raw, out, w, h);
        break;
      case 'pie_chart':
      case 'pie':
        _emitPieChart(raw, out, w, h);
        break;
      case 'matrix_table':
      case 'table':
      case 'decision_table':
        _emitMatrixTable(raw, out, w, h);
        break;
      case 'comparison_bars':
      case 'bars':
      default:
        _emitComparisonBars(raw, out, w, h);
        break;
    }

    _appendCommonBadges(raw, out, w, h);
    return out;
  }

  static String _inferQuantitativeMode(Map<String, dynamic> raw) {
    if (raw['leftPan'] != null || raw['rightPan'] != null || raw['leftLabel'] != null) {
      return 'equation_balance';
    }
    if (raw['slices'] is List) return 'pie_chart';
    if (raw['rows'] is List && (raw['headers'] is List || raw['cols'] is List)) {
      return 'matrix_table';
    }
    if (raw['filled'] != null || raw['totalCells'] != null || raw['gridRows'] != null) {
      return 'fraction_grid';
    }
    return 'comparison_bars';
  }

  static void _emitComparisonBars(
    Map<String, dynamic> raw,
    List<CanvasElement> out,
    double w,
    double h,
  ) {
    final barsRaw = (raw['bars'] ?? raw['items']) as List? ?? const [];
    final bars = barsRaw.whereType<Map<String, dynamic>>().toList();
    if (bars.isEmpty) return;

    final maxVal = bars
        .map((b) => _toDouble(b['value'], 10.0).abs())
        .fold<double>(1.0, math.max);

    final topSafe = _str(raw['topBadge']) != null ? 44.0 : 28.0;
    final bottomSafe = _str(raw['resultBadge']) != null ? 42.0 : 32.0;
    final transfersRaw = (raw['transfers'] ?? raw['arrows']) as List? ?? const [];
    final hasTransfers = transfersRaw.isNotEmpty;
    final barTop = topSafe + (hasTransfers ? 26.0 : 6.0);
    final barBottom = h - bottomSafe;
    final maxBarH = math.max(40.0, barBottom - barTop);

    final count = bars.length.clamp(1, 7);
    final marginX = 28.0;
    final gap = count > 4 ? 14.0 : 24.0;
    final barW = math.min(68.0, ((w - marginX * 2) - gap * (count - 1)) / count);
    final totalUsedW = count * barW + (count - 1) * gap;
    final startX = (w - totalUsedW) / 2;

    // Línea base horizontal
    out.add(
      CanvasElement(
        type: 'line',
        x: math.max(16.0, startX - 14),
        y: barBottom,
        x2: math.min(w - 16.0, startX + totalUsedW + 14),
        y2: barBottom,
        color: const Color(0xFF94A3B8),
        strokeWidth: 1.8,
      ),
    );

    final barCentersX = <double>[];
    final barTopsY = <double>[];

    for (int i = 0; i < count; i++) {
      final b = bars[i];
      final val = _toDouble(b['value'], 10.0).clamp(0.0, double.infinity);
      final ratio = (val / maxVal).clamp(0.12, 1.0);
      final bh = maxBarH * ratio;
      final bx = startX + i * (barW + gap);
      final by = barBottom - bh;
      final highlighted = b['highlighted'] == true;
      final color = parseHexColor(
        b['color'],
        highlighted ? const Color(0xFF10B981) : _palette[i % _palette.length],
      );
      final valLabel = _str(b['valueLabel']) ??
          (val == val.roundToDouble() ? '${val.round()}' : val.toStringAsFixed(1));
      final nameLabel = _str(b['label']) ?? 'Item ${i + 1}';

      barCentersX.add(bx + barW / 2);
      barTopsY.add(by);

      out.add(
        CanvasElement(
          id: _str(b['id']) ?? 'bar_$i',
          type: 'rect',
          x: bx,
          y: by,
          width: barW,
          height: bh,
          color: color,
          strokeColor: highlighted ? const Color(0xFF065F46) : null,
          highlighted: highlighted,
          label: valLabel,
          fontSize: 12.0,
        ),
      );

      out.add(
        CanvasElement(
          type: 'text',
          x: bx + barW / 2,
          y: barBottom + 13,
          color: const Color(0xFF334155),
          label: nameLabel,
          fontSize: 11.0,
          highlighted: highlighted,
        ),
      );
    }

    // Flechas curvas de transferencia (+X / -X) entre barras
    for (int t = 0; t < transfersRaw.length; t++) {
      final tr = transfersRaw[t];
      if (tr is! Map<String, dynamic>) continue;
      final fromIdx = _resolveBarIndex(tr['from'], bars, 0);
      final toIdx = _resolveBarIndex(tr['to'], bars, math.min(1, count - 1));
      if (fromIdx < 0 || toIdx < 0 || fromIdx >= count || toIdx >= count) continue;

      final x1 = barCentersX[fromIdx];
      final y1 = barTopsY[fromIdx] - 4;
      final x2 = barCentersX[toIdx];
      final y2 = barTopsY[toIdx] - 4;
      final arcLift = 26.0 + t * 12.0;
      final ctrlY = math.max(20.0, math.min(y1, y2) - arcLift);

      out.add(
        CanvasElement(
          id: 'transfer_$t',
          type: 'curved_arrow',
          x: x1,
          y: y1,
          x2: x2,
          y2: y2,
          color: parseHexColor(tr['color'], const Color(0xFFEF4444)),
          strokeWidth: 2.3,
          label: _str(tr['label']),
          animated: true,
          meta: {
            'ctrlX': (x1 + x2) / 2,
            'ctrlY': ctrlY,
          },
        ),
      );
    }
  }

  static int _resolveBarIndex(dynamic ref, List<Map<String, dynamic>> bars, int fallback) {
    if (ref is int) return ref;
    if (ref is num) return ref.toInt();
    if (ref is String) {
      final asInt = int.tryParse(ref);
      if (asInt != null) return asInt;
      final lower = ref.toLowerCase().trim();
      for (int i = 0; i < bars.length; i++) {
        if ((bars[i]['label'] ?? '').toString().toLowerCase().trim() == lower ||
            (bars[i]['id'] ?? '').toString().toLowerCase().trim() == lower) {
          return i;
        }
      }
    }
    return fallback;
  }

  static void _emitEquationBalance(
    Map<String, dynamic> raw,
    List<CanvasElement> out,
    double w,
    double h,
  ) {
    final leftLabel = _str(raw['leftLabel'] ?? raw['leftPan']) ?? '2x + 4';
    final rightLabel = _str(raw['rightLabel'] ?? raw['rightPan']) ?? '14';
    final operatorSymbol = _str(raw['operator'] ?? raw['symbol']) ?? '=';
    final tiltStr = (_str(raw['tilt']) ?? 'balanced').toLowerCase();
    double tiltDeg = 0.0;
    if (tiltStr == 'left') tiltDeg = -8.5;
    if (tiltStr == 'right') tiltDeg = 8.5;
    if (raw['tilt'] is num) tiltDeg = (raw['tilt'] as num).toDouble().clamp(-14.0, 14.0);

    final leftItems = _stringList(raw['leftItems']);
    final rightItems = _stringList(raw['rightItems']);
    final opLabel = _str(raw['operationLabel'] ?? raw['operation']);

    out.add(
      CanvasElement(
        id: 'eq_balance',
        type: 'balance_scale',
        x: w * 0.12,
        y: h * 0.18,
        width: w * 0.76,
        height: h * 0.68,
        color: parseHexColor(raw['color'], const Color(0xFF4F46E5)),
        meta: {
          'leftLabel': leftLabel,
          'rightLabel': rightLabel,
          'leftItems': leftItems,
          'rightItems': rightItems,
          'operator': operatorSymbol,
          'tiltDeg': tiltDeg,
          'leftColor': parseHexColor(raw['leftColor'], const Color(0xFF2563EB)).toARGB32(),
          'rightColor': parseHexColor(raw['rightColor'], const Color(0xFF10B981)).toARGB32(),
        },
      ),
    );

    if (opLabel != null) {
      out.add(
        CanvasElement(
          type: 'badge',
          x: w / 2,
          y: h - 22,
          color: const Color(0xFFF59E0B),
          label: opLabel,
          fontSize: 11,
        ),
      );
    }
  }

  static void _emitFractionGrid(
    Map<String, dynamic> raw,
    List<CanvasElement> out,
    double w,
    double h,
  ) {
    final rows = _toInt(raw['gridRows'] ?? raw['rows'], 2).clamp(1, 10);
    final cols = _toInt(raw['gridCols'] ?? raw['cols'], 5).clamp(1, 10);
    final total = rows * cols;
    final filled = _toInt(raw['filled'] ?? raw['filledCells'], (total * 0.4).round())
        .clamp(0, total);
    final fillColor = parseHexColor(raw['color'], const Color(0xFF2563EB));
    final emptyColor = parseHexColor(raw['emptyColor'], const Color(0xFFE2E8F0));
    final fractionLabel = _str(raw['fractionLabel'] ?? raw['label']) ??
        '$filled/$total (${((filled / total) * 100).round()}%)';

    final gridW = math.min(w * 0.64, cols * 36.0);
    final gridH = math.min(h * 0.56, rows * 32.0);
    final gx = (w - gridW) / 2;
    final gy = (h - gridH) / 2 + 4;

    out.add(
      CanvasElement(
        id: 'fraction_grid',
        type: 'fraction_grid',
        x: gx,
        y: gy,
        width: gridW,
        height: gridH,
        color: fillColor,
        strokeColor: emptyColor,
        label: fractionLabel,
        meta: {
          'rows': rows,
          'cols': cols,
          'filled': filled,
          if (raw['groups'] is List) 'groups': raw['groups'],
        },
      ),
    );

    out.add(
      CanvasElement(
        type: 'bracket',
        x: gx,
        x2: gx + gridW,
        y: gy + gridH + 14,
        height: 1,
        color: fillColor,
        label: fractionLabel,
      ),
    );
  }

  static void _emitPieChart(
    Map<String, dynamic> raw,
    List<CanvasElement> out,
    double w,
    double h,
  ) {
    final slicesRaw = (raw['slices'] ?? raw['items']) as List? ?? const [];
    final slices = <Map<String, dynamic>>[];
    int idx = 0;
    for (final s in slicesRaw) {
      if (s is Map<String, dynamic>) {
        slices.add({
          'label': MathTextSanitizer.sanitize((s['label'] ?? 'Parte ${idx + 1}').toString()),
          'value': _toDouble(s['value'], 25.0).clamp(0.1, double.infinity),
          'color': parseHexColor(s['color'], _palette[idx % _palette.length]).toARGB32(),
          'highlighted': s['highlighted'] == true,
        });
        idx++;
      }
    }
    if (slices.isEmpty) return;

    final radius = math.min(w * 0.22, h * 0.34);
    final centerX = w * 0.32;
    final centerY = h * 0.54;

    out.add(
      CanvasElement(
        id: 'pie_chart',
        type: 'pie_chart',
        x: centerX,
        y: centerY,
        radius: radius,
        width: w * 0.44,
        height: h * 0.72,
        color: const Color(0xFF2563EB),
        meta: {
          'slices': slices,
          'legendX': w * 0.58,
          'legendWidth': w * 0.38,
        },
      ),
    );
  }

  static void _emitMatrixTable(
    Map<String, dynamic> raw,
    List<CanvasElement> out,
    double w,
    double h,
  ) {
    final headers = _stringList(raw['headers'] ?? raw['cols']);
    final rows = _stringList(raw['rows']);
    final rawCells = raw['cells'] is List ? raw['cells'] as List : const [];
    final cells = <List<String>>[];
    for (final row in rawCells) {
      if (row is List) {
        cells.add(row.map((e) => MathTextSanitizer.sanitize(e.toString())).toList());
      }
    }

    final topSafe = _str(raw['topBadge']) != null ? 36.0 : 18.0;
    final bottomSafe = _str(raw['resultBadge']) != null ? 34.0 : 16.0;
    final tableW = w - 32.0;
    final tableH = math.max(84.0, h - topSafe - bottomSafe);

    out.add(
      CanvasElement(
        id: 'matrix_table',
        type: 'matrix_table',
        x: 16.0,
        y: topSafe,
        width: tableW,
        height: tableH,
        color: parseHexColor(raw['color'], const Color(0xFF4F46E5)),
        meta: {
          'cornerLabel': _str(raw['cornerLabel']) ?? '',
          'headers': headers,
          'rows': rows,
          'cells': cells,
          'highlightRow': _toInt(raw['highlightRow'], -1),
          'highlightCol': _toInt(raw['highlightCol'], -1),
        },
      ),
    );
  }

  // ===========================================================================
  // FAMILIA C: CONJUNTOS Y ORDENAMIENTO LÓGICO (`logic_set_scene`)
  // ===========================================================================
  static List<CanvasElement> _expandLogicSetScene(
    Map<String, dynamic> raw,
    double w,
    double h,
  ) {
    final mode = (_str(raw['mode'] ?? raw['subtype'] ?? raw['variant'] ?? raw['kind']) ??
            _inferLogicMode(raw))
        .toLowerCase();
    final out = <CanvasElement>[];

    switch (mode) {
      case 'circular_table':
      case 'circle_seating':
        _emitCircularTable(raw, out, w, h);
        break;
      case 'venn_diagram':
      case 'venn':
        _emitVennDiagram(raw, out, w, h);
        break;
      case 'linear_sequence':
      case 'linear':
      default:
        _emitLinearSequence(raw, out, w, h);
        break;
    }

    _appendCommonBadges(raw, out, w, h);
    return out;
  }

  static String _inferLogicMode(Map<String, dynamic> raw) {
    if (raw['seats'] is List) return 'circular_table';
    if (raw['sets'] is List) return 'venn_diagram';
    return 'linear_sequence';
  }

  static void _emitCircularTable(
    Map<String, dynamic> raw,
    List<CanvasElement> out,
    double w,
    double h,
  ) {
    final seatsRaw = (raw['seats'] ?? raw['items']) as List? ?? const [];
    final seats = <Map<String, dynamic>>[];
    for (int i = 0; i < seatsRaw.length; i++) {
      final item = seatsRaw[i];
      if (item is Map<String, dynamic>) {
        seats.add(item);
      } else {
        seats.add({'label': item.toString()});
      }
    }
    if (seats.isEmpty) return;

    final n = seats.length.clamp(2, 10);
    final useCharacters =
        (_str(raw['style']) ?? '').toLowerCase() != 'circles' &&
        raw['asCharacters'] != false &&
        n <= 10;
    final cx = w / 2;
    final cy = h * 0.52;
    final tableR = math.min(w, h) * (useCharacters ? 0.21 : 0.23);
    final seatOrbitR = tableR + (useCharacters ? 34.0 : 28.0);
    final seatR = n > 6 ? 15.0 : 18.0;
    final charW = n > 6 ? 24.0 : 28.0;
    final charH = n > 6 ? 34.0 : 40.0;

    // Mesa central
    out.add(
      CanvasElement(
        id: 'circular_table_center',
        type: 'circle',
        x: cx,
        y: cy,
        radius: tableR,
        color: const Color(0xFFFEF3C7),
        strokeColor: const Color(0xFFD97706),
        strokeWidth: 2.4,
        label: _str(raw['tableLabel']) ?? 'Mesa',
        fontSize: 11,
      ),
    );

    final seatPositions = <Offset>[];
    for (int i = 0; i < n; i++) {
      // Inicia en 12 en punto (-π/2) en sentido horario
      final angle = -math.pi / 2 + (2 * math.pi * i) / n;
      final sx = cx + seatOrbitR * math.cos(angle);
      final sy = cy + seatOrbitR * math.sin(angle);
      seatPositions.add(Offset(sx, sy));

      final s = seats[i];
      final highlighted = s['highlighted'] == true;
      final label = _str(s['label'] ?? s['name']) ?? '${i + 1}';

      if (useCharacters) {
        final gender = _resolveCharacterGender(s, label: label, index: i);
        final hairStyle = _resolveCharacterHair(s, gender: gender, index: i);
        final color = parseHexColor(
          s['color'],
          highlighted
              ? const Color(0xFF10B981)
              : UserAvatarPreferenceService.variedColorForGender(gender, i),
        );
        final action = _str(s['action']) ?? (highlighted ? 'celebrate' : 'idle');

        out.add(
          CanvasElement(
            id: _str(s['id']) ?? 'seat_$i',
            type: 'character',
            x: sx - charW / 2,
            y: sy - charH / 2,
            width: charW,
            height: charH,
            color: color,
            role: _str(s['role']) ?? 'student',
            action: action,
            gender: gender,
            hairStyle: hairStyle,
            label: label,
            badge: _str(s['badge']),
            highlighted: highlighted,
            flipX: sx > cx + 8,
            meta: {
              'centerX': sx,
              'centerY': sy,
            },
          ),
        );
      } else {
        final color = parseHexColor(
          s['color'],
          highlighted ? const Color(0xFF10B981) : _palette[i % _palette.length],
        );
        out.add(
          CanvasElement(
            id: _str(s['id']) ?? 'seat_$i',
            type: 'circle',
            x: sx,
            y: sy,
            radius: seatR,
            color: color,
            strokeColor: highlighted ? const Color(0xFF0F172A) : const Color(0xFFFFFFFF),
            strokeWidth: highlighted ? 2.6 : 1.8,
            highlighted: highlighted,
            label: label,
            fontSize: 10.5,
          ),
        );
      }
    }

    // Flechas de relaciones ("frente a", "derecha de", etc.)
    final relationsRaw = (raw['relations'] ?? raw['arrows']) as List? ?? const [];
    for (int r = 0; r < relationsRaw.length; r++) {
      final rel = relationsRaw[r];
      if (rel is! Map<String, dynamic>) continue;
      final fromIdx = _resolveSeatIndex(rel['from'], seats, 0);
      final toIdx = _resolveSeatIndex(rel['to'], seats, (fromIdx + n ~/ 2) % n);
      if (fromIdx < 0 || toIdx < 0 || fromIdx >= n || toIdx >= n) continue;

      final p1 = seatPositions[fromIdx];
      final p2 = seatPositions[toIdx];
      final dir = p2 - p1;
      final dist = dir.distance;
      if (dist < 1) continue;
      final unit = dir / dist;
      final start = p1 + unit * (seatR + 2);
      final end = p2 - unit * (seatR + 2);
      final relType = (_str(rel['type']) ?? 'opposite').toLowerCase();
      final color = parseHexColor(rel['color'], const Color(0xFFEF4444));
      final label = _str(rel['label']);

      if (relType == 'adjacent' || relType == 'right' || relType == 'left') {
        final mid = Offset((start.dx + end.dx) / 2, (start.dy + end.dy) / 2);
        final outDir = mid - Offset(cx, cy);
        final normOut = outDir.distance > 1 ? outDir / outDir.distance : const Offset(0, -1);
        final ctrl = mid + normOut * 22.0;
        out.add(
          CanvasElement(
            id: 'seat_rel_$r',
            type: 'curved_arrow',
            x: start.dx,
            y: start.dy,
            x2: end.dx,
            y2: end.dy,
            color: color,
            strokeWidth: 2.2,
            label: label,
            meta: {'ctrlX': ctrl.dx, 'ctrlY': ctrl.dy},
          ),
        );
      } else {
        out.add(
          CanvasElement(
            id: 'seat_rel_$r',
            type: 'arrow',
            x: start.dx,
            y: start.dy,
            x2: end.dx,
            y2: end.dy,
            color: color,
            strokeWidth: 2.2,
            doubleHead: rel['doubleHead'] != false,
            label: label,
          ),
        );
      }
    }
  }

  static int _resolveSeatIndex(dynamic ref, List<Map<String, dynamic>> seats, int fallback) {
    if (ref is int) return ref;
    if (ref is num) return ref.toInt();
    if (ref is String) {
      final asInt = int.tryParse(ref);
      if (asInt != null) return asInt;
      final lower = ref.toLowerCase().trim();
      for (int i = 0; i < seats.length; i++) {
        final name = (seats[i]['label'] ?? seats[i]['name'] ?? '').toString().toLowerCase().trim();
        if (name == lower || (seats[i]['id'] ?? '').toString().toLowerCase().trim() == lower) {
          return i;
        }
      }
    }
    return fallback;
  }

  static void _emitLinearSequence(
    Map<String, dynamic> raw,
    List<CanvasElement> out,
    double w,
    double h,
  ) {
    final itemsRaw = raw['items'] as List?;
    final rawItems = <Map<String, dynamic>>[];
    if (itemsRaw != null) {
      for (final item in itemsRaw) {
        if (item is Map<String, dynamic>) {
          rawItems.add(Map<String, dynamic>.from(item));
        } else {
          rawItems.add({'label': item.toString()});
        }
      }
    } else {
      final count = _toInt(raw['count'], 7).clamp(2, 12);
      final hi = _toInt(raw['highlightIndex'], -1);
      for (int i = 0; i < count; i++) {
        rawItems.add({
          'label': i + 1 == hi ? (_str(raw['highlightLabel']) ?? '#${i + 1}') : null,
          'badge': '${i + 1}',
          'highlighted': i + 1 == hi,
        });
      }
    }

    if (rawItems.isEmpty) return;

    final style = (_str(raw['style']) ?? '').toLowerCase();
    final forceSlots = style == 'slots' ||
        style == 'boxes' ||
        raw['asCharacters'] == false ||
        _looksLikePureNumberSequence(rawItems);

    // Expande automáticamente grupos tipo "5 personas" / "3 alumnos" en
    // personajes reales individuales (hasta 12) para ilustrar con vida en
    // lugar de dibujar cajas de texto frías.
    final expandedItems = <Map<String, dynamic>>[];
    final indexRanges = <({int start, int end})>[];
    if (!forceSlots) {
      final groupRegex = RegExp(
        r'^(\d+)\s*(personas?|alumnos?|alumnas?|estudiantes?|postulantes?|niños?|niñas?|amigos?|amigas?|chicos?|chicas?|corredores?|atletas?|clientes?|participantes?|integrantes?|compañeros?|compañeras?)\b',
        caseSensitive: false,
      );
      int projectedTotal = 0;
      final groupCounts = <int>[];
      for (final item in rawItems) {
        final lbl = (_str(item['label']) ?? '').trim();
        final match = groupRegex.firstMatch(lbl);
        final groupN = match != null ? int.tryParse(match.group(1)!) : null;
        if (groupN != null && groupN >= 2 && groupN <= 10) {
          groupCounts.add(groupN);
          projectedTotal += groupN;
        } else {
          groupCounts.add(1);
          projectedTotal += 1;
        }
      }

      final canExpandGroups = projectedTotal <= 12;
      for (int i = 0; i < rawItems.length; i++) {
        final item = rawItems[i];
        final startIdx = expandedItems.length;
        final expandN = canExpandGroups ? groupCounts[i] : 1;
        if (expandN > 1) {
          for (int k = 0; k < expandN; k++) {
            expandedItems.add({
              'highlighted': item['highlighted'] == true,
              if (item['color'] != null) 'color': item['color'],
              if (item['role'] != null) 'role': item['role'],
              if (item['action'] != null) 'action': item['action'],
            });
          }
        } else {
          expandedItems.add(item);
        }
        indexRanges.add((start: startIdx, end: expandedItems.length - 1));
      }
    } else {
      for (int i = 0; i < rawItems.length; i++) {
        expandedItems.add(rawItems[i]);
        indexRanges.add((start: i, end: i));
      }
    }

    final count = expandedItems.length.clamp(2, 12);
    final useCharacters = !forceSlots && count <= 12;

    int remapFrom(int oldIdx) {
      if (indexRanges.isEmpty) return 0;
      final clamped = oldIdx.clamp(0, indexRanges.length - 1);
      return indexRanges[clamped].start.clamp(0, count - 1);
    }

    int remapTo(int oldIdx, int minStart) {
      if (indexRanges.isEmpty) return count - 1;
      final clamped = oldIdx.clamp(0, indexRanges.length - 1);
      return indexRanges[clamped].end.clamp(minStart, count - 1);
    }

    final topBrackets = (raw['topBrackets'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final bottomBrackets = (raw['bottomBrackets'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();

    final leftsX = <double>[];
    final rightsX = <double>[];

    if (useCharacters) {
      final marginX = count >= 9 ? 14.0 : 22.0;
      final gap = count >= 10
          ? 4.0
          : count >= 8
              ? 6.0
              : 10.0;
      final charW = math.min(
        42.0,
        ((w - marginX * 2) - gap * (count - 1)) / count,
      );
      final charH = (charW * 1.48).clamp(44.0, 62.0);
      final totalUsedW = count * charW + (count - 1) * gap;
      final startX = (w - totalUsedW) / 2;

      final hasTop = topBrackets.isNotEmpty;
      final hasBot = bottomBrackets.isNotEmpty;
      final charY = hasTop && hasBot
          ? h * 0.35
          : hasTop
              ? h * 0.42
              : hasBot
                  ? h * 0.28
                  : (h - charH) / 2;

      bool hasAnyVisibleName = false;
      for (int i = 0; i < count; i++) {
        final item = expandedItems[i];
        final cx = startX + i * (charW + gap);
        leftsX.add(cx);
        rightsX.add(cx + charW);

        final highlighted = item['highlighted'] == true;
        final rawLabel = _str(item['label']);
        final displayLabel = _cleanPersonRowLabel(rawLabel);
        if (displayLabel != null) hasAnyVisibleName = true;

        final gender = _resolveCharacterGender(
          item,
          label: displayLabel ?? rawLabel,
          index: i,
        );
        final hairStyle = _resolveCharacterHair(item, gender: gender, index: i);
        final color = parseHexColor(
          item['color'],
          highlighted
              ? const Color(0xFF2563EB)
              : UserAvatarPreferenceService.variedColorForGender(gender, i),
        );
        final action = _str(item['action']) ??
            (highlighted
                ? 'wave'
                : (i % 4 == 2 ? 'think' : 'idle'));
        final badge = _str(item['badge'] ?? item['sublabel']) ?? '${i + 1}';

        out.add(
          CanvasElement(
            id: _str(item['id']) ?? 'lin_$i',
            type: 'character',
            x: cx,
            y: charY,
            width: charW,
            height: charH,
            color: color,
            role: _str(item['role']) ?? 'student',
            action: action,
            gender: gender,
            hairStyle: hairStyle,
            label: displayLabel,
            badge: badge,
            highlighted: highlighted,
          ),
        );
      }

      for (final b in topBrackets) {
        final from = remapFrom(_toInt(b['from'], 0));
        final to = remapTo(_toInt(b['to'], indexRanges.length - 1), from);
        out.add(
          CanvasElement(
            type: 'bracket',
            x: leftsX[from],
            x2: rightsX[to],
            y: math.max(22.0, charY - 16),
            height: -1,
            color: parseHexColor(b['color'], const Color(0xFF2563EB)),
            label: _str(b['label']),
          ),
        );
      }

      for (final b in bottomBrackets) {
        final from = remapFrom(_toInt(b['from'], 0));
        final to = remapTo(_toInt(b['to'], indexRanges.length - 1), from);
        out.add(
          CanvasElement(
            type: 'bracket',
            x: leftsX[from],
            x2: rightsX[to],
            y: math.min(h - 22.0, charY + charH + (hasAnyVisibleName ? 22.0 : 12.0)),
            height: 1,
            color: parseHexColor(b['color'], const Color(0xFFD97706)),
            label: _str(b['label']),
          ),
        );
      }
    } else {
      final marginX = 20.0;
      final gap = count > 6 ? 6.0 : 10.0;
      final slotW = ((w - marginX * 2) - gap * (count - 1)) / count;
      final slotH = math.min(54.0, slotW * 0.92);
      final slotY = h * 0.42;

      for (int i = 0; i < count; i++) {
        final item = expandedItems[i];
        final sx = marginX + i * (slotW + gap);
        leftsX.add(sx);
        rightsX.add(sx + slotW);

        final highlighted = item['highlighted'] == true;
        final color = parseHexColor(
          item['color'],
          highlighted ? const Color(0xFF10B981) : const Color(0xFF4F46E5),
        );
        out.add(
          CanvasElement(
            id: _str(item['id']) ?? 'lin_$i',
            type: 'slot',
            x: sx,
            y: slotY,
            width: slotW,
            height: slotH,
            color: color,
            label: _str(item['label']) ?? '${i + 1}',
            sublabel: _str(item['sublabel'] ?? item['badge']) ?? '${i + 1}°',
            highlighted: highlighted,
            fontSize: count > 6 ? 10.5 : 12.0,
          ),
        );
      }

      for (final b in topBrackets) {
        final from = _toInt(b['from'], 0).clamp(0, count - 1);
        final to = _toInt(b['to'], count - 1).clamp(from, count - 1);
        out.add(
          CanvasElement(
            type: 'bracket',
            x: leftsX[from],
            x2: rightsX[to],
            y: slotY - 14,
            height: -1,
            color: parseHexColor(b['color'], const Color(0xFF2563EB)),
            label: _str(b['label']),
          ),
        );
      }

      for (final b in bottomBrackets) {
        final from = _toInt(b['from'], 0).clamp(0, count - 1);
        final to = _toInt(b['to'], count - 1).clamp(from, count - 1);
        out.add(
          CanvasElement(
            type: 'bracket',
            x: leftsX[from],
            x2: rightsX[to],
            y: slotY + slotH + 26,
            height: 1,
            color: parseHexColor(b['color'], const Color(0xFFD97706)),
            label: _str(b['label']),
          ),
        );
      }
    }

    final dirLabel = _str(raw['directionLabel']);
    if (dirLabel != null) {
      out.add(
        CanvasElement(
          type: 'arrow',
          x: 20.0,
          y: 22,
          x2: w - 20.0,
          y2: 22,
          color: const Color(0xFF64748B),
          strokeWidth: 1.6,
          label: dirLabel,
        ),
      );
    }
  }

  static void _emitVennDiagram(
    Map<String, dynamic> raw,
    List<CanvasElement> out,
    double w,
    double h,
  ) {
    final setsRaw = (raw['sets'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    if (setsRaw.length < 2) return;

    final isThree = setsRaw.length >= 3;
    final universe = _str(raw['universe'] ?? raw['universeLabel']);
    final outsideValue = _str(raw['outsideValue'] ?? raw['outside']);
    final intersections = raw['intersections'] is Map<String, dynamic>
        ? raw['intersections'] as Map<String, dynamic>
        : const <String, dynamic>{};

    // Marco del conjunto Universo (U)
    final uRect = Rect.fromLTWH(20, 26, w - 40, h - 42);
    out.add(
      CanvasElement(
        id: 'venn_universe',
        type: 'rect',
        x: uRect.left,
        y: uRect.top,
        width: uRect.width,
        height: uRect.height,
        color: const Color(0xFFF8FAFC),
        strokeColor: const Color(0xFF94A3B8),
        strokeWidth: 1.6,
      ),
    );
    if (universe != null) {
      out.add(
        CanvasElement(
          type: 'badge',
          x: uRect.left + 44,
          y: uRect.top + 12,
          color: const Color(0xFF334155),
          label: universe,
          fontSize: 10,
        ),
      );
    }
    if (outsideValue != null) {
      out.add(
        CanvasElement(
          type: 'badge',
          x: uRect.right - 34,
          y: uRect.bottom - 14,
          color: const Color(0xFF64748B),
          label: outsideValue,
          fontSize: 10.5,
        ),
      );
    }

    if (!isThree) {
      // 2 conjuntos simétricos con opacidad 0.82 y centros geométricos exactos
      final r = math.min(uRect.height * 0.40, uRect.width * 0.24);
      final sep = r * 1.12;
      final cy = uRect.center.dy + 6;
      final cA = Offset(uRect.center.dx - sep / 2, cy);
      final cB = Offset(uRect.center.dx + sep / 2, cy);

      final colA = parseHexColor(setsRaw[0]['color'], const Color(0xFF2563EB));
      final colB = parseHexColor(setsRaw[1]['color'], const Color(0xFF10B981));

      out.add(
        CanvasElement(
          id: 'venn_set_0',
          type: 'venn_circle',
          x: cA.dx,
          y: cA.dy,
          radius: r,
          color: colA,
          opacity: 0.82,
          strokeColor: colA,
          strokeWidth: 2.2,
        ),
      );
      out.add(
        CanvasElement(
          id: 'venn_set_1',
          type: 'venn_circle',
          x: cB.dx,
          y: cB.dy,
          radius: r,
          color: colB,
          opacity: 0.82,
          strokeColor: colB,
          strokeWidth: 2.2,
        ),
      );

      // Títulos de conjuntos arriba de cada círculo
      final nameA = _str(setsRaw[0]['label']) ?? 'A';
      final nameB = _str(setsRaw[1]['label']) ?? 'B';
      out.add(
        CanvasElement(
          type: 'badge',
          x: cA.dx - r * 0.25,
          y: cA.dy - r - 6,
          color: colA,
          label: nameA,
          fontSize: 10.5,
        ),
      );
      out.add(
        CanvasElement(
          type: 'badge',
          x: cB.dx + r * 0.25,
          y: cB.dy - r - 6,
          color: colB,
          label: nameB,
          fontSize: 10.5,
        ),
      );

      // Valores exactos en cada región geométrica
      final onlyA = _str(setsRaw[0]['onlyValue'] ?? setsRaw[0]['value']);
      final onlyB = _str(setsRaw[1]['onlyValue'] ?? setsRaw[1]['value']);
      final both = _str(intersections['ab'] ?? intersections['both'] ?? raw['intersection']);

      if (onlyA != null) {
        out.add(
          CanvasElement(
            type: 'text',
            x: cA.dx - r * 0.36,
            y: cy,
            color: const Color(0xFF0F172A),
            label: onlyA,
            fontSize: 14,
            highlighted: true,
          ),
        );
      }
      if (onlyB != null) {
        out.add(
          CanvasElement(
            type: 'text',
            x: cB.dx + r * 0.36,
            y: cy,
            color: const Color(0xFF0F172A),
            label: onlyB,
            fontSize: 14,
            highlighted: true,
          ),
        );
      }
      if (both != null) {
        out.add(
          CanvasElement(
            type: 'badge',
            x: uRect.center.dx,
            y: cy,
            color: const Color(0xFF4F46E5),
            label: both,
            fontSize: 12,
          ),
        );
      }
    } else {
      // 3 conjuntos simétricos en triángulo equilátero
      final r = math.min(uRect.height * 0.32, uRect.width * 0.19);
      final d = r * 0.62;
      final cx = uRect.center.dx;
      final cy = uRect.center.dy + 6;
      final cA = Offset(cx - d, cy - d * 0.55);
      final cB = Offset(cx + d, cy - d * 0.55);
      final cC = Offset(cx, cy + d * 0.95);

      final centers = [cA, cB, cC];
      final colors = [
        parseHexColor(setsRaw[0]['color'], const Color(0xFF2563EB)),
        parseHexColor(setsRaw[1]['color'], const Color(0xFF10B981)),
        parseHexColor(setsRaw[2]['color'], const Color(0xFFF59E0B)),
      ];

      for (int i = 0; i < 3; i++) {
        out.add(
          CanvasElement(
            id: 'venn_set_$i',
            type: 'venn_circle',
            x: centers[i].dx,
            y: centers[i].dy,
            radius: r,
            color: colors[i],
            opacity: 0.82,
            strokeColor: colors[i],
            strokeWidth: 2.0,
          ),
        );
      }

      // Etiquetas de los 3 conjuntos
      final labelOffsets = [
        Offset(cA.dx - r * 0.85, cA.dy - r * 0.55),
        Offset(cB.dx + r * 0.85, cB.dy - r * 0.55),
        Offset(cC.dx + r * 0.95, cC.dy + r * 0.55),
      ];
      for (int i = 0; i < 3; i++) {
        final name = _str(setsRaw[i]['label']) ?? String.fromCharCode(65 + i);
        out.add(
          CanvasElement(
            type: 'badge',
            x: labelOffsets[i].dx,
            y: labelOffsets[i].dy,
            color: colors[i],
            label: name,
            fontSize: 10,
          ),
        );
      }

      // Valores solo A, solo B, solo C
      final onlyCenters = [
        Offset(cA.dx - r * 0.35, cA.dy - r * 0.18),
        Offset(cB.dx + r * 0.35, cB.dy - r * 0.18),
        Offset(cC.dx, cC.dy + r * 0.42),
      ];
      for (int i = 0; i < 3; i++) {
        final val = _str(setsRaw[i]['onlyValue'] ?? setsRaw[i]['value']);
        if (val != null) {
          out.add(
            CanvasElement(
              type: 'text',
              x: onlyCenters[i].dx,
              y: onlyCenters[i].dy,
              color: const Color(0xFF0F172A),
              label: val,
              fontSize: 12.5,
              highlighted: true,
            ),
          );
        }
      }

      // Intersecciones exactas AB, AC, BC, ABC
      final ab = _str(intersections['ab']);
      final ac = _str(intersections['ac']);
      final bc = _str(intersections['bc']);
      final abc = _str(intersections['abc']);
      if (ab != null) {
        out.add(CanvasElement(type: 'text', x: cx, y: cA.dy - r * 0.18, color: const Color(0xFF1E293B), label: ab, fontSize: 11.5, highlighted: true));
      }
      if (ac != null) {
        out.add(CanvasElement(type: 'text', x: cx - d * 0.52, y: cy + d * 0.32, color: const Color(0xFF1E293B), label: ac, fontSize: 11.5, highlighted: true));
      }
      if (bc != null) {
        out.add(CanvasElement(type: 'text', x: cx + d * 0.52, y: cy + d * 0.32, color: const Color(0xFF1E293B), label: bc, fontSize: 11.5, highlighted: true));
      }
      if (abc != null) {
        out.add(
          CanvasElement(
            type: 'badge',
            x: cx,
            y: cy + 2,
            color: const Color(0xFF4F46E5),
            label: abc,
            fontSize: 11,
          ),
        );
      }
    }
  }

  // ===========================================================================
  // FAMILIA D: EJES, CINEMÁTICA Y LÍNEAS DE TIEMPO (`track_timeline_scene`)
  // ===========================================================================
  static List<CanvasElement> _expandTrackTimelineScene(
    Map<String, dynamic> raw,
    double w,
    double h,
  ) {
    final mode = (_str(raw['mode'] ?? raw['subtype'] ?? raw['variant'] ?? raw['kind']) ??
            ((raw['events'] is List || raw['milestones'] is List) ? 'timeline' : 'track'))
        .toLowerCase();
    final out = <CanvasElement>[];

    if (mode == 'timeline') {
      _emitTimeline(raw, out, w, h);
    } else {
      _emitKinematicsTrack(raw, out, w, h);
    }

    _appendCommonBadges(raw, out, w, h);
    return out;
  }

  static void _emitKinematicsTrack(
    Map<String, dynamic> raw,
    List<CanvasElement> out,
    double w,
    double h,
  ) {
    final startX = 34.0;
    final endX = w - 34.0;
    final trackW = endX - startX;
    final trackY = h * 0.62;
    final ticks = _toInt(raw['ticks'], 5).clamp(2, 10);
    final unit = _str(raw['unit']) ?? '';
    final minVal = _toDouble(raw['min'], 0);
    final maxVal = _toDouble(raw['max'], 100);
    final span = (maxVal - minVal).abs() < 1e-6 ? 100.0 : (maxVal - minVal);

    // Pista graduada principal
    out.add(
      CanvasElement(
        id: 'track_axis',
        type: 'track_axis',
        x: startX,
        y: trackY,
        x2: endX,
        y2: trackY,
        color: const Color(0xFF334155),
        strokeWidth: 3.0,
        meta: {
          'ticks': ticks,
          'min': minVal,
          'max': maxVal,
          'unit': unit,
          'showLabels': raw['showTickLabels'] != false,
        },
      ),
    );

    double posToX(dynamic rawPos, double fallbackFrac) {
      if (rawPos is num) {
        final v = rawPos.toDouble();
        // Si está entre 0 y 1 y el rango maxVal > 1, tratar como fracción normalizada
        if (v >= 0.0 && v <= 1.0 && maxVal > 1.0 && raw['normalizedPositions'] != false) {
          return startX + v * trackW;
        }
        final frac = ((v - minVal) / span).clamp(0.0, 1.0);
        return startX + frac * trackW;
      }
      return startX + fallbackFrac * trackW;
    }

    // Móviles / nodos sobre la pista
    final nodesRaw = (raw['nodes'] ?? raw['mobiles'] ?? raw['vehicles'] ?? raw['items']) as List? ?? const [];
    for (int i = 0; i < nodesRaw.length; i++) {
      final n = nodesRaw[i];
      if (n is! Map<String, dynamic>) continue;
      final nx = posToX(n['pos'] ?? n['position'] ?? n['value'], i == 0 ? 0.12 : 0.88);
      final color = parseHexColor(n['color'], _palette[i % _palette.length]);
      final label = _str(n['label']) ?? 'M${i + 1}';
      final velLabel = _str(n['velocityLabel'] ?? n['velocity'] ?? n['speed']);
      final dir = (_str(n['direction']) ?? (i == 0 ? 'right' : 'left')).toLowerCase();
      final asset = _str(n['asset'] ?? n['icon']);
      final isRight = dir != 'left' && dir != '<-';

      if (asset != null && asset != 'dot' && asset != 'pin') {
        out.add(
          CanvasElement(
            id: _str(n['id']) ?? 'mobile_$i',
            type: 'svg',
            asset: asset,
            x: nx - 20,
            y: trackY - 38,
            width: 40,
            height: 30,
            color: color,
            label: label,
            highlighted: n['highlighted'] == true,
          ),
        );
      } else {
        out.add(
          CanvasElement(
            id: _str(n['id']) ?? 'mobile_$i',
            type: 'circle',
            x: nx,
            y: trackY - 14,
            radius: 12,
            color: color,
            strokeColor: const Color(0xFFFFFFFF),
            strokeWidth: 2,
            label: label,
            fontSize: 9.5,
            highlighted: n['highlighted'] == true,
          ),
        );
      }

      // Vector de velocidad (-> o <-)
      if (velLabel != null) {
        final vecLen = math.min(68.0, trackW * 0.24);
        final vx1 = isRight ? nx + 14 : nx - 14;
        final vx2 = isRight
            ? math.min(endX, vx1 + vecLen)
            : math.max(startX, vx1 - vecLen);
        final vy = trackY - 46;
        out.add(
          CanvasElement(
            id: 'vel_$i',
            type: 'arrow',
            x: vx1,
            y: vy,
            x2: vx2,
            y2: vy,
            color: color,
            strokeWidth: 2.6,
            label: velLabel,
            animated: true,
          ),
        );
      }
    }

    // Punto de encuentro opcional
    if (raw['meetPos'] != null || raw['meetLabel'] != null) {
      final mx = posToX(raw['meetPos'], 0.5);
      out.add(
        CanvasElement(
          type: 'dashed_line',
          x: mx,
          y: trackY - 58,
          x2: mx,
          y2: trackY + 6,
          color: const Color(0xFF10B981),
          strokeWidth: 2.0,
        ),
      );
      out.add(
        CanvasElement(
          type: 'badge',
          x: mx,
          y: trackY - 66,
          color: const Color(0xFF10B981),
          label: _str(raw['meetLabel']) ?? 'Encuentro',
          fontSize: 10.5,
        ),
      );
    }

    // Llaves de tramos exactos (arriba o abajo)
    final segmentsRaw = (raw['segments'] ?? raw['brackets']) as List? ?? const [];
    for (int s = 0; s < segmentsRaw.length; s++) {
      final seg = segmentsRaw[s];
      if (seg is! Map<String, dynamic>) continue;
      final sx1 = posToX(seg['from'], 0.0);
      final sx2 = posToX(seg['to'], 1.0);
      final isTop = (_str(seg['position']) ?? 'bottom').toLowerCase() == 'top';
      out.add(
        CanvasElement(
          type: 'bracket',
          x: sx1,
          x2: sx2,
          y: isTop ? trackY - 68 : trackY + 26 + (s % 2) * 20,
          height: isTop ? -1 : 1,
          color: parseHexColor(seg['color'], const Color(0xFF2563EB)),
          label: _str(seg['label']),
        ),
      );
    }

    final totalLabel = _str(raw['totalLabel']);
    if (totalLabel != null && segmentsRaw.isEmpty) {
      out.add(
        CanvasElement(
          type: 'bracket',
          x: startX,
          x2: endX,
          y: trackY + 28,
          height: 1,
          color: const Color(0xFF4F46E5),
          label: totalLabel,
        ),
      );
    }
  }

  static void _emitTimeline(
    Map<String, dynamic> raw,
    List<CanvasElement> out,
    double w,
    double h,
  ) {
    final eventsRaw = (raw['events'] ?? raw['milestones'] ?? raw['items']) as List? ?? const [];
    final events = eventsRaw.whereType<Map<String, dynamic>>().toList();
    if (events.isEmpty) return;

    final chars = _extractSceneCharacters(raw);
    final pads = _emitIntegratedSideCharacters(chars, out, w, h);
    final count = events.length.clamp(2, 8);
    final twoRows = count >= 5;

    if (!twoRows) {
      // 1 fila limpia centrada verticalmente
      final leftEdge = 32.0 + pads.left;
      final rightEdge = w - 32.0 - pads.right;
      final usableW = math.max(120.0, rightEdge - leftEdge);
      final lineY = h * 0.50;
      final step = usableW / math.max(1, count - 1);

      out.add(
        CanvasElement(
          id: 'timeline_spine',
          type: 'arrow',
          x: leftEdge - 10,
          y: lineY,
          x2: rightEdge + 12,
          y2: lineY,
          color: const Color(0xFF64748B),
          strokeWidth: 2.6,
        ),
      );

      final cardW = math.min(92.0, (usableW + 32.0) / count - 8.0);
      for (int i = 0; i < count; i++) {
        final ev = events[i];
        final ex = leftEdge + i * step;
        final highlighted = ev['highlighted'] == true;
        final color = parseHexColor(
          ev['color'],
          highlighted ? const Color(0xFF10B981) : _palette[i % _palette.length],
        );
        final year = _str(ev['year'] ?? ev['date'] ?? ev['badge']) ?? '${i + 1}';
        final title = _str(ev['title'] ?? ev['label']) ?? 'Hito ${i + 1}';
        final subtitle = _str(ev['subtitle']);
        final asset = _str(ev['asset'] ?? ev['icon']);

        // Nodo sobre la línea
        out.add(
          CanvasElement(
            id: 'tl_dot_$i',
            type: 'circle',
            x: ex,
            y: lineY,
            radius: highlighted ? 8.5 : 6.5,
            color: color,
            strokeColor: const Color(0xFFFFFFFF),
            strokeWidth: 2.0,
            highlighted: highlighted,
          ),
        );

        // Ícono ilustrado opcional arriba de la fecha
        if (asset != null) {
          _emitCardAssetIcon(
            asset: asset,
            x: ex - 10,
            y: math.max(14.0, lineY - 52),
            size: 20,
            color: color,
            id: 'tl_icon_$i',
            out: out,
          );
        }

        // Fecha arriba de la línea
        out.add(
          CanvasElement(
            type: 'badge',
            x: ex,
            y: lineY - 22,
            color: color,
            label: year,
            fontSize: 10.5,
          ),
        );

        // Tarjeta de evento debajo de la línea
        out.add(
          CanvasElement(
            id: 'tl_card_$i',
            type: 'card',
            x: (ex - cardW / 2).clamp(
              math.max(6.0, pads.left + 4.0),
              w - cardW - math.max(6.0, pads.right + 4.0),
            ),
            y: lineY + 14,
            width: cardW,
            height: subtitle != null ? 58.0 : 44.0,
            color: color,
            label: title,
            sublabel: subtitle,
            highlighted: highlighted,
            fontSize: 10.5,
          ),
        );
      }
    } else {
      // 2 filas conectadas para 5 a 8 hitos sin amontonamiento
      final topCount = (count / 2).ceil();
      final botCount = count - topCount;
      final row1Y = h * 0.30;
      final row2Y = h * 0.72;
      final leftEdge = 32.0 + pads.left;
      final rightEdge = w - 32.0 - pads.right;
      final usableW = math.max(120.0, rightEdge - leftEdge);

      out.add(
        CanvasElement(
          type: 'arrow',
          x: leftEdge - 10,
          y: row1Y,
          x2: rightEdge + 10,
          y2: row1Y,
          color: const Color(0xFF94A3B8),
          strokeWidth: 2.2,
        ),
      );
      out.add(
        CanvasElement(
          type: 'arrow',
          x: leftEdge - 10,
          y: row2Y,
          x2: rightEdge + 10,
          y2: row2Y,
          color: const Color(0xFF94A3B8),
          strokeWidth: 2.2,
        ),
      );

      void emitRow(int startIdx, int rowLen, double y) {
        final step = rowLen > 1 ? usableW / (rowLen - 1) : 0.0;
        final cardW = math.min(88.0, (usableW + 32.0) / math.max(1, rowLen) - 6.0);
        for (int j = 0; j < rowLen; j++) {
          final i = startIdx + j;
          final ev = events[i];
          final ex = rowLen > 1 ? leftEdge + j * step : (leftEdge + rightEdge) / 2;
          final highlighted = ev['highlighted'] == true;
          final color = parseHexColor(
            ev['color'],
            highlighted ? const Color(0xFF10B981) : _palette[i % _palette.length],
          );
          final year = _str(ev['year'] ?? ev['date'] ?? ev['badge']) ?? '${i + 1}';
          final title = _str(ev['title'] ?? ev['label']) ?? 'Hito ${i + 1}';

          out.add(
            CanvasElement(
              id: 'tl_dot_$i',
              type: 'circle',
              x: ex,
              y: y,
              radius: 6,
              color: color,
              strokeColor: const Color(0xFFFFFFFF),
              strokeWidth: 1.8,
            ),
          );
          out.add(
            CanvasElement(
              type: 'badge',
              x: ex,
              y: y - 16,
              color: color,
              label: year,
              fontSize: 9.5,
            ),
          );
          out.add(
            CanvasElement(
              id: 'tl_card_$i',
              type: 'card',
              x: (ex - cardW / 2).clamp(
                math.max(6.0, pads.left + 4.0),
                w - cardW - math.max(6.0, pads.right + 4.0),
              ),
              y: y + 10,
              width: cardW,
              height: 36.0,
              color: color,
              label: title,
              highlighted: highlighted,
              fontSize: 9.5,
            ),
          );
        }
      }

      emitRow(0, topCount, row1Y);
      emitRow(topCount, botCount, row2Y);
    }
  }

  // ===========================================================================
  // FAMILIA E: MAPAS CONCEPTUALES Y TEORÍA (`conceptual_scene`)
  // ===========================================================================
  static List<CanvasElement> _expandConceptualScene(
    Map<String, dynamic> raw,
    double w,
    double h,
  ) {
    final mode = (_str(raw['mode'] ?? raw['subtype'] ?? raw['variant'] ?? raw['kind']) ??
            _inferConceptualMode(raw))
        .toLowerCase();
    final out = <CanvasElement>[];

    switch (mode) {
      case 'comparison_cards':
      case 'comparison':
        _emitComparisonCards(raw, out, w, h);
        break;
      case 'hierarchy_map':
      case 'hierarchy':
      case 'mind_map':
        _emitHierarchyMap(raw, out, w, h);
        break;
      case 'process_steps':
      case 'process':
      default:
        _emitProcessSteps(raw, out, w, h);
        break;
    }

    _appendCommonBadges(raw, out, w, h);
    return out;
  }

  static String _inferConceptualMode(Map<String, dynamic> raw) {
    if (raw['cards'] is List || raw['columns'] is List) return 'comparison_cards';
    if (raw['root'] != null || raw['children'] is List || raw['branches'] is List) {
      return 'hierarchy_map';
    }
    return 'process_steps';
  }

  static void _emitProcessSteps(
    Map<String, dynamic> raw,
    List<CanvasElement> out,
    double w,
    double h,
  ) {
    final stepsRaw = (raw['steps'] ?? raw['items']) as List? ?? const [];
    final steps = stepsRaw.whereType<Map<String, dynamic>>().toList();
    if (steps.isEmpty) return;

    final chars = _extractSceneCharacters(raw);
    final pads = _emitIntegratedSideCharacters(chars, out, w, h);
    final count = steps.length.clamp(2, 6);
    final twoRows = count >= 5;
    final topSafe = _str(raw['topBadge']) != null ? 38.0 : 24.0;
    final botSafe = _str(raw['resultBadge']) != null ? 34.0 : 20.0;

    if (!twoRows) {
      final leftEdge = 14.0 + pads.left;
      final rightEdge = w - 14.0 - pads.right;
      final usableW = math.max(140.0, rightEdge - leftEdge);
      final gap = count >= 4 ? 14.0 : 18.0;
      final cardW = (usableW - gap * (count - 1)) / count;
      final cardH = math.min(92.0, h - topSafe - botSafe - 16.0);
      final cardY = topSafe + (h - topSafe - botSafe - cardH) / 2;

      for (int i = 0; i < count; i++) {
        final s = steps[i];
        final cx = leftEdge + i * (cardW + gap);
        final highlighted = s['highlighted'] == true;
        final color = parseHexColor(
          s['color'],
          highlighted ? const Color(0xFF10B981) : _palette[i % _palette.length],
        );
        final asset = _str(s['asset'] ?? s['icon']);

        out.add(
          CanvasElement(
            id: _str(s['id']) ?? 'step_$i',
            type: 'card',
            x: cx,
            y: cardY,
            width: cardW,
            height: cardH,
            color: color,
            label: _str(s['title'] ?? s['label']) ?? 'Paso ${i + 1}',
            sublabel: _str(s['subtitle'] ?? s['desc']),
            badge: _str(s['badge']) ?? '${i + 1}',
            highlighted: highlighted,
            fontSize: cardW < 72 ? 10.0 : 11.0,
            meta: {
              'icon': ?asset,
            },
          ),
        );

        if (asset != null) {
          _emitCardAssetIcon(
            asset: asset,
            x: cx + cardW / 2 - 10,
            y: math.max(10.0, cardY - 22),
            size: 19,
            color: color,
            id: 'step_icon_$i',
            out: out,
          );
        }

        if (i < count - 1) {
          out.add(
            CanvasElement(
              id: 'step_arrow_$i',
              type: 'arrow',
              x: cx + cardW + 2,
              y: cardY + cardH / 2,
              x2: cx + cardW + gap - 2,
              y2: cardY + cardH / 2,
              color: const Color(0xFF64748B),
              strokeWidth: 2.2,
            ),
          );
        }
      }
    } else {
      final topCount = (count / 2).ceil();
      final botCount = count - topCount;
      final leftEdge = 14.0 + pads.left;
      final rightEdge = w - 14.0 - pads.right;
      final usableW = math.max(140.0, rightEdge - leftEdge);
      final gap = 14.0;
      final cardH = 68.0;
      final row1Y = topSafe + 4;
      final row2Y = row1Y + cardH + 22;

      void emitRow(int startIdx, int rowLen, double y) {
        final cardW = (usableW - gap * (rowLen - 1)) / rowLen;
        for (int j = 0; j < rowLen; j++) {
          final i = startIdx + j;
          final s = steps[i];
          final cx = leftEdge + j * (cardW + gap);
          final highlighted = s['highlighted'] == true;
          final color = parseHexColor(s['color'], _palette[i % _palette.length]);
          out.add(
            CanvasElement(
              id: _str(s['id']) ?? 'step_$i',
              type: 'card',
              x: cx,
              y: y,
              width: cardW,
              height: cardH,
              color: color,
              label: _str(s['title'] ?? s['label']) ?? 'Paso ${i + 1}',
              sublabel: _str(s['subtitle']),
              badge: _str(s['badge']) ?? '${i + 1}',
              highlighted: highlighted,
              fontSize: 10.5,
            ),
          );
          if (j < rowLen - 1) {
            out.add(
              CanvasElement(
                type: 'arrow',
                x: cx + cardW + 2,
                y: y + cardH / 2,
                x2: cx + cardW + gap - 2,
                y2: y + cardH / 2,
                color: const Color(0xFF64748B),
                strokeWidth: 2.0,
              ),
            );
          }
        }
      }

      emitRow(0, topCount, row1Y);
      emitRow(topCount, botCount, row2Y);
    }
  }

  static void _emitComparisonCards(
    Map<String, dynamic> raw,
    List<CanvasElement> out,
    double w,
    double h,
  ) {
    final cardsRaw = (raw['cards'] ?? raw['columns'] ?? raw['items']) as List? ?? const [];
    final cards = cardsRaw.whereType<Map<String, dynamic>>().toList();
    if (cards.isEmpty) return;

    final chars = _extractSceneCharacters(raw);
    final pads = _emitIntegratedSideCharacters(chars, out, w, h);
    final count = cards.length.clamp(2, 3);
    final topSafe = _str(raw['topBadge']) != null ? 36.0 : 18.0;
    final botSafe = _str(raw['resultBadge']) != null ? 34.0 : 16.0;
    final leftEdge = 14.0 + pads.left;
    final rightEdge = w - 14.0 - pads.right;
    final usableW = math.max(140.0, rightEdge - leftEdge);
    final gap = count == 2 ? 22.0 : 12.0;
    final cardW = (usableW - gap * (count - 1)) / count;
    final cardH = math.max(96.0, h - topSafe - botSafe);

    for (int i = 0; i < count; i++) {
      final c = cards[i];
      final cx = leftEdge + i * (cardW + gap);
      final highlighted = c['highlighted'] == true;
      final color = parseHexColor(c['color'], _palette[i % _palette.length]);
      final points = _stringList(c['points'] ?? c['items'] ?? c['bullets']);
      final asset = _str(c['asset'] ?? c['icon']);

      out.add(
        CanvasElement(
          id: _str(c['id']) ?? 'cmp_card_$i',
          type: 'card',
          x: cx,
          y: topSafe,
          width: cardW,
          height: cardH,
          color: color,
          label: _str(c['title'] ?? c['label']) ?? 'Concepto ${i + 1}',
          sublabel: _str(c['subtitle']),
          badge: _str(c['badge']),
          highlighted: highlighted,
          fontSize: 11.5,
          meta: {
            'points': points,
            'cardStyle': 'comparison',
          },
        ),
      );

      if (asset != null) {
        _emitCardAssetIcon(
          asset: asset,
          x: cx + cardW - 22,
          y: topSafe + 4,
          size: 17,
          color: color,
          id: 'cmp_icon_$i',
          out: out,
        );
      }
    }

    if (count == 2) {
      final dividerText = _str(raw['dividerLabel']) ?? 'VS';
      out.add(
        CanvasElement(
          type: 'badge',
          x: (leftEdge + rightEdge) / 2,
          y: topSafe + cardH / 2,
          color: const Color(0xFF0F172A),
          label: dividerText,
          fontSize: 10.5,
        ),
      );
    }
  }

  static void _emitHierarchyMap(
    Map<String, dynamic> raw,
    List<CanvasElement> out,
    double w,
    double h,
  ) {
    final rootMap = raw['root'] is Map<String, dynamic>
        ? raw['root'] as Map<String, dynamic>
        : <String, dynamic>{'title': _str(raw['root']) ?? 'Concepto Central'};
    final childrenRaw = (raw['children'] ?? raw['branches'] ?? raw['items']) as List? ?? const [];
    final children = childrenRaw.whereType<Map<String, dynamic>>().toList();

    final chars = _extractSceneCharacters(raw);
    final pads = _emitIntegratedSideCharacters(chars, out, w, h);
    final leftEdge = 12.0 + pads.left;
    final rightEdge = w - 12.0 - pads.right;
    final usableW = math.max(150.0, rightEdge - leftEdge);
    final centerXArea = (leftEdge + rightEdge) / 2;

    final topSafe = _str(raw['topBadge']) != null ? 32.0 : 14.0;
    final rootW = math.min(184.0, usableW * 0.62);
    final rootH = 44.0;
    final rootX = centerXArea - rootW / 2;
    final rootY = topSafe;
    final rootColor = parseHexColor(rootMap['color'], const Color(0xFF4F46E5));

    out.add(
      CanvasElement(
        id: 'hier_root',
        type: 'card',
        x: rootX,
        y: rootY,
        width: rootW,
        height: rootH,
        color: rootColor,
        label: _str(rootMap['title'] ?? rootMap['label']) ?? 'Concepto',
        sublabel: _str(rootMap['subtitle']),
        highlighted: true,
        fontSize: 12.0,
        meta: const {'cardStyle': 'filled'},
      ),
    );

    final rootAsset = _str(rootMap['asset'] ?? rootMap['icon']);
    if (rootAsset != null) {
      _emitCardAssetIcon(
        asset: rootAsset,
        x: rootX + rootW - 22,
        y: rootY + 5,
        size: 16,
        color: const Color(0xFFFFFFFF),
        id: 'hier_root_icon',
        out: out,
      );
    }

    if (children.isEmpty) return;
    final count = children.length.clamp(1, 5);
    final gap = count > 3 ? 8.0 : 11.0;
    final childW = (usableW - gap * (count - 1)) / count;
    final childY = rootY + rootH + 34.0;
    final botSafe = _str(raw['resultBadge']) != null ? 32.0 : 14.0;
    final childH = math.max(54.0, math.min(92.0, h - childY - botSafe));

    final trunkMidY = rootY + rootH + 16.0;
    final rootBottom = Offset(centerXArea, rootY + rootH);

    // Tronco vertical desde raíz
    out.add(
      CanvasElement(
        type: 'line',
        x: rootBottom.dx,
        y: rootBottom.dy,
        x2: rootBottom.dx,
        y2: trunkMidY,
        color: const Color(0xFF64748B),
        strokeWidth: 2.0,
      ),
    );

    if (count > 1) {
      final firstCx = leftEdge + childW / 2;
      final lastCx = leftEdge + (count - 1) * (childW + gap) + childW / 2;
      out.add(
        CanvasElement(
          type: 'line',
          x: firstCx,
          y: trunkMidY,
          x2: lastCx,
          y2: trunkMidY,
          color: const Color(0xFF64748B),
          strokeWidth: 2.0,
        ),
      );
    }

    for (int i = 0; i < count; i++) {
      final ch = children[i];
      final cx = leftEdge + i * (childW + gap);
      final centerX = cx + childW / 2;
      final highlighted = ch['highlighted'] == true;
      final color = parseHexColor(ch['color'], _palette[i % _palette.length]);
      final points = _stringList(ch['points'] ?? ch['subitems']);
      final asset = _str(ch['asset'] ?? ch['icon']);

      out.add(
        CanvasElement(
          type: 'arrow',
          x: centerX,
          y: trunkMidY,
          x2: centerX,
          y2: childY - 2,
          color: color,
          strokeWidth: 1.9,
        ),
      );

      out.add(
        CanvasElement(
          id: _str(ch['id']) ?? 'hier_child_$i',
          type: 'card',
          x: cx,
          y: childY,
          width: childW,
          height: childH,
          color: color,
          label: _str(ch['title'] ?? ch['label']) ?? 'Rama ${i + 1}',
          sublabel: _str(ch['subtitle']),
          highlighted: highlighted,
          fontSize: count > 3 ? 10.0 : 11.0,
          meta: {
            if (points.isNotEmpty) 'points': points,
            'cardStyle': points.isNotEmpty ? 'comparison' : 'standard',
          },
        ),
      );

      if (asset != null) {
        _emitCardAssetIcon(
          asset: asset,
          x: cx + childW - 19,
          y: childY + 4,
          size: 15,
          color: color,
          id: 'hier_icon_$i',
          out: out,
        );
      }
    }
  }

  // ===========================================================================
  // FAMILIA F: FALLBACK DE GRILLA INTELIGENTE 12×8 + ANTI-COLISIÓN (`free_grid_scene`)
  // ===========================================================================
  static List<CanvasElement> _expandFreeGridScene(
    Map<String, dynamic> raw,
    double w,
    double h,
  ) {
    final out = <CanvasElement>[];
    final itemsRaw = (raw['items'] ?? raw['elements']) as List? ?? const [];
    const cols = 12.0;
    const rows = 8.0;
    const padX = 14.0;
    const padY = 14.0;
    final cellW = (w - padX * 2) / cols;
    final cellH = (h - padY * 2) / rows;

    double gxToPx(dynamic val, double fallback) =>
        padX + _toDouble(val, fallback).clamp(0.0, cols) * cellW;
    double gyToPx(dynamic val, double fallback) =>
        padY + _toDouble(val, fallback).clamp(0.0, rows) * cellH;

    for (int i = 0; i < itemsRaw.length; i++) {
      final item = itemsRaw[i];
      if (item is! Map<String, dynamic>) continue;
      final kind = (_str(item['type']) ?? 'card').toLowerCase();
      final color = parseHexColor(item['color'], _palette[i % _palette.length]);
      final gx = _toDouble(item['gx'] ?? item['col'] ?? item['x'], 1.0);
      final gy = _toDouble(item['gy'] ?? item['row'] ?? item['y'], 2.0);
      final gw = _toDouble(item['gw'] ?? item['colSpan'] ?? item['w'], 3.0).clamp(0.6, cols);
      final gh = _toDouble(item['gh'] ?? item['rowSpan'] ?? item['h'], 2.0).clamp(0.6, rows);

      final px = gxToPx(gx, 1.0);
      final py = gyToPx(gy, 2.0);
      final pw = (gw * cellW).clamp(18.0, w - padX * 2);
      final ph = (gh * cellH).clamp(18.0, h - padY * 2);

      if (kind == 'arrow' || kind == 'line' || kind == 'dashed_line') {
        final px2 = gxToPx(item['gx2'] ?? item['x2'], gx + gw);
        final py2 = gyToPx(item['gy2'] ?? item['y2'], gy);
        out.add(
          CanvasElement(
            id: _str(item['id']) ?? 'grid_$i',
            type: kind,
            x: px,
            y: py,
            x2: px2,
            y2: py2,
            color: color,
            strokeWidth: _toDouble(item['strokeWidth'], 2.2),
            label: _str(item['label']),
            doubleHead: item['doubleHead'] == true,
            animated: item['animated'] == true,
          ),
        );
      } else if (kind == 'circle') {
        final r = math.min(pw, ph) / 2;
        out.add(
          CanvasElement(
            id: _str(item['id']) ?? 'grid_$i',
            type: 'circle',
            x: px + pw / 2,
            y: py + ph / 2,
            radius: r,
            color: color,
            label: _str(item['label']),
            highlighted: item['highlighted'] == true,
            fontSize: _toDouble(item['fontSize'], 11.5),
          ),
        );
      } else if (kind == 'badge' || kind == 'text') {
        out.add(
          CanvasElement(
            id: _str(item['id']) ?? 'grid_$i',
            type: kind,
            x: px + pw / 2,
            y: py + ph / 2,
            color: color,
            label: _str(item['label']),
            highlighted: item['highlighted'] == true,
            fontSize: _toDouble(item['fontSize'], 11.5),
            isResultBadge: item['isResultBadge'] == true,
          ),
        );
      } else if (kind == 'character' || kind == 'svg') {
        out.add(
          CanvasElement(
            id: _str(item['id']) ?? 'grid_$i',
            type: kind,
            x: px,
            y: py,
            width: pw,
            height: ph,
            color: color,
            asset: _str(item['asset']),
            role: _str(item['role']),
            action: _str(item['action']),
            gender: _str(item['gender'])?.toLowerCase(),
            hairStyle: _str(item['hairStyle'])?.toLowerCase(),
            label: _str(item['label']),
            badge: _str(item['badge']),
            highlighted: item['highlighted'] == true,
            flipX: item['flipX'] == true,
          ),
        );
      } else {
        out.add(
          CanvasElement(
            id: _str(item['id']) ?? 'grid_$i',
            type: kind == 'rect' ? 'rect' : 'card',
            x: px,
            y: py,
            width: pw,
            height: ph,
            color: color,
            label: _str(item['label'] ?? item['title']),
            sublabel: _str(item['sublabel'] ?? item['subtitle']),
            badge: _str(item['badge']),
            highlighted: item['highlighted'] == true,
            fontSize: _toDouble(item['fontSize'], 11.5),
          ),
        );
      }
    }

    _appendCommonBadges(raw, out, w, h);
    return out;
  }

  // ===========================================================================
  // HELPERS DE PERSONAJES INTEGRADOS E ÍCONOS ILUSTRADOS
  // ===========================================================================
  static List<Map<String, dynamic>> _extractSceneCharacters(
    Map<String, dynamic> raw,
  ) {
    final result = <Map<String, dynamic>>[];
    final listRaw = raw['characters'] ?? raw['actors'];
    if (listRaw is List) {
      for (final item in listRaw) {
        if (item is Map<String, dynamic>) {
          result.add(item);
        }
      }
    } else if (raw['character'] is Map<String, dynamic>) {
      result.add(raw['character'] as Map<String, dynamic>);
    }
    return result.take(2).toList();
  }

  /// Coloca 1 o 2 personajes animados integrados en los márgenes laterales de
  /// escenas narrativas/teóricas (`conceptual_scene`, `timeline`) y devuelve el
  /// padding lateral reservado para que las tarjetas nunca se superpongan.
  static ({double left, double right}) _emitIntegratedSideCharacters(
    List<Map<String, dynamic>> chars,
    List<CanvasElement> out,
    double w,
    double h,
  ) {
    if (chars.isEmpty) return (left: 0.0, right: 0.0);

    if (chars.length == 1) {
      final c = chars.first;
      final side = (_str(c['side']) ?? 'left').toLowerCase();
      final onRight = side == 'right';
      const cw = 38.0;
      const ch = 56.0;
      final label = _str(c['label'] ?? c['name']);
      final gender = _resolveCharacterGender(c, label: label, index: 0);
      final hair = _resolveCharacterHair(c, gender: gender, index: 0);
      final color = parseHexColor(
        c['color'],
        UserAvatarPreferenceService.variedColorForGender(gender, 0),
      );

      out.add(
        CanvasElement(
          id: _str(c['id']) ?? 'scene_actor_0',
          type: 'character',
          x: onRight ? w - cw - 6.0 : 6.0,
          y: h - ch - 20.0,
          width: cw,
          height: ch,
          color: color,
          role: _str(c['role']) ?? 'teacher',
          action: _str(c['action']) ?? 'explain',
          gender: gender,
          hairStyle: hair,
          label: label,
          highlighted: c['highlighted'] == true,
          flipX: c['flipX'] == true || onRight,
        ),
      );
      return onRight ? (left: 0.0, right: 48.0) : (left: 48.0, right: 0.0);
    }

    // 2 personajes (izquierda y derecha dialogando/interactuando con la escena)
    const cw = 36.0;
    const ch = 52.0;
    for (int i = 0; i < 2; i++) {
      final c = chars[i];
      final onRight = i == 1;
      final label = _str(c['label'] ?? c['name']);
      final gender = _resolveCharacterGender(c, label: label, index: i);
      final hair = _resolveCharacterHair(c, gender: gender, index: i);
      final color = parseHexColor(
        c['color'],
        UserAvatarPreferenceService.variedColorForGender(gender, i),
      );

      out.add(
        CanvasElement(
          id: _str(c['id']) ?? 'scene_actor_$i',
          type: 'character',
          x: onRight ? w - cw - 4.0 : 4.0,
          y: h - ch - 20.0,
          width: cw,
          height: ch,
          color: color,
          role: _str(c['role']) ?? (i == 0 ? 'teacher' : 'student'),
          action: _str(c['action']) ?? (i == 0 ? 'explain' : 'idea'),
          gender: gender,
          hairStyle: hair,
          label: label,
          highlighted: c['highlighted'] == true,
          flipX: c['flipX'] == true || onRight,
        ),
      );
    }
    return (left: 44.0, right: 44.0);
  }

  static void _emitCardAssetIcon({
    required String asset,
    required double x,
    required double y,
    required double size,
    required Color color,
    required String id,
    required List<CanvasElement> out,
  }) {
    out.add(
      CanvasElement(
        id: id,
        type: 'svg',
        asset: asset,
        x: x,
        y: y,
        width: size,
        height: size,
        color: color,
      ),
    );
  }

  static String _resolveCharacterGender(
    Map<String, dynamic> item, {
    String? label,
    required int index,
  }) {
    final explicit = _str(item['gender'])?.toLowerCase();
    if (explicit == 'female' ||
        explicit == 'male' ||
        explicit == 'neutral' ||
        explicit == 'robot') {
      return explicit!;
    }
    final role = _str(item['role']);
    final inferred = UserAvatarPreferenceService.inferGenderFromNameOrRole(
      label: label,
      role: role,
    );
    if (inferred != null) return inferred;
    return index.isEven ? 'male' : 'female';
  }

  static String? _resolveCharacterHair(
    Map<String, dynamic> item, {
    required String gender,
    required int index,
  }) {
    final explicit = _str(item['hairStyle'])?.toLowerCase();
    if (explicit != null) return explicit;
    if (gender == 'female') {
      const styles = ['bun', 'ponytail', 'long'];
      return styles[index % styles.length];
    }
    if (gender == 'male') {
      const styles = ['cap', 'short'];
      return styles[index % styles.length];
    }
    return null;
  }

  static bool _looksLikePureNumberSequence(List<Map<String, dynamic>> items) {
    if (items.isEmpty) return false;
    final pureMath = RegExp(r'^[\d\s+\-×÷=.,/%^√πxyn()]+$');
    return items.every((item) {
      final lbl = (_str(item['label']) ?? '').trim();
      return lbl.isNotEmpty && pureMath.hasMatch(lbl);
    });
  }

  static String? _cleanPersonRowLabel(String? rawLabel) {
    if (rawLabel == null) return null;
    final trimmed = rawLabel.trim();
    if (trimmed.isEmpty) return null;
    // Oculta placeholders genéricos (#1, 1, Persona 1) para dejar la fila limpia
    if (RegExp(r'^(#?\d+°?|persona\s*\d+)$', caseSensitive: false)
        .hasMatch(trimmed)) {
      return null;
    }
    return trimmed;
  }

  // ===========================================================================
  // NUEVAS FAMILIAS NO-CUADRICULADAS (ORGÁNICAS, CICLOS Y PIRÁMIDES)
  // ===========================================================================

  /// `radial_mindmap`: Mapa mental orgánico con nodo central + ramas radiales
  /// con píldoras/hexágonos e íconos SVG (rompe el estilo repetitivo de cuadros).
  static List<CanvasElement> _expandRadialMindmap(
    Map<String, dynamic> raw,
    double w,
    double h,
  ) {
    final out = <CanvasElement>[];
    final centerRaw = raw['center'] is Map<String, dynamic>
        ? raw['center'] as Map<String, dynamic>
        : <String, dynamic>{'label': raw['center'] ?? raw['title'] ?? 'Idea Central'};
    final branchesRaw = (raw['branches'] ?? raw['nodes'] ?? raw['items']) as List? ?? const [];
    final branches = branchesRaw.map((e) {
      if (e is Map<String, dynamic>) return e;
      return <String, dynamic>{'label': e.toString()};
    }).toList();

    final cx = w * 0.5;
    final cy = h * 0.52;
    final centerColor = parseHexColor(centerRaw['color'], const Color(0xFF4F46E5));
    final count = branches.length.clamp(0, 8);
    final rx = math.min(w * 0.34, 134.0);
    final ry = math.min(h * 0.34, 76.0);

    // 1. Ramas conectoras curvas hacia los nodos satélites
    for (int i = 0; i < count; i++) {
      final angle = -math.pi / 2 + (2 * math.pi * i) / count;
      final nx = cx + rx * math.cos(angle);
      final ny = cy + ry * math.sin(angle);
      final b = branches[i];
      final bColor = parseHexColor(b['color'], _palette[i % _palette.length]);
      final asset = _str(b['asset'] ?? b['icon'] ?? b['object']);
      final label = _str(b['label'] ?? b['title']) ?? 'Rama ${i + 1}';

      out.add(
        CanvasElement(
          type: 'curved_arrow',
          x: cx + 28 * math.cos(angle),
          y: cy + 20 * math.sin(angle),
          x2: nx - 24 * math.cos(angle),
          y2: ny - 16 * math.sin(angle),
          color: bColor,
          strokeWidth: 2.2,
          animated: true,
        ),
      );

      if (asset != null) {
        out.add(
          CanvasElement(
            id: 'mind_asset_$i',
            type: 'svg',
            asset: asset,
            x: (nx - 16).clamp(8.0, w - 40.0),
            y: (ny - 26).clamp(14.0, h - 52.0),
            width: 32,
            height: 32,
            color: bColor,
            frameStyle: 'soft_blob',
          ),
        );
      }

      final nodeW = math.min(96.0, math.max(66.0, label.length * 6.2 + 18));
      final nodeH = 26.0;
      out.add(
        CanvasElement(
          id: 'mind_node_$i',
          type: 'pill_node',
          x: (nx - nodeW / 2).clamp(6.0, w - nodeW - 6.0),
          y: (ny + (asset != null ? 8 : -nodeH / 2)).clamp(14.0, h - nodeH - 8.0),
          width: nodeW,
          height: nodeH,
          color: bColor,
          label: label,
          fontSize: 10.0,
          highlighted: b['highlighted'] == true,
        ),
      );
    }

    // 2. Nodo central orgánico destacado
    out.add(
      CanvasElement(
        id: 'mind_center',
        type: 'blob',
        x: cx - 50,
        y: cy - 30,
        width: 100,
        height: 60,
        color: centerColor,
        label: _str(centerRaw['label'] ?? centerRaw['title']) ?? 'Centro',
        fontSize: 11.5,
        highlighted: true,
      ),
    );

    _appendCommonBadges(raw, out, w, h);
    return out;
  }

  /// `cycle_diagram`: Ciclo circular continuo con flechas curvas animadas e íconos.
  static List<CanvasElement> _expandCycleDiagram(
    Map<String, dynamic> raw,
    double w,
    double h,
  ) {
    final out = <CanvasElement>[];
    final stepsRaw = (raw['steps'] ?? raw['stages'] ?? raw['items']) as List? ?? const [];
    final steps = stepsRaw.map((e) {
      if (e is Map<String, dynamic>) return e;
      return <String, dynamic>{'label': e.toString()};
    }).toList();

    final count = steps.length.clamp(2, 6);
    final cx = w * 0.5;
    final cy = h * 0.52;
    final rx = math.min(w * 0.33, 126.0);
    final ry = math.min(h * 0.32, 72.0);

    final centerTitle = _str(raw['centerLabel'] ?? raw['center']);
    if (centerTitle != null) {
      out.add(
        CanvasElement(
          type: 'badge',
          x: cx,
          y: cy,
          color: const Color(0xFF0F172A),
          label: centerTitle,
          fontSize: 10.5,
        ),
      );
    }

    final pts = <Offset>[];
    for (int i = 0; i < count; i++) {
      final a = -math.pi / 2 + (2 * math.pi * i) / count;
      pts.add(Offset(cx + rx * math.cos(a), cy + ry * math.sin(a)));
    }

    for (int i = 0; i < count; i++) {
      final p1 = pts[i];
      final p2 = pts[(i + 1) % count];
      final color = parseHexColor(steps[i]['color'], _palette[i % _palette.length]);
      final dir = p2 - p1;
      final dist = dir.distance;
      if (dist > 30) {
        final u = dir / dist;
        out.add(
          CanvasElement(
            type: 'curved_arrow',
            x: p1.dx + u.dx * 26,
            y: p1.dy + u.dy * 20,
            x2: p2.dx - u.dx * 26,
            y2: p2.dy - u.dy * 20,
            color: color,
            strokeWidth: 2.3,
            animated: true,
          ),
        );
      }

      final step = steps[i];
      final label = _str(step['label'] ?? step['title']) ?? 'Fase ${i + 1}';
      final asset = _str(step['asset'] ?? step['icon'] ?? step['object']);
      if (asset != null) {
        out.add(
          CanvasElement(
            id: 'cycle_svg_$i',
            type: 'svg',
            asset: asset,
            x: (p1.dx - 17).clamp(8.0, w - 42.0),
            y: (p1.dy - 26).clamp(12.0, h - 54.0),
            width: 34,
            height: 34,
            color: color,
            frameStyle: 'circle_frame',
          ),
        );
      }
      final pillW = math.min(92.0, math.max(62.0, label.length * 6.0 + 16));
      out.add(
        CanvasElement(
          id: 'cycle_node_$i',
          type: 'pill_node',
          x: (p1.dx - pillW / 2).clamp(6.0, w - pillW - 6.0),
          y: (p1.dy + (asset != null ? 10 : -12)).clamp(14.0, h - 32.0),
          width: pillW,
          height: 24,
          color: color,
          label: label,
          fontSize: 9.8,
          highlighted: step['highlighted'] == true,
        ),
      );
    }

    _appendCommonBadges(raw, out, w, h);
    return out;
  }

  /// `funnel_pyramid`: Pirámide jerárquica escalonada con niveles trapezoidales.
  static List<CanvasElement> _expandFunnelPyramid(
    Map<String, dynamic> raw,
    double w,
    double h,
  ) {
    final out = <CanvasElement>[];
    final levelsRaw = (raw['levels'] ?? raw['layers'] ?? raw['items']) as List? ?? const [];
    final levels = levelsRaw.map((e) {
      if (e is Map<String, dynamic>) return e;
      return <String, dynamic>{'label': e.toString()};
    }).toList();
    if (levels.isEmpty) return out;

    final count = levels.length.clamp(2, 6);
    final topSafe = _str(raw['topBadge']) != null ? 36.0 : 20.0;
    final bottomSafe = _str(raw['resultBadge']) != null ? 36.0 : 18.0;
    final usableH = math.max(100.0, h - topSafe - bottomSafe);
    final layerH = (usableH - (count - 1) * 4.0) / count;
    final maxW = w * 0.72;
    final minW = w * 0.24;

    for (int i = 0; i < count; i++) {
      final fracBottom = (i + 1) / count;
      final fracTop = i / count;
      final botW = minW + (maxW - minW) * fracBottom;
      final topW = minW + (maxW - minW) * fracTop;
      final inset = math.max(4.0, (botW - topW) / 2);
      final lx = (w - botW) / 2;
      final ly = topSafe + i * (layerH + 4.0);
      final lv = levels[i];
      final color = parseHexColor(lv['color'], _palette[i % _palette.length]);
      final label = _str(lv['label'] ?? lv['title']) ?? 'Nivel ${i + 1}';

      out.add(
        CanvasElement(
          id: 'pyramid_lv_$i',
          type: 'pyramid_layer',
          x: lx,
          y: ly,
          width: botW,
          height: layerH,
          color: color,
          label: label,
          fontSize: 10.5,
          highlighted: lv['highlighted'] == true,
          meta: {'topInset': inset},
        ),
      );
    }

    _appendCommonBadges(raw, out, w, h);
    return out;
  }

  // ===========================================================================
  // HELPERS COMPARTIDOS
  // ===========================================================================
  static void _appendCommonBadges(
    Map<String, dynamic> raw,
    List<CanvasElement> out,
    double w,
    double h,
  ) {
    final topBadge = _str(raw['topBadge']);
    if (topBadge != null) {
      out.add(
        CanvasElement(
          id: 'common_top_badge',
          type: 'badge',
          x: w / 2,
          y: 16,
          color: const Color(0xFF0F172A),
          label: topBadge,
          fontSize: 10.5,
        ),
      );
    }

    final resultBadge = _str(raw['resultBadge']);
    if (resultBadge != null) {
      out.add(
        CanvasElement(
          id: 'common_result_badge',
          type: 'badge',
          x: w / 2,
          y: h - 16,
          color: const Color(0xFF10B981),
          label: resultBadge,
          fontSize: 12.0,
          highlighted: true,
          isResultBadge: true,
        ),
      );
    }
  }

  static List<Map<String, dynamic>> _extractNestedList(dynamic rawNested) {
    if (rawNested is Map<String, dynamic>) return [rawNested];
    if (rawNested is List) {
      return rawNested.whereType<Map<String, dynamic>>().toList();
    }
    return const [];
  }

  static double _normCoord(dynamic value, double total, double fallbackFrac) {
    if (value is num) {
      final v = value.toDouble();
      if (v >= 0.0 && v <= 1.0) return v * total;
      return v.clamp(0.0, total);
    }
    return fallbackFrac * total;
  }

  static String? _str(dynamic value) {
    if (value == null) return null;
    final s = MathTextSanitizer.sanitize(value.toString()).trim();
    return s.isEmpty ? null : s;
  }

  static List<String> _stringList(dynamic value) {
    if (value is! List) return const [];
    return value
        .map((e) => MathTextSanitizer.sanitize(e.toString()).trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  static double _toDouble(dynamic value, double fallback) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? fallback;
    return fallback;
  }

  static int _toInt(dynamic value, int fallback) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }
}
