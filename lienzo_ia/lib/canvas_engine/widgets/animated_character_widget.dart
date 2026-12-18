import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Personaje ilustrado estilo *doodle / whiteboard explainer* con **animación
/// procedural real a 60fps** (caminar, hablar, pensar, saludar, celebrar,
/// empujar, leer, idea, correr, triste) y **roles/vestimentas** (estudiante,
/// profesor, científico, graduado, héroe, ninja, chef, artista, locutor).
///
/// Recibe un `phase` continuo (`0.0..1.0` en bucle) compartido por el lienzo
/// para mantener un rendimiento ultraligero incluso con varios personajes.
class AnimatedCharacterWidget extends StatelessWidget {
  final double phase;
  final String role;
  final String action;
  final String gender;
  final String? hairStyle;
  final String? prop;
  final Color accentColor;
  final bool flipX;
  final bool isSpeaking;

  const AnimatedCharacterWidget({
    super.key,
    required this.phase,
    this.role = 'default',
    this.action = 'idle',
    this.gender = 'neutral',
    this.hairStyle,
    this.prop,
    this.accentColor = const Color(0xFF2563EB),
    this.flipX = false,
    this.isSpeaking = false,
  });

  static const List<String> availableGenders = [
    'female',
    'male',
    'neutral',
    'robot',
  ];

  static const List<String> availableHairStyles = [
    'long',
    'ponytail',
    'bun',
    'short',
    'cap',
    'curly',
    'braids',
    'mohawk',
    'bald',
    'bob',
  ];

  static const List<String> availableRoles = [
    'default',
    'student',
    'teacher',
    'scientist',
    'graduate',
    'leader',
    'doctor',
    'nurse',
    'astronaut',
    'king',
    'builder',
    'engineer',
    'musician',
    'hero',
    'ninja',
    'chef',
    'artist',
    'speaker',
    'explorer',
    'farmer',
    'firefighter',
    'police',
    'pilot',
    'athlete',
    'detective',
    'wizard',
    'pirate',
    'knight',
    'gamer',
  ];

  static const List<String> availableActions = [
    'idle',
    'walk',
    'run',
    'talk',
    'explain',
    'wave',
    'think',
    'idea',
    'celebrate',
    'push',
    'read',
    'write',
    'point',
    'salute',
    'fly',
    'sad',
    'jump',
    'dance',
    'sit',
    'sleep',
    'eat',
    'drink',
    'cook',
    'paint',
    'play_music',
    'exercise',
    'swim',
    'climb',
    'measure',
    'experiment',
    'surprised',
    'laugh',
    'angry',
    'love',
    'present',
    'carry',
    'kick',
    'clap',
    'thumbs_up',
    'shrug',
    'draw_board',
    'look_up',
    'cheer',
  ];

  static const List<String> availableProps = [
    'book',
    'flask',
    'guitar',
    'sword',
    'shield',
    'microphone',
    'tablet',
    'phone',
    'coffee',
    'apple',
    'flag',
    'lantern',
    'magnifier',
    'ball',
    'pencil',
    'trophy',
    'umbrella',
    'flower',
    'camera',
    'wrench',
    'wand',
    'brush',
    'pan',
    'dumbbell',
    'box',
    'ruler',
  ];

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DoodleCharacterPainter(
        phase: phase,
        role: role.toLowerCase(),
        action: action.toLowerCase(),
        gender: gender.toLowerCase(),
        hairStyle: hairStyle?.toLowerCase(),
        prop: prop?.toLowerCase(),
        accentColor: accentColor,
        flipX: flipX,
        isSpeaking: isSpeaking,
      ),
    );
  }
}

class _DoodleCharacterPainter extends CustomPainter {
  final double phase;
  final String role;
  final String action;
  final String gender;
  final String? hairStyle;
  final String? prop;
  final Color accentColor;
  final bool flipX;
  final bool isSpeaking;

  _DoodleCharacterPainter({
    required this.phase,
    required this.role,
    required this.action,
    required this.gender,
    this.hairStyle,
    this.prop,
    required this.accentColor,
    required this.flipX,
    required this.isSpeaking,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final t = phase * 2 * math.pi;
    final w = size.width;
    final h = size.height;

    canvas.save();
    if (flipX) {
      canvas.translate(w, 0);
      canvas.scale(-1, 1);
    }

    final inkColor = const Color(0xFF1E293B);
    final strokeW = math.max(1.4, math.min(w, h) * 0.032);

    final ink = Paint()
      ..color = inkColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true
      ..filterQuality = FilterQuality.high;

    final fillWhite = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill
      ..isAntiAlias = true
      ..filterQuality = FilterQuality.high;

    final skinColor = const Color(0xFFFDE0C6);
    final skinShadow = const Color(0xFFF2BC94);
    final pantsColor = const Color(0xFF334155);

    final fillSkin = Paint()
      ..color = skinColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true
      ..filterQuality = FilterQuality.high;

    final fillAccentSolid = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true
      ..filterQuality = FilterQuality.high;

    final fillShirt = Paint()
      ..color = (role == 'scientist' || role == 'doctor' || role == 'nurse' || role == 'chef')
          ? const Color(0xFFF8FAFC)
          : accentColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true
      ..filterQuality = FilterQuality.high;

    // Movimiento continuo de vida (respiración suave y micro-vaivén natural)
    final breathe = math.sin(t * 2);
    final gentleSway = math.sin(t) * 0.018;
    double bobY = breathe * h * 0.014;
    double leanAngle = gentleSway;
    if (action == 'celebrate' || action == 'jump') {
      final freq = action == 'jump' ? 2.0 : 2.0;
      bobY = -math.sin(t * freq).abs() * h * (action == 'jump' ? 0.14 : 0.11);
    } else if (action == 'dance') {
      bobY = -math.sin(t * 4).abs() * h * 0.045;
      leanAngle = math.sin(t * 2) * 0.12;
    } else if (action == 'fly' || action == 'swim') {
      bobY = -h * (action == 'fly' ? 0.08 : 0.03) + math.sin(t * 2) * h * 0.045;
      leanAngle = (action == 'fly' ? 0.14 : 0.24) + gentleSway;
    } else if (action == 'walk') {
      bobY = -math.sin(t * 4).abs() * h * 0.035;
      leanAngle = 0.05 + gentleSway;
    } else if (action == 'run') {
      bobY = -math.sin(t * 6).abs() * h * 0.06;
      leanAngle = 0.18;
    } else if (action == 'push' || action == 'carry') {
      bobY = math.sin(t * 4) * h * 0.015;
      leanAngle = action == 'push' ? 0.22 : -0.04;
    } else if (action == 'sad' || action == 'sleep') {
      bobY = math.sin(t) * h * 0.012;
      leanAngle = (action == 'sleep' ? 0.16 : 0.09) + gentleSway * 0.5;
    } else if (action == 'sit') {
      bobY = h * 0.08 + breathe * h * 0.01;
      leanAngle = gentleSway * 0.6;
    } else if (action == 'exercise') {
      bobY = -math.sin(t * 4).abs() * h * 0.055;
      leanAngle = math.sin(t * 2) * 0.05;
    } else if (action == 'laugh') {
      bobY = math.sin(t * 8) * h * 0.018;
      leanAngle = -0.05 + math.sin(t * 4) * 0.04;
    } else if (action == 'angry') {
      bobY = math.sin(t * 10) * h * 0.008;
      leanAngle = 0.08;
    } else if (action == 'surprised') {
      bobY = -h * 0.04 * math.sin(t * 2).abs();
      leanAngle = -0.06;
    } else if (action == 'point' || action == 'present') {
      bobY = breathe * h * 0.016;
      leanAngle = 0.04 + gentleSway;
    } else if (action == 'think') {
      bobY = breathe * h * 0.015;
      leanAngle = -0.03 + gentleSway;
    }

    // Sombra suave en el piso
    final shadowScale = action == 'celebrate'
        ? (1.0 - (bobY.abs() / (h * 0.25))).clamp(0.55, 1.0)
        : 1.0;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.95),
        width: w * 0.46 * shadowScale,
        height: h * 0.06 * shadowScale,
      ),
      Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.10),
    );

    // Puntos clave anatómicos con sutil respiración en cabeza y hombros
    final cx = w * 0.5;
    final hipY = h * 0.67 + bobY * 0.65;
    final neckY = h * 0.41 + bobY;
    final headRx = w * 0.28;
    final headRy = h * 0.165;
    final headCenter = Offset(
      cx + leanAngle * w * 0.24,
      neckY - headRy * 0.92 + breathe * h * 0.006 + (action == 'sad' ? h * 0.03 : 0),
    );

    // 1) Capa de héroe / líder ondeando detrás del cuerpo
    if (role == 'hero' || role == 'leader' || role == 'king') {
      final wave1 = math.sin(t * 3) * w * 0.08;
      final wave2 = math.cos(t * 3) * h * 0.04;
      final capePath = Path()
        ..moveTo(cx - w * 0.06, neckY + h * 0.02)
        ..quadraticBezierTo(
          cx - w * 0.34 + wave1,
          neckY + h * 0.12 + wave2,
          cx - w * 0.44 + wave1,
          hipY + h * 0.06,
        )
        ..quadraticBezierTo(
          cx - w * 0.22,
          hipY + h * 0.09 - wave2,
          cx - w * 0.05,
          hipY - h * 0.02,
        )
        ..close();
      canvas.drawPath(capePath, fillAccentSolid);
      canvas.drawPath(capePath, ink);
    }

    // 2) Piernas animadas
    final hipLeft = Offset(cx - w * 0.07, hipY);
    final hipRight = Offset(cx + w * 0.07, hipY);
    final footY = h * 0.92;

    double leftLegSwing = 0;
    double rightLegSwing = 0;
    double leftFootLift = 0;
    double rightFootLift = 0;

    if (action == 'walk') {
      leftLegSwing = math.sin(t * 2) * w * 0.18;
      rightLegSwing = -math.sin(t * 2) * w * 0.18;
      leftFootLift = math.max(0, math.cos(t * 2)) * h * 0.05;
      rightFootLift = math.max(0, -math.cos(t * 2)) * h * 0.05;
    } else if (action == 'run') {
      leftLegSwing = math.sin(t * 3) * w * 0.28;
      rightLegSwing = -math.sin(t * 3) * w * 0.28;
      leftFootLift = math.max(0, math.cos(t * 3)) * h * 0.09;
      rightFootLift = math.max(0, -math.cos(t * 3)) * h * 0.09;
    } else if (action == 'celebrate' || action == 'jump') {
      leftLegSwing = -w * 0.08;
      rightLegSwing = w * 0.08;
      leftFootLift = bobY.abs() * 0.65;
      rightFootLift = bobY.abs() * 0.65;
    } else if (action == 'dance') {
      leftLegSwing = math.sin(t * 2) * w * 0.12;
      rightLegSwing = math.sin(t * 2) * w * 0.12;
      leftFootLift = math.max(0, math.sin(t * 2)) * h * 0.05;
      rightFootLift = math.max(0, -math.sin(t * 2)) * h * 0.05;
    } else if (action == 'kick') {
      leftLegSwing = -w * 0.06;
      rightLegSwing = w * 0.10 + math.sin(t * 3).abs() * w * 0.22;
      rightFootLift = math.sin(t * 3).abs() * h * 0.11;
    } else if (action == 'sit') {
      leftLegSwing = w * 0.14;
      rightLegSwing = w * 0.20;
      leftFootLift = h * 0.04;
      rightFootLift = h * 0.04;
    } else if (action == 'climb') {
      leftFootLift = math.max(0, math.sin(t * 2)) * h * 0.09;
      rightFootLift = math.max(0, -math.sin(t * 2)) * h * 0.09;
    } else if (action == 'swim') {
      leftLegSwing = -w * 0.16;
      rightLegSwing = -w * 0.20;
      leftFootLift = h * 0.05 + math.sin(t * 6) * h * 0.03;
      rightFootLift = h * 0.05 - math.sin(t * 6) * h * 0.03;
    } else if (action == 'push') {
      leftLegSwing = -w * 0.18;
      rightLegSwing = w * 0.10;
    }

    final footL = Offset(cx - w * 0.12 + leftLegSwing, footY - leftFootLift);
    final footR = Offset(cx + w * 0.12 + rightLegSwing, footY - rightFootLift);

    // 2) Piernas vectoriales con volumen (pantalón redondeado + contorno limpio)
    final legThickness = math.max(4.8, w * 0.115);
    _drawVectorLimb(
      canvas,
      hipLeft,
      footL,
      thickness: legThickness,
      fillColor: pantsColor,
      outlinePaint: ink,
      bendX: leftLegSwing * 0.28,
    );
    _drawVectorLimb(
      canvas,
      hipRight,
      footR,
      thickness: legThickness,
      fillColor: pantsColor,
      outlinePaint: ink,
      bendX: rightLegSwing * 0.28,
    );

    // Zapatillas vectoriales con suela blanca limpia
    _drawVectorSneaker(canvas, footL, w, strokeW, accentColor, ink, facingLeft: true);
    _drawVectorSneaker(canvas, footR, w, strokeW, accentColor, ink, facingLeft: false);

    // 3) Torso vectorial moderno con sombreado lateral y cuello limpio
    final shoulderCenter = Offset(cx + leanAngle * w * 0.14, neckY + h * 0.03);
    final hemHalfW = gender == 'female' ? w * 0.19 : w * 0.155;
    final bodyPath = Path()
      ..moveTo(shoulderCenter.dx - w * 0.12, shoulderCenter.dy)
      ..quadraticBezierTo(
        cx - (gender == 'female' ? w * 0.16 : w * 0.17),
        (shoulderCenter.dy + hipY) / 2,
        cx - hemHalfW,
        hipY,
      )
      ..quadraticBezierTo(cx, hipY + h * 0.045, cx + hemHalfW, hipY)
      ..quadraticBezierTo(
        cx + (gender == 'female' ? w * 0.16 : w * 0.17),
        (shoulderCenter.dy + hipY) / 2,
        shoulderCenter.dx + w * 0.12,
        shoulderCenter.dy,
      )
      ..close();

    canvas.drawPath(bodyPath, fillShirt);
    // Sombreado sutil vectorial en el borde derecho del torso para dar volumen 2.5D
    canvas.save();
    canvas.clipPath(bodyPath);
    canvas.drawRect(
      Rect.fromLTWH(cx + w * 0.04, shoulderCenter.dy, w * 0.22, hipY - shoulderCenter.dy + h * 0.06),
      Paint()
        ..color = const Color(0xFF0F172A).withValues(alpha: 0.10)
        ..isAntiAlias = true,
    );
    // Cuello de camisa limpio
    canvas.drawArc(
      Rect.fromCenter(center: shoulderCenter, width: w * 0.16, height: h * 0.07),
      0,
      math.pi,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW * 1.15
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true,
    );
    canvas.restore();
    canvas.drawPath(bodyPath, ink);

    // Cuello anatómico con sutil sombra bajo el mentón
    if (gender != 'robot') {
      final neckRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(shoulderCenter.dx, neckY + h * 0.01),
          width: w * 0.11,
          height: h * 0.075,
        ),
        Radius.circular(w * 0.04),
      );
      canvas.drawRRect(neckRect, fillSkin);
      canvas.drawArc(
        Rect.fromCenter(center: Offset(shoulderCenter.dx, neckY - h * 0.015), width: w * 0.11, height: h * 0.04),
        0,
        math.pi,
        true,
        Paint()..color = skinShadow..isAntiAlias = true,
      );
    }

    // Detalles de ropa según rol
    if (role == 'teacher' || role == 'scientist') {
      // Corbata o cuello en V
      final tie = Path()
        ..moveTo(shoulderCenter.dx - w * 0.03, shoulderCenter.dy + h * 0.01)
        ..lineTo(shoulderCenter.dx + w * 0.03, shoulderCenter.dy + h * 0.01)
        ..lineTo(cx, hipY - h * 0.05)
        ..close();
      canvas.drawPath(tie, fillAccentSolid);
    } else if (role == 'leader') {
      // Banda presidencial / libertador cruzada dorada
      canvas.drawLine(
        Offset(shoulderCenter.dx - w * 0.09, shoulderCenter.dy + h * 0.01),
        Offset(cx + w * 0.11, hipY - h * 0.02),
        Paint()
          ..color = const Color(0xFFF59E0B)
          ..strokeWidth = strokeW * 1.5
          ..strokeCap = StrokeCap.round,
      );
    } else if (role == 'doctor') {
      // Cruz médica en la bata
      final mc = Offset(cx + w * 0.04, (shoulderCenter.dy + hipY) * 0.5);
      final crossPaint = Paint()
        ..color = const Color(0xFFEF4444)
        ..strokeWidth = strokeW * 0.9
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(mc + Offset(-4, 0), mc + Offset(4, 0), crossPaint);
      canvas.drawLine(mc + Offset(0, -4), mc + Offset(0, 4), crossPaint);
    } else if (role == 'artist') {
      // Rayas horizontales en la camiseta
      for (int i = 1; i <= 3; i++) {
        final ry = shoulderCenter.dy + (hipY - shoulderCenter.dy) * (i / 4);
        canvas.drawLine(
          Offset(cx - w * 0.11, ry),
          Offset(cx + w * 0.11, ry),
          ink..strokeWidth = strokeW * 0.65,
        );
      }
      ink.strokeWidth = strokeW;
    }

    // 4) Brazos animados según acción
    final shL = Offset(shoulderCenter.dx - w * 0.10, shoulderCenter.dy + h * 0.03);
    final shR = Offset(shoulderCenter.dx + w * 0.10, shoulderCenter.dy + h * 0.03);
    _drawArms(canvas, shL, shR, headCenter, w, h, t, ink, fillAccentSolid);

    // 4.5) Cabello trasero (solo femenino: melena larga, coleta o moño lateral)
    if (gender == 'female') {
      _drawFemaleBackHair(
        canvas,
        headCenter,
        headRx,
        headRy,
        t,
        ink,
        fillAccentSolid,
      );
    }

    // 5) Cabeza estilo doodle (o cabeza de robot minimalista si gender == 'robot')
    final headRect = Rect.fromCenter(
      center: headCenter,
      width: headRx * 2,
      height: headRy * 2,
    );
    if (gender == 'robot') {
      _drawRobotHead(canvas, headRect, headCenter, headRx, headRy, t, ink, fillWhite, fillAccentSolid);
    } else {
      // Orejas redondeadas vectoriales
      final earR = headRx * 0.17;
      canvas.drawCircle(Offset(headCenter.dx - headRx * 0.96, headCenter.dy + headRy * 0.04), earR, fillSkin);
      canvas.drawCircle(Offset(headCenter.dx - headRx * 0.96, headCenter.dy + headRy * 0.04), earR, ink);
      canvas.drawCircle(Offset(headCenter.dx + headRx * 0.96, headCenter.dy + headRy * 0.04), earR, fillSkin);
      canvas.drawCircle(Offset(headCenter.dx + headRx * 0.96, headCenter.dy + headRy * 0.04), earR, ink);

      // Cabeza con tono cálido vectorial y sutil volumen en la mejilla derecha
      canvas.drawOval(headRect, fillSkin);
      canvas.save();
      canvas.clipPath(Path()..addOval(headRect));
      canvas.drawOval(
        headRect.shift(Offset(headRx * 0.42, headRy * 0.10)),
        Paint()..color = skinShadow.withValues(alpha: 0.25)..isAntiAlias = true,
      );
      canvas.restore();
      canvas.drawOval(headRect, ink);

      // 6) Expresión facial (ojos con brillo + cejas dinámicas + boca animada)
      _drawFace(canvas, headCenter, headRx, headRy, t, ink, strokeW);

      // 6.5) Cabello frontal según género y hairStyle
      _drawFrontHair(canvas, headCenter, headRx, headRy, ink, fillAccentSolid);
    }

    // 7) Accesorios de cabeza según rol (lentes, gorra, birrete, chef, ninja, boina)
    if (gender != 'robot') {
      _drawRoleAccessories(
        canvas,
        headCenter,
        headRx,
        headRy,
        t,
        ink,
        fillWhite,
        fillAccentSolid,
      );
    }

    // 8) Efectos flotantes (foco en `idea`, `?` en `think`, estrellas en `celebrate`)
    _drawFloatingEffect(canvas, headCenter, headRx, headRy, t, accentColor);

    canvas.restore();
  }

  void _drawVectorLimb(
    Canvas canvas,
    Offset start,
    Offset end, {
    required double thickness,
    required Color fillColor,
    required Paint outlinePaint,
    double bendX = 0,
  }) {
    final mid = Offset(
      (start.dx + end.dx) / 2 + bendX,
      (start.dy + end.dy) / 2,
    );
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(mid.dx, mid.dy, end.dx, end.dy);

    // Contorno exterior ligeramente más grueso para borde vectorial nítido
    canvas.drawPath(
      path,
      Paint()
        ..color = outlinePaint.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness + outlinePaint.strokeWidth * 1.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true,
    );
    // Relleno interior suave
    canvas.drawPath(
      path,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true,
    );
  }

  void _drawVectorSneaker(
    Canvas canvas,
    Offset foot,
    double w,
    double strokeW,
    Color accent,
    Paint ink, {
    required bool facingLeft,
  }) {
    final dx = facingLeft ? -w * 0.032 : w * 0.032;
    final shoeRect = Rect.fromCenter(
      center: foot + Offset(dx, 0),
      width: w * 0.145,
      height: math.max(4.6, w * 0.072),
    );
    final rr = RRect.fromRectAndRadius(shoeRect, Radius.circular(shoeRect.height * 0.5));
    canvas.drawRRect(rr, Paint()..color = accent..isAntiAlias = true);
    // Suela blanca inferior
    canvas.drawLine(
      Offset(shoeRect.left + 2, shoeRect.bottom - 1),
      Offset(shoeRect.right - 2, shoeRect.bottom - 1),
      Paint()
        ..color = Colors.white
        ..strokeWidth = math.max(1.4, strokeW * 0.9)
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true,
    );
    canvas.drawRRect(rr, ink);
  }

  void _drawArms(
    Canvas canvas,
    Offset shL,
    Offset shR,
    Offset headCenter,
    double w,
    double h,
    double t,
    Paint ink,
    Paint accentFill,
  ) {
    Offset handL;
    Offset handR;

    if (action == 'wave') {
      handL = shL + Offset(-w * 0.14, h * 0.18);
      final wave = math.sin(t * 4) * w * 0.10;
      handR = shR + Offset(w * 0.24 + wave, -h * 0.20);
    } else if (action == 'celebrate') {
      final sway = math.sin(t * 4) * w * 0.05;
      handL = shL + Offset(-w * 0.22 - sway, -h * 0.22);
      handR = shR + Offset(w * 0.22 + sway, -h * 0.22);
    } else if (action == 'think') {
      handL = shL + Offset(-w * 0.10, h * 0.18);
      handR = headCenter + Offset(w * 0.06, h * 0.15 + math.sin(t * 2) * h * 0.015);
    } else if (action == 'idea') {
      handL = shL + Offset(-w * 0.12, h * 0.16);
      handR = shR + Offset(w * 0.20, -h * 0.18 + math.sin(t * 3) * h * 0.02);
    } else if (action == 'talk' || action == 'explain') {
      final gesture = math.sin(t * 4) * h * 0.06;
      handL = shL + Offset(-w * 0.18, h * 0.06 - gesture * 0.6);
      handR = shR + Offset(w * 0.24, -h * 0.04 + gesture);
    } else if (action == 'push') {
      final strain = math.sin(t * 4) * w * 0.025;
      handL = shL + Offset(w * 0.36 + strain, -h * 0.02);
      handR = shR + Offset(w * 0.26 + strain, h * 0.04);
    } else if (action == 'read') {
      handL = shL + Offset(w * 0.06, h * 0.14);
      handR = shR + Offset(-w * 0.06, h * 0.14);
    } else if (action == 'write') {
      final scribbleX = math.sin(t * 6) * w * 0.04;
      final scribbleY = math.cos(t * 6) * h * 0.02;
      handL = shL + Offset(w * 0.08, h * 0.14);
      handR = shR + Offset(w * 0.18 + scribbleX, h * 0.08 + scribbleY);
    } else if (action == 'point') {
      final pulse = math.sin(t * 4) * w * 0.03;
      handL = shL + Offset(-w * 0.10, h * 0.16);
      handR = shR + Offset(w * 0.34 + pulse, -h * 0.03);
    } else if (action == 'salute') {
      handL = shL + Offset(-w * 0.08, h * 0.20);
      handR = headCenter + Offset(w * 0.16, -h * 0.06);
    } else if (action == 'fly') {
      handL = shL + Offset(-w * 0.22, -h * 0.06);
      handR = shR + Offset(w * 0.28, -h * 0.18);
    } else if (action == 'walk' || action == 'run') {
      final swing = math.sin(t * (action == 'run' ? 3 : 2)) * w * 0.18;
      handL = shL + Offset(-w * 0.12 - swing, h * 0.16);
      handR = shR + Offset(w * 0.12 + swing, h * 0.16);
    } else if (action == 'jump') {
      handL = shL + Offset(-w * 0.24, -h * 0.20);
      handR = shR + Offset(w * 0.24, -h * 0.20);
    } else if (action == 'dance') {
      final g = math.sin(t * 4) * h * 0.12;
      handL = shL + Offset(-w * 0.24, -h * 0.06 + g);
      handR = shR + Offset(w * 0.24, -h * 0.06 - g);
    } else if (action == 'eat' || action == 'drink') {
      final lift = math.sin(t * 3).abs() * h * 0.08;
      handL = shL + Offset(-w * 0.10, h * 0.16);
      handR = headCenter + Offset(w * 0.08, h * 0.14 - lift);
    } else if (action == 'cook') {
      final flip = math.sin(t * 5) * h * 0.05;
      handL = shL + Offset(-w * 0.12, h * 0.14);
      handR = shR + Offset(w * 0.24, h * 0.02 + flip);
    } else if (action == 'paint') {
      final sweepX = math.sin(t * 4) * w * 0.10;
      final sweepY = math.cos(t * 4) * h * 0.06;
      handL = shL + Offset(-w * 0.18, h * 0.08);
      handR = shR + Offset(w * 0.26 + sweepX, -h * 0.06 + sweepY);
    } else if (action == 'play_music') {
      final strum = math.sin(t * 8) * h * 0.03;
      handL = shL + Offset(w * 0.06, h * 0.10);
      handR = shR + Offset(-w * 0.02, h * 0.12 + strum);
    } else if (action == 'exercise') {
      final lift = math.sin(t * 4) * h * 0.14;
      handL = shL + Offset(-w * 0.22, -h * 0.06 - lift);
      handR = shR + Offset(w * 0.22, -h * 0.06 - lift);
    } else if (action == 'swim') {
      final stroke = math.sin(t * 4) * w * 0.14;
      handL = shL + Offset(w * 0.18 + stroke, -h * 0.04);
      handR = shR + Offset(w * 0.16 - stroke, h * 0.08);
    } else if (action == 'climb') {
      final reach = math.sin(t * 3) * h * 0.10;
      handL = shL + Offset(-w * 0.08, -h * 0.16 + reach);
      handR = shR + Offset(w * 0.08, -h * 0.16 - reach);
    } else if (action == 'measure' || action == 'experiment') {
      final bob = math.sin(t * 3) * h * 0.03;
      handL = shL + Offset(-w * 0.12, h * 0.10);
      handR = shR + Offset(w * 0.24, -h * 0.04 + bob);
    } else if (action == 'present') {
      final wave = math.sin(t * 3) * h * 0.04;
      handL = shL + Offset(-w * 0.10, h * 0.16);
      handR = shR + Offset(w * 0.34, -h * 0.10 + wave);
    } else if (action == 'carry') {
      handL = shL + Offset(w * 0.06, h * 0.06);
      handR = shR + Offset(-w * 0.06, h * 0.06);
    } else if (action == 'surprised') {
      handL = shL + Offset(-w * 0.18, -h * 0.12);
      handR = shR + Offset(w * 0.18, -h * 0.12);
    } else if (action == 'angry') {
      handL = shL + Offset(-w * 0.16, h * 0.04);
      handR = shR + Offset(w * 0.16, h * 0.04);
    } else if (action == 'sleep' || action == 'sit') {
      handL = shL + Offset(-w * 0.06, h * 0.18);
      handR = shR + Offset(w * 0.06, h * 0.18);
    } else if (action == 'clap') {
      final clap = math.sin(t * 8).abs() * w * 0.08;
      handL = shL + Offset(w * 0.08 - clap, h * 0.06);
      handR = shR + Offset(-w * 0.08 + clap, h * 0.06);
    } else if (action == 'thumbs_up') {
      handL = shL + Offset(-w * 0.12, h * 0.16);
      handR = shR + Offset(w * 0.24, -h * 0.08 + math.sin(t * 3) * h * 0.02);
    } else if (action == 'shrug') {
      handL = shL + Offset(-w * 0.22, h * 0.02);
      handR = shR + Offset(w * 0.22, h * 0.02);
    } else if (action == 'draw_board') {
      handL = shL + Offset(-w * 0.10, h * 0.16);
      handR = shR + Offset(w * 0.28 + math.sin(t * 5) * w * 0.05, -h * 0.12 + math.cos(t * 5) * h * 0.05);
    } else if (action == 'look_up') {
      handL = shL + Offset(-w * 0.12, h * 0.16);
      handR = headCenter + Offset(w * 0.12, -h * 0.10);
    } else if (action == 'cheer') {
      final sway = math.sin(t * 5) * w * 0.08;
      handL = shL + Offset(-w * 0.24 - sway, -h * 0.22);
      handR = shR + Offset(w * 0.24 + sway, -h * 0.24);
    } else if (action == 'sad') {
      handL = shL + Offset(-w * 0.07, h * 0.24);
      handR = shR + Offset(w * 0.07, h * 0.24);
    } else {
      final sway = math.sin(t * 2) * w * 0.03;
      handL = shL + Offset(-w * 0.14 - sway, h * 0.18);
      handR = shR + Offset(w * 0.14 + sway, h * 0.18);
    }

    // Brazos vectoriales articulados: manga de color + manito redondeada
    final armThickness = math.max(3.8, w * 0.088);
    final sleeveColor = (role == 'scientist' || role == 'doctor' || role == 'nurse' || role == 'chef')
        ? const Color(0xFFF8FAFC)
        : accentColor;
    _drawVectorLimb(
      canvas,
      shL,
      handL,
      thickness: armThickness,
      fillColor: sleeveColor,
      outlinePaint: ink,
      bendX: -w * 0.03,
    );
    _drawVectorLimb(
      canvas,
      shR,
      handR,
      thickness: armThickness,
      fillColor: sleeveColor,
      outlinePaint: ink,
      bendX: w * 0.03,
    );

    // Manitos vectoriales redondeadas
    final handColor = gender == 'robot' ? const Color(0xFF94A3B8) : const Color(0xFFFDE0C6);
    final handRSize = math.max(2.8, armThickness * 0.72);
    final handFill = Paint()..color = handColor..isAntiAlias = true;
    canvas.drawCircle(handL, handRSize, handFill);
    canvas.drawCircle(handL, handRSize, ink);
    canvas.drawCircle(handR, handRSize, handFill);
    canvas.drawCircle(handR, handRSize, ink);

    // Dibuja prop explícito o prop contextual según acción/rol
    final effectiveProp = prop ?? _inferredPropForActionAndRole();
    if (effectiveProp != null) {
      _drawHeldProp(canvas, effectiveProp, handL, handR, w, h, t, ink, accentFill);
    }
  }

  String? _inferredPropForActionAndRole() {
    if (action == 'read') return 'book';
    if (action == 'write') return 'pencil';
    if (action == 'experiment') return 'flask';
    if (action == 'cook') return 'pan';
    if (action == 'paint') return 'brush';
    if (action == 'play_music') return 'guitar';
    if (action == 'exercise') return 'dumbbell';
    if (action == 'measure') return 'magnifier';
    if (action == 'drink') return 'coffee';
    if (action == 'eat') return 'apple';
    if (action == 'carry') return 'box';
    if (action == 'kick') return 'ball';
    if (action == 'present') return 'ruler';
    if (role == 'speaker') return 'microphone';
    if (role == 'wizard') return 'wand';
    if (role == 'knight') return 'sword';
    return null;
  }

  void _drawHeldProp(
    Canvas canvas,
    String propName,
    Offset handL,
    Offset handR,
    double w,
    double h,
    double t,
    Paint ink,
    Paint accentFill,
  ) {
    final pFill = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final pStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = ink.strokeWidth * 0.9
      ..isAntiAlias = true;

    switch (propName) {
      case 'book':
        final bookRect = Rect.fromCenter(
          center: Offset((handL.dx + handR.dx) / 2, handL.dy - h * 0.02),
          width: w * 0.34,
          height: h * 0.16,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(bookRect, const Radius.circular(3.5)),
          pFill..color = Colors.white,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(bookRect, const Radius.circular(3.5)),
          ink,
        );
        canvas.drawLine(
          Offset(bookRect.center.dx, bookRect.top),
          Offset(bookRect.center.dx, bookRect.bottom),
          ink,
        );
        break;
      case 'pencil':
      case 'ruler':
        canvas.drawLine(
          handR,
          handR + Offset(w * 0.14, -h * 0.10),
          pStroke
            ..color = const Color(0xFFF59E0B)
            ..strokeWidth = ink.strokeWidth * 1.15,
        );
        break;
      case 'flask':
        final flaskC = handR + Offset(w * 0.04, -h * 0.06);
        final flaskPath = Path()
          ..moveTo(flaskC.dx - w * 0.03, flaskC.dy - h * 0.07)
          ..lineTo(flaskC.dx + w * 0.03, flaskC.dy - h * 0.07)
          ..lineTo(flaskC.dx + w * 0.08, flaskC.dy + h * 0.05)
          ..quadraticBezierTo(flaskC.dx, flaskC.dy + h * 0.08, flaskC.dx - w * 0.08, flaskC.dy + h * 0.05)
          ..close();
        canvas.drawPath(flaskPath, pFill..color = const Color(0xFF10B981).withValues(alpha: 0.8));
        canvas.drawPath(flaskPath, ink);
        final bY = math.sin(t * 5).abs() * h * 0.06;
        canvas.drawCircle(flaskC + Offset(0, -h * 0.09 - bY), w * 0.025, pFill..color = const Color(0xFF34D399));
        break;
      case 'microphone':
        canvas.drawLine(handR, handR + Offset(0, -h * 0.08), ink);
        canvas.drawCircle(handR + Offset(0, -h * 0.10), w * 0.055, accentFill);
        canvas.drawCircle(handR + Offset(0, -h * 0.10), w * 0.055, ink);
        break;
      case 'coffee':
        final cup = Rect.fromCenter(center: handR + Offset(w * 0.03, -h * 0.02), width: w * 0.14, height: h * 0.10);
        canvas.drawRRect(RRect.fromRectAndRadius(cup, const Radius.circular(3)), pFill..color = const Color(0xFF92400E));
        canvas.drawRRect(RRect.fromRectAndRadius(cup, const Radius.circular(3)), ink);
        break;
      case 'apple':
        canvas.drawCircle(handR + Offset(w * 0.02, -h * 0.03), w * 0.065, pFill..color = const Color(0xFFEF4444));
        canvas.drawCircle(handR + Offset(w * 0.02, -h * 0.03), w * 0.065, ink);
        break;
      case 'guitar':
        final gc = Offset((handL.dx + handR.dx) / 2, handR.dy);
        canvas.drawLine(gc + Offset(-w * 0.18, -h * 0.08), gc + Offset(w * 0.18, h * 0.04), pStroke..color = const Color(0xFF78350F)..strokeWidth = ink.strokeWidth * 1.3);
        canvas.drawCircle(gc + Offset(w * 0.08, h * 0.02), w * 0.10, pFill..color = const Color(0xFFF59E0B));
        canvas.drawCircle(gc + Offset(w * 0.08, h * 0.02), w * 0.10, ink);
        break;
      case 'pan':
        canvas.drawLine(handR, handR + Offset(w * 0.12, 0), ink);
        canvas.drawOval(Rect.fromCenter(center: handR + Offset(w * 0.18, 0), width: w * 0.18, height: h * 0.06), pFill..color = const Color(0xFF334155));
        break;
      case 'brush':
        canvas.drawLine(handR, handR + Offset(w * 0.12, -h * 0.08), pStroke..color = const Color(0xFF92400E));
        canvas.drawCircle(handR + Offset(w * 0.13, -h * 0.09), w * 0.035, accentFill);
        break;
      case 'dumbbell':
        for (final hand in [handL, handR]) {
          canvas.drawLine(hand + Offset(-w * 0.07, 0), hand + Offset(w * 0.07, 0), ink);
          canvas.drawCircle(hand + Offset(-w * 0.07, 0), w * 0.04, pFill..color = const Color(0xFF334155));
          canvas.drawCircle(hand + Offset(w * 0.07, 0), w * 0.04, pFill..color = const Color(0xFF334155));
        }
        break;
      case 'magnifier':
        final mc = handR + Offset(w * 0.08, -h * 0.08);
        canvas.drawLine(handR, mc, ink);
        canvas.drawCircle(mc, w * 0.08, pFill..color = const Color(0xFFBAE6FD).withValues(alpha: 0.7));
        canvas.drawCircle(mc, w * 0.08, ink);
        break;
      case 'sword':
        canvas.drawLine(handR, handR + Offset(w * 0.16, -h * 0.22), pStroke..color = const Color(0xFF94A3B8)..strokeWidth = ink.strokeWidth * 1.4);
        canvas.drawLine(handR + Offset(-w * 0.02, -h * 0.04), handR + Offset(w * 0.08, -h * 0.01), pStroke..color = const Color(0xFFF59E0B)..strokeWidth = ink.strokeWidth * 1.2);
        break;
      case 'wand':
        final tip = handR + Offset(w * 0.16, -h * 0.14);
        canvas.drawLine(handR, tip, pStroke..color = const Color(0xFF78350F));
        canvas.drawCircle(tip, w * 0.045, pFill..color = const Color(0xFFFACC15));
        break;
      case 'trophy':
        final tc = handR + Offset(w * 0.02, -h * 0.08);
        canvas.drawCircle(tc, w * 0.08, pFill..color = const Color(0xFFFACC15));
        canvas.drawCircle(tc, w * 0.08, ink);
        break;
      case 'flag':
        final poleTop = handR + Offset(w * 0.04, -h * 0.24);
        canvas.drawLine(handR, poleTop, ink);
        final flagPath = Path()
          ..moveTo(poleTop.dx, poleTop.dy)
          ..lineTo(poleTop.dx + w * 0.18, poleTop.dy + h * 0.04)
          ..lineTo(poleTop.dx, poleTop.dy + h * 0.10)
          ..close();
        canvas.drawPath(flagPath, accentFill);
        canvas.drawPath(flagPath, ink);
        break;
      case 'box':
        final box = Rect.fromCenter(center: Offset((handL.dx + handR.dx) / 2, handL.dy - h * 0.04), width: w * 0.30, height: h * 0.16);
        canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(4)), pFill..color = const Color(0xFFD97706));
        canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(4)), ink);
        break;
      case 'ball':
        final bounce = math.sin(t * 3).abs() * h * 0.12;
        final bc = Offset(w * 0.85, h * 0.84 - bounce);
        canvas.drawCircle(bc, w * 0.09, accentFill);
        canvas.drawCircle(bc, w * 0.09, ink);
        break;
      case 'flower':
        final fc = handR + Offset(w * 0.04, -h * 0.10);
        canvas.drawLine(handR, fc, pStroke..color = const Color(0xFF10B981));
        canvas.drawCircle(fc, w * 0.06, pFill..color = const Color(0xFFEC4899));
        canvas.drawCircle(fc, w * 0.025, pFill..color = const Color(0xFFFACC15));
        break;
      default:
        // Tablet / phone / lantern / umbrella / camera / wrench genérico elegante
        final itemRect = Rect.fromCenter(center: handR + Offset(w * 0.04, -h * 0.03), width: w * 0.14, height: h * 0.11);
        canvas.drawRRect(RRect.fromRectAndRadius(itemRect, const Radius.circular(3.5)), accentFill);
        canvas.drawRRect(RRect.fromRectAndRadius(itemRect, const Radius.circular(3.5)), ink);
        break;
    }
  }

  void _drawFace(
    Canvas canvas,
    Offset c,
    double rx,
    double ry,
    double t,
    Paint ink,
    double strokeW,
  ) {
    final eyePaint = Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.fill;

    // Parpadeo natural cada ciclo
    final isBlinking =
        (phase > 0.88 && phase < 0.93) || (phase > 0.44 && phase < 0.47);
    final eyeY = c.dy - ry * 0.10;
    final eyeOffsetX = rx * 0.34;
    final eyeR = math.max(1.5, rx * 0.11);

    if (isBlinking || action == 'sleep') {
      canvas.drawLine(
        Offset(c.dx - eyeOffsetX - eyeR, eyeY),
        Offset(c.dx - eyeOffsetX + eyeR, eyeY),
        ink,
      );
      canvas.drawLine(
        Offset(c.dx + eyeOffsetX - eyeR, eyeY),
        Offset(c.dx + eyeOffsetX + eyeR, eyeY),
        ink,
      );
    } else if (action == 'laugh') {
      // Ojos felices arqueados ^ ^
      final lEye = Path()
        ..moveTo(c.dx - eyeOffsetX - eyeR * 1.2, eyeY + eyeR * 0.4)
        ..quadraticBezierTo(c.dx - eyeOffsetX, eyeY - eyeR * 1.2, c.dx - eyeOffsetX + eyeR * 1.2, eyeY + eyeR * 0.4);
      final rEye = Path()
        ..moveTo(c.dx + eyeOffsetX - eyeR * 1.2, eyeY + eyeR * 0.4)
        ..quadraticBezierTo(c.dx + eyeOffsetX, eyeY - eyeR * 1.2, c.dx + eyeOffsetX + eyeR * 1.2, eyeY + eyeR * 0.4);
      canvas.drawPath(lEye, ink);
      canvas.drawPath(rEye, ink);
    } else {
      final rEye = action == 'surprised' ? eyeR * 1.35 : eyeR;
      canvas.drawCircle(Offset(c.dx - eyeOffsetX, eyeY), rEye, eyePaint..isAntiAlias = true);
      canvas.drawCircle(Offset(c.dx + eyeOffsetX, eyeY), rEye, eyePaint..isAntiAlias = true);
      // Brillo suave en los ojos para acabado limpio sin bordes duros
      final shinePaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..isAntiAlias = true;
      canvas.drawCircle(Offset(c.dx - eyeOffsetX - rEye * 0.28, eyeY - rEye * 0.28), rEye * 0.34, shinePaint);
      canvas.drawCircle(Offset(c.dx + eyeOffsetX - rEye * 0.28, eyeY - rEye * 0.28), rEye * 0.34, shinePaint);
      // Cejas expresivas dinámicas según acción/emoción
      final browPaint = Paint()
        ..color = const Color(0xFF334155)
        ..strokeWidth = math.max(1.2, strokeW * 0.85)
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true;
      if (action == 'angry') {
        canvas.drawLine(Offset(c.dx - eyeOffsetX - rEye * 1.4, eyeY - rEye * 2.0), Offset(c.dx - eyeOffsetX + rEye * 1.1, eyeY - rEye * 1.1), browPaint);
        canvas.drawLine(Offset(c.dx + eyeOffsetX + rEye * 1.4, eyeY - rEye * 2.0), Offset(c.dx + eyeOffsetX - rEye * 1.1, eyeY - rEye * 1.1), browPaint);
      } else if (action == 'idea' || action == 'surprised' || action == 'celebrate' || action == 'cheer') {
        canvas.drawLine(Offset(c.dx - eyeOffsetX - rEye * 1.1, eyeY - rEye * 2.2), Offset(c.dx - eyeOffsetX + rEye * 1.1, eyeY - rEye * 2.4), browPaint);
        canvas.drawLine(Offset(c.dx + eyeOffsetX - rEye * 1.1, eyeY - rEye * 2.4), Offset(c.dx + eyeOffsetX + rEye * 1.1, eyeY - rEye * 2.2), browPaint);
      } else if (action == 'think' || action == 'shrug') {
        canvas.drawLine(Offset(c.dx - eyeOffsetX - rEye * 1.1, eyeY - rEye * 1.8), Offset(c.dx - eyeOffsetX + rEye * 1.0, eyeY - rEye * 1.8), browPaint);
        canvas.drawLine(Offset(c.dx + eyeOffsetX - rEye * 1.0, eyeY - rEye * 2.3), Offset(c.dx + eyeOffsetX + rEye * 1.1, eyeY - rEye * 1.9), browPaint);
      } else if (action == 'sad') {
        canvas.drawLine(Offset(c.dx - eyeOffsetX - rEye * 1.2, eyeY - rEye * 1.4), Offset(c.dx - eyeOffsetX + rEye * 1.0, eyeY - rEye * 2.0), browPaint);
        canvas.drawLine(Offset(c.dx + eyeOffsetX - rEye * 1.0, eyeY - rEye * 2.0), Offset(c.dx + eyeOffsetX + rEye * 1.2, eyeY - rEye * 1.4), browPaint);
      }
      // Pestañas sutiles y rubor amigable para variante femenina
      if (gender == 'female') {
        final lashPaint = Paint()
          ..color = const Color(0xFF1E293B)
          ..strokeWidth = math.max(1.1, strokeW * 0.55)
          ..strokeCap = StrokeCap.round
          ..isAntiAlias = true;
        canvas.drawLine(
          Offset(c.dx - eyeOffsetX - eyeR, eyeY - eyeR * 0.6),
          Offset(c.dx - eyeOffsetX - eyeR * 1.9, eyeY - eyeR * 1.35),
          lashPaint,
        );
        canvas.drawLine(
          Offset(c.dx + eyeOffsetX + eyeR, eyeY - eyeR * 0.6),
          Offset(c.dx + eyeOffsetX + eyeR * 1.9, eyeY - eyeR * 1.35),
          lashPaint,
        );
      }
    }

    if (gender == 'female') {
      final blushPaint = Paint()
        ..color = const Color(0xFFFDA4AF).withValues(alpha: 0.45);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(c.dx - rx * 0.54, c.dy + ry * 0.16),
          width: rx * 0.24,
          height: ry * 0.14,
        ),
        blushPaint,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(c.dx + rx * 0.54, c.dy + ry * 0.16),
          width: rx * 0.24,
          height: ry * 0.14,
        ),
        blushPaint,
      );
    }

    // Boca animada (hablando, feliz, pensando o triste)
    final mouthY = c.dy + ry * 0.34;
    final talking = isSpeaking || action == 'talk' || action == 'explain' || action == 'eat';

    if (talking) {
      final openH = ry * (0.10 + 0.16 * math.sin(t * 7).abs());
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(c.dx, mouthY),
          width: rx * 0.38,
          height: openH * 2,
        ),
        eyePaint..isAntiAlias = true,
      );
    } else if (action == 'surprised') {
      canvas.drawCircle(Offset(c.dx, mouthY), rx * 0.18, eyePaint..isAntiAlias = true);
    } else if (action == 'sad' || action == 'angry') {
      final path = Path()
        ..moveTo(c.dx - rx * 0.28, mouthY + ry * 0.14)
        ..quadraticBezierTo(
          c.dx,
          mouthY - ry * 0.10,
          c.dx + rx * 0.28,
          mouthY + ry * 0.14,
        );
      canvas.drawPath(path, ink);
    } else if (action == 'think' || action == 'sleep') {
      canvas.drawLine(
        Offset(c.dx - rx * 0.20, mouthY),
        Offset(c.dx + rx * 0.20, mouthY - (action == 'think' ? ry * 0.06 : 0)),
        ink,
      );
    } else {
      final smile = Path()
        ..moveTo(c.dx - rx * 0.32, mouthY - ry * 0.04)
        ..quadraticBezierTo(
          c.dx,
          mouthY + ry * (action == 'laugh' ? 0.36 : 0.28),
          c.dx + rx * 0.32,
          mouthY - ry * 0.04,
        );
      canvas.drawPath(smile, ink);
    }
  }

  void _drawRoleAccessories(
    Canvas canvas,
    Offset c,
    double rx,
    double ry,
    double t,
    Paint ink,
    Paint fillWhite,
    Paint fillAccent,
  ) {
    if (role == 'teacher' || role == 'scientist') {
      // Lentes redondos estilo profesor
      final eyeY = c.dy - ry * 0.10;
      final r = rx * 0.27;
      canvas.drawCircle(Offset(c.dx - rx * 0.34, eyeY), r, ink);
      canvas.drawCircle(Offset(c.dx + rx * 0.34, eyeY), r, ink);
      canvas.drawLine(
        Offset(c.dx - rx * 0.07, eyeY),
        Offset(c.dx + rx * 0.07, eyeY),
        ink,
      );
    } else if (role == 'student' && (gender != 'female' || hairStyle == 'cap')) {
      // Gorra casual (en masculino o cuando hairStyle == 'cap')
      final capPath = Path()
        ..addArc(
          Rect.fromCenter(
            center: Offset(c.dx, c.dy - ry * 0.42),
            width: rx * 1.95,
            height: ry * 1.25,
          ),
          math.pi,
          math.pi,
        );
      canvas.drawPath(capPath, fillAccent);
      canvas.drawPath(capPath, ink);
      canvas.drawLine(
        Offset(c.dx - rx * 0.96, c.dy - ry * 0.42),
        Offset(c.dx + rx * 1.28, c.dy - ry * 0.42),
        ink,
      );
    } else if (role == 'student' && gender == 'female') {
      // Diadema / vincha minimalista limpia
      final bandRect = Rect.fromCenter(
        center: Offset(c.dx, c.dy - ry * 0.36),
        width: rx * 1.88,
        height: ry * 1.24,
      );
      canvas.drawArc(
        bandRect,
        math.pi * 1.12,
        math.pi * 0.76,
        false,
        Paint()
          ..color = accentColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = ink.strokeWidth * 1.35
          ..strokeCap = StrokeCap.round,
      );
    } else if (role == 'graduate') {
      // Birrete académico
      final topY = c.dy - ry * 1.05;
      final cap = Path()
        ..moveTo(c.dx, topY - ry * 0.42)
        ..lineTo(c.dx + rx * 1.15, topY)
        ..lineTo(c.dx, topY + ry * 0.34)
        ..lineTo(c.dx - rx * 1.15, topY)
        ..close();
      canvas.drawPath(cap, fillAccent);
      canvas.drawPath(cap, ink);
      // Borla colgante
      canvas.drawLine(
        Offset(c.dx + rx * 0.95, topY + ry * 0.06),
        Offset(c.dx + rx * 1.02, topY + ry * 0.65),
        ink,
      );
    } else if (role == 'chef') {
      // Gorro de chef esponjoso
      final topY = c.dy - ry * 0.95;
      canvas.drawCircle(Offset(c.dx - rx * 0.42, topY - ry * 0.22), rx * 0.36, fillWhite);
      canvas.drawCircle(Offset(c.dx + rx * 0.42, topY - ry * 0.22), rx * 0.36, fillWhite);
      canvas.drawCircle(Offset(c.dx, topY - ry * 0.38), rx * 0.42, fillWhite);
      canvas.drawCircle(Offset(c.dx - rx * 0.42, topY - ry * 0.22), rx * 0.36, ink);
      canvas.drawCircle(Offset(c.dx + rx * 0.42, topY - ry * 0.22), rx * 0.36, ink);
      canvas.drawCircle(Offset(c.dx, topY - ry * 0.38), rx * 0.42, ink);
    } else if (role == 'artist') {
      // Boina francesa
      final beret = Rect.fromCenter(
        center: Offset(c.dx, c.dy - ry * 0.92),
        width: rx * 1.8,
        height: ry * 0.65,
      );
      canvas.drawOval(beret, fillAccent);
      canvas.drawOval(beret, ink);
    } else if (role == 'leader') {
      // Sombrero bicornio histórico (estilo Libertador / Simón Bolívar)
      final topY = c.dy - ry * 0.85;
      final hat = Path()
        ..moveTo(c.dx - rx * 1.25, topY + ry * 0.22)
        ..quadraticBezierTo(c.dx, topY - ry * 0.95, c.dx + rx * 1.25, topY + ry * 0.22)
        ..quadraticBezierTo(c.dx, topY - ry * 0.05, c.dx - rx * 1.25, topY + ry * 0.22)
        ..close();
      canvas.drawPath(hat, Paint()..color = const Color(0xFF1E293B));
      canvas.drawPath(hat, ink);
      // Escarapela dorada al centro del bicornio
      canvas.drawCircle(
        Offset(c.dx, topY - ry * 0.18),
        rx * 0.16,
        Paint()..color = const Color(0xFFF59E0B),
      );
    } else if (role == 'king') {
      // Corona dorada
      final topY = c.dy - ry * 0.96;
      final crown = Path()
        ..moveTo(c.dx - rx * 0.65, topY + ry * 0.10)
        ..lineTo(c.dx - rx * 0.72, topY - ry * 0.55)
        ..lineTo(c.dx - rx * 0.25, topY - ry * 0.15)
        ..lineTo(c.dx, topY - ry * 0.68)
        ..lineTo(c.dx + rx * 0.25, topY - ry * 0.15)
        ..lineTo(c.dx + rx * 0.72, topY - ry * 0.55)
        ..lineTo(c.dx + rx * 0.65, topY + ry * 0.10)
        ..close();
      canvas.drawPath(crown, Paint()..color = const Color(0xFFFACC15));
      canvas.drawPath(crown, ink);
    } else if (role == 'builder') {
      // Casco amarillo de ingeniero/constructor
      final helmet = Path()
        ..addArc(
          Rect.fromCenter(
            center: Offset(c.dx, c.dy - ry * 0.48),
            width: rx * 2.05,
            height: ry * 1.4,
          ),
          math.pi,
          math.pi,
        );
      canvas.drawPath(helmet, Paint()..color = const Color(0xFFFACC15));
      canvas.drawPath(helmet, ink);
      canvas.drawLine(
        Offset(c.dx - rx * 1.15, c.dy - ry * 0.48),
        Offset(c.dx + rx * 1.15, c.dy - ry * 0.48),
        ink,
      );
    } else if (role == 'astronaut') {
      // Casco espacial translúcido
      canvas.drawCircle(
        c,
        math.max(rx, ry) * 1.24,
        Paint()..color = const Color(0xFF38BDF8).withValues(alpha: 0.16),
      );
      canvas.drawCircle(c, math.max(rx, ry) * 1.24, ink);
    } else if (role == 'musician') {
      // Audífonos + nota musical flotando
      final band = Rect.fromCenter(
        center: Offset(c.dx, c.dy - ry * 0.12),
        width: rx * 2.1,
        height: ry * 2.1,
      );
      canvas.drawArc(band, math.pi, math.pi, false, ink);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(c.dx - rx * 1.02, c.dy), width: rx * 0.28, height: ry * 0.65),
          const Radius.circular(4),
        ),
        fillAccent,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(c.dx + rx * 1.02, c.dy), width: rx * 0.28, height: ry * 0.65),
          const Radius.circular(4),
        ),
        fillAccent,
      );
    } else if (role == 'doctor') {
      // Espejo frontal médico
      canvas.drawLine(
        Offset(c.dx - rx * 0.92, c.dy - ry * 0.55),
        Offset(c.dx + rx * 0.92, c.dy - ry * 0.55),
        ink,
      );
      canvas.drawCircle(
        Offset(c.dx, c.dy - ry * 0.58),
        rx * 0.22,
        Paint()..color = const Color(0xFFE2E8F0),
      );
      canvas.drawCircle(Offset(c.dx, c.dy - ry * 0.58), rx * 0.22, ink);
    } else if (role == 'ninja') {
      // Banda ninja con cinta ondeando
      final bandY = c.dy - ry * 0.42;
      canvas.drawLine(
        Offset(c.dx - rx * 0.96, bandY),
        Offset(c.dx + rx * 0.96, bandY),
        Paint()
          ..color = accentColor
          ..strokeWidth = ry * 0.28
          ..strokeCap = StrokeCap.round,
      );
      final tailWave = math.sin(t * 4) * ry * 0.22;
      final tail = Path()
        ..moveTo(c.dx - rx * 0.96, bandY)
        ..quadraticBezierTo(
          c.dx - rx * 1.45,
          bandY + tailWave,
          c.dx - rx * 1.75,
          bandY - tailWave * 0.8,
        );
      canvas.drawPath(
        tail,
        Paint()
          ..color = accentColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = ry * 0.22
          ..strokeCap = StrokeCap.round
          ..isAntiAlias = true,
      );
    } else if (role == 'wizard') {
      // Sombrero puntiagudo de mago
      final topY = c.dy - ry * 0.72;
      final hat = Path()
        ..moveTo(c.dx - rx * 1.15, topY + ry * 0.15)
        ..quadraticBezierTo(c.dx, topY - ry * 0.15, c.dx + rx * 1.15, topY + ry * 0.15)
        ..lineTo(c.dx + rx * 0.55, topY - ry * 0.02)
        ..lineTo(c.dx + rx * 0.12, topY - ry * 1.25)
        ..lineTo(c.dx - rx * 0.55, topY - ry * 0.02)
        ..close();
      canvas.drawPath(hat, fillAccent);
      canvas.drawPath(hat, ink);
    } else if (role == 'explorer' || role == 'farmer') {
      // Sombrero de ala ancha
      final brimY = c.dy - ry * 0.65;
      canvas.drawOval(Rect.fromCenter(center: Offset(c.dx, brimY), width: rx * 2.4, height: ry * 0.5), Paint()..color = const Color(0xFFD97706)..isAntiAlias = true);
      canvas.drawOval(Rect.fromCenter(center: Offset(c.dx, brimY), width: rx * 2.4, height: ry * 0.5), ink);
      canvas.drawArc(Rect.fromCenter(center: Offset(c.dx, brimY), width: rx * 1.4, height: ry * 1.1), math.pi, math.pi, true, Paint()..color = const Color(0xFFB45309)..isAntiAlias = true);
      canvas.drawArc(Rect.fromCenter(center: Offset(c.dx, brimY), width: rx * 1.4, height: ry * 1.1), math.pi, math.pi, false, ink);
    } else if (role == 'detective' || role == 'police' || role == 'pilot' || role == 'firefighter' || role == 'engineer') {
      final hatColor = switch (role) {
        'firefighter' => const Color(0xFFEF4444),
        'police' || 'pilot' => const Color(0xFF1E3A8A),
        'engineer' => const Color(0xFFF59E0B),
        _ => const Color(0xFF64748B),
      };
      final helmet = Path()
        ..addArc(
          Rect.fromCenter(center: Offset(c.dx, c.dy - ry * 0.48), width: rx * 2.0, height: ry * 1.35),
          math.pi,
          math.pi,
        );
      canvas.drawPath(helmet, Paint()..color = hatColor..isAntiAlias = true);
      canvas.drawPath(helmet, ink);
      canvas.drawLine(Offset(c.dx - rx * 1.1, c.dy - ry * 0.48), Offset(c.dx + rx * 1.15, c.dy - ry * 0.48), ink);
    } else if (role == 'pirate') {
      // Parche de pirata
      canvas.drawLine(Offset(c.dx - rx * 0.9, c.dy - ry * 0.35), Offset(c.dx + rx * 0.85, c.dy + ry * 0.05), ink);
      canvas.drawCircle(Offset(c.dx - rx * 0.34, c.dy - ry * 0.10), rx * 0.22, Paint()..color = const Color(0xFF0F172A)..isAntiAlias = true);
    } else if (role == 'gamer') {
      // Audífonos gamer luminosos
      final band = Rect.fromCenter(center: Offset(c.dx, c.dy - ry * 0.12), width: rx * 2.1, height: ry * 2.1);
      canvas.drawArc(band, math.pi, math.pi, false, ink);
      canvas.drawCircle(Offset(c.dx - rx * 1.0, c.dy), rx * 0.22, fillAccent);
      canvas.drawCircle(Offset(c.dx + rx * 1.0, c.dy), rx * 0.22, fillAccent);
    }
  }

  void _drawFloatingEffect(
    Canvas canvas,
    Offset c,
    double rx,
    double ry,
    double t,
    Color accent,
  ) {
    if (action == 'idea') {
      // Foco brillante palpitando arriba de la cabeza
      final bulbCenter = Offset(c.dx + rx * 0.95, c.dy - ry * 1.25);
      final pulse = 0.85 + 0.25 * math.sin(t * 4).abs();
      canvas.drawCircle(
        bulbCenter,
        rx * 0.34 * pulse,
        Paint()..color = const Color(0xFFF59E0B).withValues(alpha: 0.25),
      );
      canvas.drawCircle(
        bulbCenter,
        rx * 0.20,
        Paint()..color = const Color(0xFFF59E0B),
      );
    } else if (action == 'think') {
      // Burbujitas de pensamiento flotantes
      final floatY = math.sin(t * 2) * ry * 0.14;
      final p = Paint()..color = accent.withValues(alpha: 0.65);
      canvas.drawCircle(Offset(c.dx + rx * 0.85, c.dy - ry * 0.85 + floatY), rx * 0.09, p);
      canvas.drawCircle(Offset(c.dx + rx * 1.08, c.dy - ry * 1.20 - floatY), rx * 0.14, p);
    } else if (action == 'celebrate' || action == 'jump') {
      // Destellos de celebración
      final pulse = math.sin(t * 4).abs();
      final starPaint = Paint()
        ..color = const Color(0xFFF59E0B).withValues(alpha: 0.4 + 0.6 * pulse)
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true;
      for (final pos in [
        Offset(c.dx - rx * 1.2, c.dy - ry * 1.1),
        Offset(c.dx + rx * 1.2, c.dy - ry * 1.0),
      ]) {
        canvas.drawLine(pos + const Offset(-4, 0), pos + const Offset(4, 0), starPaint);
        canvas.drawLine(pos + const Offset(0, -4), pos + const Offset(0, 4), starPaint);
      }
    } else if (action == 'sleep') {
      // Burbujas / Z flotando suavemente
      final floatY = math.sin(t * 2) * ry * 0.16;
      final zPaint = Paint()
        ..color = const Color(0xFF6366F1).withValues(alpha: 0.75)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke
        ..isAntiAlias = true;
      final p = Offset(c.dx + rx * 0.95, c.dy - ry * 0.95 + floatY);
      final zPath = Path()
        ..moveTo(p.dx - 4, p.dy - 4)
        ..lineTo(p.dx + 4, p.dy - 4)
        ..lineTo(p.dx - 4, p.dy + 4)
        ..lineTo(p.dx + 4, p.dy + 4);
      canvas.drawPath(zPath, zPaint);
    } else if (action == 'love') {
      // Corazones flotando
      final floatY = math.sin(t * 3) * ry * 0.14;
      final hp = Offset(c.dx + rx * 0.98, c.dy - ry * 1.05 - floatY);
      final heart = Path()
        ..moveTo(hp.dx, hp.dy + 5)
        ..cubicTo(hp.dx - 7, hp.dy, hp.dx - 7, hp.dy - 6, hp.dx, hp.dy - 2)
        ..cubicTo(hp.dx + 7, hp.dy - 6, hp.dx + 7, hp.dy, hp.dx, hp.dy + 5);
      canvas.drawPath(heart, Paint()..color = const Color(0xFFF43F5E)..isAntiAlias = true);
    } else if (action == 'dance' || action == 'play_music') {
      // Nota musical flotando
      final floatY = math.sin(t * 4) * ry * 0.14;
      final np = Offset(c.dx + rx * 1.05, c.dy - ry * 1.0 + floatY);
      final notePaint = Paint()
        ..color = accent
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true;
      canvas.drawCircle(np, 3.2, notePaint..style = PaintingStyle.fill);
      canvas.drawLine(np + const Offset(3, 0), np + const Offset(3, -10), notePaint..style = PaintingStyle.stroke);
      canvas.drawLine(np + const Offset(3, -10), np + const Offset(8, -8), notePaint);
    } else if (action == 'angry') {
      // Vapor de enojo
      final puff = 0.7 + 0.3 * math.sin(t * 6).abs();
      canvas.drawCircle(
        Offset(c.dx + rx * 0.95, c.dy - ry * 1.05),
        rx * 0.22 * puff,
        Paint()..color = const Color(0xFFEF4444).withValues(alpha: 0.45)..isAntiAlias = true,
      );
    } else if (action == 'surprised') {
      // Signo de exclamación animado
      final ep = Offset(c.dx + rx * 0.98, c.dy - ry * 1.05);
      final exPaint = Paint()
        ..color = const Color(0xFFF59E0B)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true;
      canvas.drawLine(ep + const Offset(0, -7), ep + const Offset(0, 1), exPaint);
      canvas.drawCircle(ep + const Offset(0, 5), 1.5, exPaint..style = PaintingStyle.fill);
    }
  }

  /// Cabello trasero minimalista para variante femenina (`long`, `ponytail`, `bun`).
  void _drawFemaleBackHair(
    Canvas canvas,
    Offset c,
    double rx,
    double ry,
    double t,
    Paint ink,
    Paint fillAccent,
  ) {
    final hairFill = Paint()
      ..color = const Color(0xFF334155)
      ..style = PaintingStyle.fill;
    final style = hairStyle ?? 'long';
    final sway = math.sin(t * 2) * rx * 0.08;

    if (style == 'ponytail') {
      // Coleta lateral fluida con liga del color de acento
      final tieCenter = Offset(c.dx + rx * 0.92, c.dy - ry * 0.35);
      final tailPath = Path()
        ..moveTo(tieCenter.dx, tieCenter.dy)
        ..quadraticBezierTo(
          c.dx + rx * 1.65 + sway,
          c.dy - ry * 0.20,
          c.dx + rx * 1.38 + sway,
          c.dy + ry * 1.15,
        )
        ..quadraticBezierTo(
          c.dx + rx * 0.96 + sway * 0.5,
          c.dy + ry * 0.72,
          tieCenter.dx - rx * 0.12,
          tieCenter.dy + ry * 0.20,
        )
        ..close();
      canvas.drawPath(tailPath, hairFill);
      canvas.drawPath(tailPath, ink);
      canvas.drawCircle(tieCenter, rx * 0.16, fillAccent);
      canvas.drawCircle(tieCenter, rx * 0.16, ink);
    } else if (style == 'bun') {
      // Moño lateral elegante con cinta
      final bunCenter = Offset(c.dx + rx * 0.88, c.dy - ry * 0.65);
      canvas.drawCircle(bunCenter, rx * 0.40, hairFill);
      canvas.drawCircle(bunCenter, rx * 0.40, ink);
      canvas.drawCircle(
        Offset(c.dx + rx * 0.66, c.dy - ry * 0.48),
        rx * 0.14,
        fillAccent,
      );
    } else {
      // Melena larga limpia que enmarca la cabeza y llega a los hombros
      final longHair = Path()
        ..moveTo(c.dx - rx * 1.06, c.dy - ry * 0.10)
        ..quadraticBezierTo(
          c.dx - rx * 1.24 - sway * 0.5,
          c.dy + ry * 0.85,
          c.dx - rx * 0.82 - sway,
          c.dy + ry * 1.48,
        )
        ..quadraticBezierTo(
          c.dx,
          c.dy + ry * 1.22,
          c.dx + rx * 0.82 + sway,
          c.dy + ry * 1.48,
        )
        ..quadraticBezierTo(
          c.dx + rx * 1.24 + sway * 0.5,
          c.dy + ry * 0.85,
          c.dx + rx * 1.06,
          c.dy - ry * 0.10,
        )
        ..quadraticBezierTo(
          c.dx,
          c.dy - ry * 1.35,
          c.dx - rx * 1.06,
          c.dy - ry * 0.10,
        )
        ..close();
      canvas.drawPath(longHair, hairFill);
      canvas.drawPath(longHair, ink);
    }
  }

  /// Cabello frontal estilizado para variante femenina (flequillo curvo)
  /// y masculina (cabello corto estilizado o gorra).
  void _drawFrontHair(
    Canvas canvas,
    Offset c,
    double rx,
    double ry,
    Paint ink,
    Paint fillAccent,
  ) {
    if (role == 'chef' || role == 'graduate' || role == 'astronaut' || role == 'ninja') {
      return;
    }

    final hairFill = Paint()
      ..color = const Color(0xFF334155)
      ..style = PaintingStyle.fill;

    if (gender == 'female') {
      // Flequillo curvo suave sobre la frente
      final bangs = Path()
        ..moveTo(c.dx - rx * 0.96, c.dy - ry * 0.18)
        ..quadraticBezierTo(
          c.dx - rx * 0.88,
          c.dy - ry * 1.08,
          c.dx,
          c.dy - ry * 1.05,
        )
        ..quadraticBezierTo(
          c.dx + rx * 0.88,
          c.dy - ry * 1.08,
          c.dx + rx * 0.96,
          c.dy - ry * 0.18,
        )
        ..quadraticBezierTo(
          c.dx + rx * 0.35,
          c.dy - ry * 0.62,
          c.dx - rx * 0.15,
          c.dy - ry * 0.42,
        )
        ..quadraticBezierTo(
          c.dx - rx * 0.62,
          c.dy - ry * 0.42,
          c.dx - rx * 0.96,
          c.dy - ry * 0.18,
        )
        ..close();
      canvas.drawPath(bangs, hairFill);
      canvas.drawPath(bangs, ink);
    } else if (gender == 'male') {
      if (hairStyle == 'cap' && role != 'student') {
        final capPath = Path()
          ..addArc(
            Rect.fromCenter(
              center: Offset(c.dx, c.dy - ry * 0.42),
              width: rx * 1.95,
              height: ry * 1.25,
            ),
            math.pi,
            math.pi,
          );
        canvas.drawPath(capPath, fillAccent);
        canvas.drawPath(capPath, ink);
        canvas.drawLine(
          Offset(c.dx - rx * 0.96, c.dy - ry * 0.42),
          Offset(c.dx + rx * 1.26, c.dy - ry * 0.42),
          ink,
        );
      } else if (role != 'student') {
        // Cabello corto estilizado minimalista (copete limpio)
        final shortHair = Path()
          ..moveTo(c.dx - rx * 0.88, c.dy - ry * 0.38)
          ..quadraticBezierTo(
            c.dx - rx * 0.72,
            c.dy - ry * 1.15,
            c.dx + rx * 0.08,
            c.dy - ry * 1.08,
          )
          ..quadraticBezierTo(
            c.dx + rx * 0.62,
            c.dy - ry * 1.22,
            c.dx + rx * 0.88,
            c.dy - ry * 0.40,
          )
          ..quadraticBezierTo(
            c.dx + rx * 0.25,
            c.dy - ry * 0.72,
            c.dx - rx * 0.88,
            c.dy - ry * 0.38,
          )
          ..close();
        canvas.drawPath(shortHair, hairFill);
        canvas.drawPath(shortHair, ink);
      }
    }
  }

  /// Cabeza minimalista de avatar Robot (para preferencia `userAvatarGender == 'robot'`).
  void _drawRobotHead(
    Canvas canvas,
    Rect headRect,
    Offset c,
    double rx,
    double ry,
    double t,
    Paint ink,
    Paint fillWhite,
    Paint fillAccent,
  ) {
    // Antena superior animada
    final antTop = Offset(c.dx + math.sin(t * 2) * rx * 0.08, headRect.top - ry * 0.50);
    canvas.drawLine(Offset(c.dx, headRect.top), antTop, ink);
    canvas.drawCircle(antTop, rx * 0.16, fillAccent);
    canvas.drawCircle(antTop, rx * 0.16, ink);

    // Carcasa cuadrada redondeada
    final rrect = RRect.fromRectAndRadius(headRect, Radius.circular(rx * 0.38));
    canvas.drawRRect(rrect, fillWhite);
    canvas.drawRRect(rrect, ink);

    // Visor oscuro con ojos LED
    final visor = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(c.dx, c.dy - ry * 0.10),
        width: rx * 1.48,
        height: ry * 0.72,
      ),
      Radius.circular(rx * 0.22),
    );
    canvas.drawRRect(visor, Paint()..color = const Color(0xFF0F172A));

    final isBlinking =
        (phase > 0.88 && phase < 0.93) || (phase > 0.44 && phase < 0.47);
    final ledPaint = Paint()..color = const Color(0xFF38BDF8);
    final eyeY = c.dy - ry * 0.10;
    final eyeDx = rx * 0.34;
    if (isBlinking) {
      canvas.drawLine(
        Offset(c.dx - eyeDx - rx * 0.12, eyeY),
        Offset(c.dx - eyeDx + rx * 0.12, eyeY),
        Paint()
          ..color = const Color(0xFF38BDF8)
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        Offset(c.dx + eyeDx - rx * 0.12, eyeY),
        Offset(c.dx + eyeDx + rx * 0.12, eyeY),
        Paint()
          ..color = const Color(0xFF38BDF8)
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round,
      );
    } else {
      canvas.drawCircle(Offset(c.dx - eyeDx, eyeY), math.max(1.8, rx * 0.13), ledPaint);
      canvas.drawCircle(Offset(c.dx + eyeDx, eyeY), math.max(1.8, rx * 0.13), ledPaint);
    }

    // Sonrisa LED / boca parlante
    final mouthY = c.dy + ry * 0.45;
    if (isSpeaking || action == 'talk' || action == 'explain') {
      final hOpen = ry * (0.08 + 0.12 * math.sin(t * 7).abs());
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(c.dx, mouthY), width: rx * 0.54, height: hOpen * 2),
          const Radius.circular(3),
        ),
        fillAccent,
      );
    } else {
      canvas.drawLine(
        Offset(c.dx - rx * 0.28, mouthY),
        Offset(c.dx + rx * 0.28, mouthY),
        ink,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DoodleCharacterPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.role != role ||
        oldDelegate.action != action ||
        oldDelegate.gender != gender ||
        oldDelegate.hairStyle != hairStyle ||
        oldDelegate.prop != prop ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.flipX != flipX ||
        oldDelegate.isSpeaking != isSpeaking;
  }
}
