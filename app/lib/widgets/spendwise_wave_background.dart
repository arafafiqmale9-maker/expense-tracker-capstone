import 'package:flutter/material.dart';

class SpendWiseWaveBackground extends StatelessWidget {
  const SpendWiseWaveBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox.expand(
        child: CustomPaint(painter: _SpendWiseWavePainter()),
      ),
    );
  }
}

class _SpendWiseWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    void drawWave(Path path, Color color, {Color? gradientEnd}) {
      final paint = Paint()
        ..isAntiAlias = true
        ..style = PaintingStyle.fill;

      if (gradientEnd != null) {
        paint.shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, gradientEnd],
        ).createShader(Offset.zero & size);
      } else {
        paint.color = color;
      }

      canvas.drawPath(path, paint);
    }

    // TOP: pale green background wave.
    final topBack = Path()
      ..moveTo(w * 0.22, 0)
      ..cubicTo(w * 0.44, h * 0.045, w * 0.62, h * 0.025, w, h * 0.105)
      ..lineTo(w, 0)
      ..close();

    drawWave(
      topBack,
      const Color(0xFFBCE6BC),
      gradientEnd: const Color(0xFF66C777),
    );

    // TOP: middle green wave.
    final topMiddle = Path()
      ..moveTo(w * 0.43, 0)
      ..cubicTo(w * 0.62, h * 0.025, w * 0.72, h * 0.055, w, h * 0.065)
      ..lineTo(w, 0)
      ..close();

    drawWave(
      topMiddle,
      const Color(0xFF4CAF50),
      gradientEnd: const Color(0xFF16813A),
    );

    // TOP: dark green wave.
    final topFront = Path()
      ..moveTo(w * 0.68, 0)
      ..cubicTo(w * 0.80, h * 0.018, w * 0.90, h * 0.018, w, h * 0.030)
      ..lineTo(w, 0)
      ..close();

    drawWave(
      topFront,
      const Color(0xFF0B5D2A),
      gradientEnd: const Color(0xFF06451F),
    );

    // BOTTOM: light green wave.
    final bottomBack = Path()
      ..moveTo(0, h * 0.905)
      ..cubicTo(w * 0.25, h * 0.875, w * 0.34, h * 0.985, w * 0.55, h * 0.955)
      ..cubicTo(w * 0.78, h * 0.915, w * 0.88, h * 0.985, w, h * 0.965)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    drawWave(
      bottomBack,
      const Color(0xFF9AD9A2),
      gradientEnd: const Color(0xFFC8E8CA),
    );

    // BOTTOM: bright green wave.
    final bottomMiddle = Path()
      ..moveTo(0, h * 0.935)
      ..cubicTo(w * 0.18, h * 0.925, w * 0.30, h * 0.995, w * 0.51, h * 0.990)
      ..cubicTo(w * 0.70, h * 0.980, w * 0.85, h * 0.960, w, h * 0.985)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    drawWave(
      bottomMiddle,
      const Color(0xFF51BD68),
      gradientEnd: const Color(0xFF168C3A),
    );

    // BOTTOM: dark green foreground wave.
    final bottomFront = Path()
      ..moveTo(0, h * 0.975)
      ..cubicTo(w * 0.22, h * 0.950, w * 0.45, h * 1.020, w * 0.70, h * 0.995)
      ..cubicTo(w * 0.85, h * 0.985, w * 0.95, h * 0.990, w, h * 0.975)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    drawWave(
      bottomFront,
      const Color(0xFF0D6B2D),
      gradientEnd: const Color(0xFF03451E),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}
