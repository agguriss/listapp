part of '../main.dart';

class SplashScreen extends StatelessWidget {
  final double progress;

  const SplashScreen({super.key, required this.progress});

  @override
  Widget build(BuildContext context) {
    final checkProgress = const Interval(
      0.30,
      0.55,
      curve: Curves.easeOutBack,
    ).transform(progress);

    return ColoredBox(
      color: splashBackground,

      child: Center(
        child: Semantics(
          label: appName,

          child: CustomPaint(
            size: const Size(splashLogoSize, splashLogoSize),

            painter: SplashLogoPainter(checkScale: checkProgress),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════
// SPLASH SCREEN LOGO
// ═══════════════════════════════════════

class SplashLogoPainter extends CustomPainter {
  final double checkScale;

  const SplashLogoPainter({required this.checkScale});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();

    canvas.scale(size.width / 120, size.height / 120);

    // LETTER P

    final pPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    final pPath = Path()
      ..moveTo(37, 88)
      ..lineTo(37, 32)
      ..lineTo(60, 32)
      ..cubicTo(88, 32, 88, 65, 60, 65)
      ..lineTo(37, 65);

    canvas.drawPath(pPath, pPaint);

    // CHECKMARK

    if (checkScale > 0) {
      final checkPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true;

      final checkPath = Path()
        ..moveTo(60, 83)
        ..lineTo(70, 93)
        ..lineTo(92, 71);

      canvas.save();

      canvas.translate(76, 82);
      canvas.scale(checkScale, checkScale);
      canvas.translate(-76, -82);

      canvas.drawPath(checkPath, checkPaint);

      canvas.restore();
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant SplashLogoPainter oldDelegate) {
    return oldDelegate.checkScale != checkScale;
  }
}
