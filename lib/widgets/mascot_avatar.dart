import 'dart:math' as math;
import 'package:flutter/material.dart';

enum MascotMood { happy, sleepy, ringing, celebrating, focused }

class MascotAvatar extends StatefulWidget {
  final double size;
  final MascotMood mood;
  final bool animate;

  const MascotAvatar({
    Key? key,
    this.size = 100,
    this.mood = MascotMood.happy,
    this.animate = true,
  }) : super(key: key);

  @override
  State<MascotAvatar> createState() => _MascotAvatarState();
}

class _MascotAvatarState extends State<MascotAvatar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _bounceAnimation;
  late Animation<double> _shakeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(
        milliseconds: widget.mood == MascotMood.ringing ? 600 : 2000,
      ),
    );

    _bounceAnimation = Tween<double>(
      begin: -4.0,
      end: 4.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    _shakeAnimation = Tween<double>(
      begin: -0.06,
      end: 0.06,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticIn));

    if (widget.animate) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant MascotAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood != widget.mood) {
      _controller.duration = Duration(
        milliseconds: widget.mood == MascotMood.ringing ? 400 : 2000,
      );
      if (widget.animate && !_controller.isAnimating) {
        _controller.repeat(reverse: true);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        double offsetY = widget.animate && widget.mood != MascotMood.ringing
            ? _bounceAnimation.value
            : 0;
        double rotation = widget.animate && widget.mood == MascotMood.ringing
            ? _shakeAnimation.value
            : 0;

        return Transform.translate(
          offset: Offset(0, offsetY),
          child: Transform.rotate(
            angle: rotation,
            child: CustomPaint(
              size: Size(widget.size, widget.size),
              painter: _MascotPainter(mood: widget.mood),
            ),
          ),
        );
      },
    );
  }
}

class _MascotPainter extends CustomPainter {
  final MascotMood mood;

  _MascotPainter({required this.mood});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.40;

    // Outer glow / ringing waves
    if (mood == MascotMood.ringing) {
      final wavePaint = Paint()
        ..color = const Color(0xFFFF5E8A).withOpacity(0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.035;

      canvas.drawCircle(center, radius * 1.25, wavePaint);

      final outerWave = Paint()
        ..color = const Color(0xFF7B61FF).withOpacity(0.2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.025;
      canvas.drawCircle(center, radius * 1.4, outerWave);
    }

    // Alarm Clock Bells / Ears (Left and Right)
    final bellPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF9D86FF), Color(0xFF6B46C1)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    final bellOutline = Paint()
      ..color = const Color(0xFF4C1D95)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.025;

    // Left Bell
    final leftBellCenter = Offset(
      center.dx - radius * 0.75,
      center.dy - radius * 0.75,
    );
    canvas.drawCircle(leftBellCenter, radius * 0.32, bellPaint);
    canvas.drawCircle(leftBellCenter, radius * 0.32, bellOutline);

    // Right Bell
    final rightBellCenter = Offset(
      center.dx + radius * 0.75,
      center.dy - radius * 0.75,
    );
    canvas.drawCircle(rightBellCenter, radius * 0.32, bellPaint);
    canvas.drawCircle(rightBellCenter, radius * 0.32, bellOutline);

    // Clock Feet (Little angled legs at bottom)
    final footPaint = Paint()
      ..color = const Color(0xFF6D28D9)
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center.dx - radius * 0.55, center.dy + radius * 0.95),
          width: size.width * 0.09,
          height: size.height * 0.16,
        ),
        Radius.circular(size.width * 0.04),
      ),
      footPaint,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center.dx + radius * 0.55, center.dy + radius * 0.95),
          width: size.width * 0.09,
          height: size.height * 0.16,
        ),
        Radius.circular(size.width * 0.04),
      ),
      footPaint,
    );

    // Main Clock Body Gradient
    final bodyPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFA78BFA), Color(0xFF7C3AED), Color(0xFF5B21B6)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    // Shadow
    canvas.drawCircle(
      center.translate(0, 4),
      radius,
      Paint()
        ..color = Colors.black.withOpacity(0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    // Body
    canvas.drawCircle(center, radius, bodyPaint);

    // Clock Face (Inner circle in lighter pastel purple)
    final facePaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFEDE9FE), Color(0xFFDDD6FE)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromCircle(center: center, radius: radius * 0.82));

    canvas.drawCircle(center, radius * 0.82, facePaint);

    // Blushing Pink Cheeks
    final cheekPaint = Paint()
      ..color = const Color(0xFFFF85A1).withOpacity(0.65)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(center.dx - radius * 0.52, center.dy + radius * 0.15),
      radius * 0.16,
      cheekPaint,
    );
    canvas.drawCircle(
      Offset(center.dx + radius * 0.52, center.dy + radius * 0.15),
      radius * 0.16,
      cheekPaint,
    );

    // Eyes and Expression
    final eyePaint = Paint()
      ..color = const Color(0xFF2E1065)
      ..style = PaintingStyle.fill;

    final eyeGlintPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final mouthPaint = Paint()
      ..color = const Color(0xFF2E1065)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = size.width * 0.035;

    switch (mood) {
      case MascotMood.sleepy:
        // Closed sleepy curved eyes
        final leftEyePath = Path()
          ..moveTo(center.dx - radius * 0.50, center.dy - radius * 0.1)
          ..quadraticBezierTo(
            center.dx - radius * 0.35,
            center.dy - radius * 0.25,
            center.dx - radius * 0.20,
            center.dy - radius * 0.1,
          );
        canvas.drawPath(leftEyePath, mouthPaint);

        final rightEyePath = Path()
          ..moveTo(center.dx + radius * 0.20, center.dy - radius * 0.1)
          ..quadraticBezierTo(
            center.dx + radius * 0.35,
            center.dy - radius * 0.25,
            center.dx + radius * 0.50,
            center.dy - radius * 0.1,
          );
        canvas.drawPath(rightEyePath, mouthPaint);

        // Small sleepy mouth "o"
        canvas.drawCircle(
          Offset(center.dx, center.dy + radius * 0.25),
          radius * 0.08,
          eyePaint,
        );
        break;

      case MascotMood.ringing:
        // Squeezed laughing/winking eyes > <
        final leftRingEye = Path()
          ..moveTo(center.dx - radius * 0.50, center.dy - radius * 0.22)
          ..lineTo(center.dx - radius * 0.25, center.dy - radius * 0.08)
          ..lineTo(center.dx - radius * 0.50, center.dy + radius * 0.06);
        canvas.drawPath(leftRingEye, mouthPaint);

        final rightRingEye = Path()
          ..moveTo(center.dx + radius * 0.50, center.dy - radius * 0.22)
          ..lineTo(center.dx + radius * 0.25, center.dy - radius * 0.08)
          ..lineTo(center.dx + radius * 0.50, center.dy + radius * 0.06);
        canvas.drawPath(rightRingEye, mouthPaint);

        // Open happy singing mouth with pink tongue
        final mouthRect = Rect.fromCenter(
          center: Offset(center.dx, center.dy + radius * 0.28),
          width: radius * 0.55,
          height: radius * 0.35,
        );
        final openMouthPath = Path()
          ..moveTo(mouthRect.left, mouthRect.top)
          ..lineTo(mouthRect.right, mouthRect.top)
          ..arcTo(mouthRect, 0, math.pi, false)
          ..close();
        canvas.drawPath(openMouthPath, eyePaint);

        // Tongue
        canvas.save();
        canvas.clipPath(openMouthPath);
        final tonguePaint = Paint()..color = const Color(0xFFFF5E8A);
        canvas.drawCircle(
          Offset(center.dx, mouthRect.bottom + radius * 0.05),
          radius * 0.22,
          tonguePaint,
        );
        canvas.restore();
        break;

      case MascotMood.celebrating:
        // Big star glint eyes
        _drawStar(
          canvas,
          Offset(center.dx - radius * 0.35, center.dy - radius * 0.1),
          radius * 0.2,
          const Color(0xFFFFB300),
        );
        _drawStar(
          canvas,
          Offset(center.dx + radius * 0.35, center.dy - radius * 0.1),
          radius * 0.2,
          const Color(0xFFFFB300),
        );

        // Big smile
        final smilePath = Path()
          ..moveTo(center.dx - radius * 0.3, center.dy + radius * 0.18)
          ..quadraticBezierTo(
            center.dx,
            center.dy + radius * 0.45,
            center.dx + radius * 0.3,
            center.dy + radius * 0.18,
          );
        canvas.drawPath(smilePath, mouthPaint);
        break;

      case MascotMood.focused:
        // Determined anime eyes
        canvas.drawCircle(
          Offset(center.dx - radius * 0.35, center.dy - radius * 0.08),
          radius * 0.14,
          eyePaint,
        );
        canvas.drawCircle(
          Offset(center.dx + radius * 0.35, center.dy - radius * 0.08),
          radius * 0.14,
          eyePaint,
        );
        canvas.drawCircle(
          Offset(center.dx - radius * 0.32, center.dy - radius * 0.12),
          radius * 0.05,
          eyeGlintPaint,
        );
        canvas.drawCircle(
          Offset(center.dx + radius * 0.38, center.dy - radius * 0.12),
          radius * 0.05,
          eyeGlintPaint,
        );

        // Confident smirk
        final smirk = Path()
          ..moveTo(center.dx - radius * 0.15, center.dy + radius * 0.22)
          ..quadraticBezierTo(
            center.dx + radius * 0.1,
            center.dy + radius * 0.32,
            center.dx + radius * 0.3,
            center.dy + radius * 0.16,
          );
        canvas.drawPath(smirk, mouthPaint);
        break;

      case MascotMood.happy:
        // Big sparkling kawaii eyes
        canvas.drawCircle(
          Offset(center.dx - radius * 0.35, center.dy - radius * 0.08),
          radius * 0.15,
          eyePaint,
        );
        canvas.drawCircle(
          Offset(center.dx + radius * 0.35, center.dy - radius * 0.08),
          radius * 0.15,
          eyePaint,
        );

        // Eye highlights
        canvas.drawCircle(
          Offset(center.dx - radius * 0.38, center.dy - radius * 0.12),
          radius * 0.055,
          eyeGlintPaint,
        );
        canvas.drawCircle(
          Offset(center.dx + radius * 0.32, center.dy - radius * 0.12),
          radius * 0.055,
          eyeGlintPaint,
        );
        canvas.drawCircle(
          Offset(center.dx - radius * 0.30, center.dy - radius * 0.04),
          radius * 0.025,
          eyeGlintPaint,
        );
        canvas.drawCircle(
          Offset(center.dx + radius * 0.40, center.dy - radius * 0.04),
          radius * 0.025,
          eyeGlintPaint,
        );

        // Sweet smile
        final smile = Path()
          ..moveTo(center.dx - radius * 0.25, center.dy + radius * 0.16)
          ..quadraticBezierTo(
            center.dx,
            center.dy + radius * 0.36,
            center.dx + radius * 0.25,
            center.dy + radius * 0.16,
          );
        canvas.drawPath(smile, mouthPaint);
        break;
    }
  }

  void _drawStar(Canvas canvas, Offset center, double size, Color color) {
    final paint = Paint()..color = color;
    final path = Path();
    for (int i = 0; i < 5; i++) {
      double angle = -math.pi / 2 + i * 2 * math.pi / 5;
      double x = center.dx + size * math.cos(angle);
      double y = center.dy + size * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      double innerAngle = angle + math.pi / 5;
      double ix = center.dx + (size * 0.45) * math.cos(innerAngle);
      double iy = center.dy + (size * 0.45) * math.sin(innerAngle);
      path.lineTo(ix, iy);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _MascotPainter oldDelegate) {
    return oldDelegate.mood != mood;
  }
}
