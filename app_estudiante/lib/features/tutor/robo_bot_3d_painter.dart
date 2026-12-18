import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'tutor_companion_controller.dart';
import 'tutor_mascot_widget.dart';

/// Renderizador vectorial minimalista estilo Duolingo de **Robo-Bot**.
/// Diseñado para teléfonos de gama baja:
/// - Cero `MaskFilter.blur` ni capas pesadas: solo ~10 primitivas vectoriales limpias.
/// - Proporciones chibi amigables: **cabeza grande expresiva + manitos y patitas pequeñas**.
/// - Evolución limpia en 4 niveles con un único acento icónico por plan (`0..3`).
class RoboBot3DPainter extends CustomPainter {
  final TutorMascotState state;
  final TutorPersona persona;
  final int planLevel; // 0, 1, 2, 3
  final double idlePhase;
  final double gesturePhase;
  final double blinkAmount;
  final double voiceLevel;
  final double tapPulse;
  final Offset lookOffset;

  RoboBot3DPainter({
    required this.state,
    required this.persona,
    required this.planLevel,
    required this.idlePhase,
    required this.gesturePhase,
    required this.blinkAmount,
    required this.voiceLevel,
    required this.tapPulse,
    this.lookOffset = Offset.zero,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final u = math.min(w, h) * 0.44;
    final lvl = planLevel.clamp(0, 3);

    // Paleta limpia alineada a la identidad de marca KAMUI para KAI
    final Color accent;
    final Color bodyColor;
    final Color bodyShade;
    switch (lvl) {
      case 3:
        accent = const Color(0xFF00B4D8); // Kamui Cyan VIP
        bodyColor = const Color(0xFFF5F7FA);
        bodyShade = const Color(0xFFCAF0F8);
        break;
      case 2:
        accent = const Color(0xFF0077B6); // Kamui Ocean
        bodyColor = const Color(0xFFF5F7FA);
        bodyShade = const Color(0xFF90E0EF);
        break;
      case 1:
        accent = const Color(0xFF005F99); // Kamui Deep Blue
        bodyColor = const Color(0xFFF8FAFC);
        bodyShade = const Color(0xFFD6EEF8);
        break;
      case 0:
      default:
        accent = const Color(0xFF0077B6); // Kamui Base
        bodyColor = const Color(0xFFFFFFFF);
        bodyShade = const Color(0xFFE6F4FA);
        break;
    }

    final Color eyeColor = state == TutorMascotState.dudando
        ? const Color(0xFFE5484D)
        : (state == TutorMascotState.celebrando
            ? const Color(0xFF90E0EF)
            : const Color(0xFF00B4D8));

    final bob = math.sin(idlePhase * math.pi * 2) * u * 0.055;
    final wave = math.sin(gesturePhase * math.pi * 2);

    // 1. Sombra plana suave en el piso (sin blur costoso)
    final shadowScale = 1.0 - (bob / (u * 0.45)).clamp(-0.08, 0.12);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, h * 0.93),
        width: u * 0.95 * shadowScale,
        height: u * 0.16 * shadowScale,
      ),
      Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.12),
    );

    // 2. Patitas pequeñas redondeadas (estilo Duolingo)
    final footY = h * 0.84 + bob * 0.35;
    final leftFootLift = state == TutorMascotState.celebrando
        ? math.max(0.0, wave) * u * 0.09
        : 0.0;
    final rightFootLift = state == TutorMascotState.celebrando
        ? math.max(0.0, -wave) * u * 0.09
        : 0.0;
    final footPaint = Paint()..color = accent;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx - u * 0.24, footY - leftFootLift),
          width: u * 0.26,
          height: u * 0.17,
        ),
        Radius.circular(u * 0.09),
      ),
      footPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx + u * 0.24, footY - rightFootLift),
          width: u * 0.26,
          height: u * 0.17,
        ),
        Radius.circular(u * 0.09),
      ),
      footPaint,
    );

    // 3. Cuerpito compacto bajo la gran cabeza
    final torsoCenterY = h * 0.75 + bob * 0.7;
    final torsoRect = Rect.fromCenter(
      center: Offset(cx, torsoCenterY),
      width: u * 0.72,
      height: u * 0.34,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(torsoRect, Radius.circular(u * 0.17)),
      Paint()..color = bodyShade,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        torsoRect.deflate(u * 0.03),
        Radius.circular(u * 0.15),
      ),
      Paint()..color = bodyColor,
    );
    // Pequeño punto indicador en el pechito
    canvas.drawCircle(
      Offset(cx, torsoCenterY + u * 0.02),
      u * 0.065,
      Paint()..color = accent,
    );

    // 4. Manitos pequeñas animadas según emoción
    _drawMiniHands(
      canvas: canvas,
      cx: cx,
      torsoY: torsoCenterY,
      u: u,
      accent: accent,
      wave: wave,
    );

    // 5. Cabeza grande chibi (~68% del personaje)
    final headCenterY = h * 0.44 + bob;
    final headRect = Rect.fromCenter(
      center: Offset(cx, headCenterY),
      width: u * 1.56,
      height: u * 1.24,
    );
    final headRRect =
        RRect.fromRectAndRadius(headRect, Radius.circular(u * 0.56));

    // Acento superior minimalista por nivel de plan
    _drawTopAccent(
      canvas: canvas,
      cx: cx,
      headTop: headRect.top,
      u: u,
      lvl: lvl,
      accent: accent,
    );

    // Borde suave / volumen inferior plano de la cabeza
    canvas.drawRRect(
      headRRect.shift(Offset(0, u * 0.045)),
      Paint()..color = bodyShade,
    );
    canvas.drawRRect(headRRect, Paint()..color = bodyColor);
    canvas.drawRRect(
      headRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (u * 0.055).clamp(1.4, 3.0)
        ..color = accent.withValues(alpha: 0.35),
    );

    // Pantalla facial (visor oscuro redondeado y muy legible)
    final visorRect = Rect.fromCenter(
      center: Offset(cx, headCenterY + u * 0.03),
      width: u * 1.22,
      height: u * 0.84,
    );
    final visorRRect =
        RRect.fromRectAndRadius(visorRect, Radius.circular(u * 0.36));
    canvas.drawRRect(
      visorRRect,
      Paint()..color = const Color(0xFF0F172A),
    );

    // Reflejo minimalista de 1 cápsula en el visor
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          visorRect.left + visorRect.width * 0.14,
          visorRect.top + visorRect.height * 0.11,
          visorRect.width * 0.24,
          visorRect.height * 0.09,
        ),
        Radius.circular(u * 0.05),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.16),
    );

    // 6. Ojos grandes expresivos + boquita amigable
    _drawFace(
      canvas: canvas,
      visor: visorRect,
      u: u,
      eyeColor: eyeColor,
      accent: accent,
    );
  }

  void _drawTopAccent({
    required Canvas canvas,
    required double cx,
    required double headTop,
    required double u,
    required int lvl,
    required Color accent,
  }) {
    if (lvl == 3) {
      // Pequeña coronita limpia VIP
      final crownPath = Path()
        ..moveTo(cx - u * 0.24, headTop + u * 0.02)
        ..lineTo(cx - u * 0.28, headTop - u * 0.18)
        ..lineTo(cx - u * 0.09, headTop - u * 0.07)
        ..lineTo(cx, headTop - u * 0.24)
        ..lineTo(cx + u * 0.09, headTop - u * 0.07)
        ..lineTo(cx + u * 0.28, headTop - u * 0.18)
        ..lineTo(cx + u * 0.24, headTop + u * 0.02)
        ..close();
      canvas.drawPath(crownPath, Paint()..color = accent);
      return;
    }

    // Antenita minimalista de 1 trazo + bolita
    canvas.drawLine(
      Offset(cx, headTop + u * 0.02),
      Offset(cx, headTop - u * 0.14),
      Paint()
        ..color = accent
        ..strokeWidth = (u * 0.07).clamp(2.0, 4.0)
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      Offset(cx, headTop - u * 0.19),
      u * 0.095,
      Paint()..color = accent,
    );
  }

  void _drawMiniHands({
    required Canvas canvas,
    required double cx,
    required double torsoY,
    required double u,
    required Color accent,
    required double wave,
  }) {
    final handPaint = Paint()..color = accent;
    final handW = u * 0.22;
    final handH = u * 0.16;

    double leftX = cx - u * 0.50;
    double leftY = torsoY - u * 0.02;
    double leftAngle = 0.25;

    double rightX = cx + u * 0.50;
    double rightY = torsoY - u * 0.02;
    double rightAngle = -0.25;

    if (state == TutorMascotState.saludando) {
      rightX = cx + u * 0.56;
      rightY = torsoY - u * 0.22 + wave * u * 0.08;
      rightAngle = -0.85 + wave * 0.35;
    } else if (state == TutorMascotState.celebrando ||
        state == TutorMascotState.feliz) {
      leftY = torsoY - u * 0.18 - wave.abs() * u * 0.08;
      rightY = torsoY - u * 0.18 - wave.abs() * u * 0.08;
      leftAngle = -0.55;
      rightAngle = 0.55;
    } else if (state == TutorMascotState.pensando) {
      rightX = cx + u * 0.38;
      rightY = torsoY - u * 0.16;
      rightAngle = -0.6;
    }

    void drawHand(double x, double y, double angle) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: handW, height: handH),
          Radius.circular(u * 0.08),
        ),
        handPaint,
      );
      canvas.restore();
    }

    drawHand(leftX, leftY, leftAngle);
    drawHand(rightX, rightY, rightAngle);
  }

  void _drawFace({
    required Canvas canvas,
    required Rect visor,
    required double u,
    required Color eyeColor,
    required Color accent,
  }) {
    final eyeY = visor.center.dy - visor.height * 0.06;
    final eyeSpacing = visor.width * 0.22;
    final leftEye = Offset(visor.center.dx - eyeSpacing, eyeY);
    final rightEye = Offset(visor.center.dx + eyeSpacing, eyeY);

    final eyePaint = Paint()..color = eyeColor;
    final strokeEye = Paint()
      ..color = eyeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (u * 0.085).clamp(2.2, 5.0)
      ..strokeCap = StrokeCap.round;

    // Mejillas rosadas suaves (toque amigable estilo Duolingo)
    final cheekPaint = Paint()
      ..color = const Color(0xFFF472B6).withValues(alpha: 0.28);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(leftEye.dx - u * 0.07, eyeY + u * 0.16),
        width: u * 0.16,
        height: u * 0.09,
      ),
      cheekPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(rightEye.dx + u * 0.07, eyeY + u * 0.16),
        width: u * 0.16,
        height: u * 0.09,
      ),
      cheekPaint,
    );

    // Ojos según estado emocional
    if (state == TutorMascotState.feliz ||
        state == TutorMascotState.celebrando ||
        state == TutorMascotState.asintiendo) {
      // Ojos alegres en arco ^ ^
      for (final center in [leftEye, rightEye]) {
        final arcRect = Rect.fromCenter(
          center: Offset(center.dx, center.dy + u * 0.04),
          width: u * 0.25,
          height: u * 0.22,
        );
        canvas.drawArc(arcRect, math.pi, math.pi, false, strokeEye);
      }
    } else if (state == TutorMascotState.dudando) {
      // Ojos atentos con cejitas de ánimo
      final eyeR = u * 0.105;
      canvas.drawCircle(leftEye, eyeR, eyePaint);
      canvas.drawCircle(rightEye, eyeR, eyePaint);
      canvas.drawLine(
        Offset(leftEye.dx - u * 0.10, leftEye.dy - u * 0.14),
        Offset(leftEye.dx + u * 0.09, leftEye.dy - u * 0.18),
        strokeEye..strokeWidth = (u * 0.055).clamp(1.8, 3.2),
      );
      canvas.drawLine(
        Offset(rightEye.dx - u * 0.09, rightEye.dy - u * 0.18),
        Offset(rightEye.dx + u * 0.10, rightEye.dy - u * 0.14),
        strokeEye,
      );
    } else {
      // Ojos grandes brillantes con parpadeo natural
      final openness = (1.0 - blinkAmount).clamp(0.12, 1.0);
      final eyeW = u * 0.21;
      final eyeH = u * 0.24 * openness;
      for (final center in [leftEye, rightEye]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: center, width: eyeW, height: eyeH),
            Radius.circular(u * 0.10),
          ),
          eyePaint,
        );
        if (openness > 0.5) {
          canvas.drawCircle(
            Offset(center.dx - u * 0.035, center.dy - u * 0.045),
            u * 0.042,
            Paint()..color = Colors.white,
          );
        }
      }
    }

    // Boquita pequeña (sonrisa o pulso de voz)
    final mouthCenter = Offset(visor.center.dx, visor.center.dy + visor.height * 0.20);
    if (voiceLevel > 0.08) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: mouthCenter,
            width: u * 0.22,
            height: u * (0.08 + voiceLevel * 0.09),
          ),
          Radius.circular(u * 0.06),
        ),
        Paint()..color = eyeColor,
      );
    } else if (state == TutorMascotState.dudando) {
      canvas.drawLine(
        Offset(mouthCenter.dx - u * 0.08, mouthCenter.dy),
        Offset(mouthCenter.dx + u * 0.08, mouthCenter.dy),
        Paint()
          ..color = eyeColor
          ..strokeWidth = (u * 0.055).clamp(1.8, 3.2)
          ..strokeCap = StrokeCap.round,
      );
    } else if (state == TutorMascotState.pensando) {
      canvas.drawCircle(
        mouthCenter,
        u * 0.055,
        Paint()..color = eyeColor,
      );
    } else {
      final smileRect = Rect.fromCenter(
        center: Offset(mouthCenter.dx, mouthCenter.dy - u * 0.04),
        width: u * 0.24,
        height: u * 0.16,
      );
      canvas.drawArc(
        smileRect,
        0.15,
        math.pi - 0.30,
        false,
        Paint()
          ..color = eyeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = (u * 0.06).clamp(1.8, 3.4)
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant RoboBot3DPainter oldDelegate) {
    return oldDelegate.state != state ||
        oldDelegate.planLevel != planLevel ||
        oldDelegate.idlePhase != idlePhase ||
        oldDelegate.gesturePhase != gesturePhase ||
        oldDelegate.blinkAmount != blinkAmount ||
        oldDelegate.voiceLevel != voiceLevel;
  }
}
