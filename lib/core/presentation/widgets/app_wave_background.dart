import 'package:material_ui/material_ui.dart';

/// Full-screen vector wave background matching Mafqud's light & dark theme.
///
/// Drawn entirely with [CustomPainter] inside a [RepaintBoundary] so it adds
/// zero image asset weight, stays razor-sharp at any resolution, and avoids
/// repainting while scrolling.
class AppWaveBackground extends StatelessWidget {
  const AppWaveBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(
            painter: _MafqudWavePainter(isDark: isDark),
            isComplex: false,
            willChange: false,
          ),
        ),
        child,
      ],
    );
  }
}

class _MafqudWavePainter extends CustomPainter {
  const _MafqudWavePainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final fullRect = Offset.zero & size;

    // 1. Crisp, high-clarity base gradient (pure white -> cool pearl in light,
    //    deep midnight sapphire in dark).
    final baseGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: isDark
          ? const [Color(0xFF020817), Color(0xFF041026), Color(0xFF030D20)]
          : const [Color(0xFFFFFFFF), Color(0xFFF8FBFF), Color(0xFFF3F7FF)],
    );
    canvas.drawRect(fullRect, Paint()..shader = baseGradient.createShader(fullRect));

    // 2. Soft top atmospheric glow
    final topGlowPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.72, -0.94),
        radius: 0.85,
        colors: isDark
            ? [
                const Color(0xFF1D63ED).withValues(alpha: 0.32),
                Colors.transparent,
              ]
            : [
                const Color(0xFFBFDBFE).withValues(alpha: 0.55),
                Colors.transparent,
              ],
      ).createShader(fullRect);
    canvas.drawRect(fullRect, topGlowPaint);

    // 3. Top overlapping flowing ribbon waves (upper edge sweeping right)
    final topWave1 = Path()
      ..moveTo(0, h * 0.082)
      ..cubicTo(
        w * 0.16,
        h * 0.132,
        w * 0.36,
        h * 0.140,
        w * 0.58,
        h * 0.078,
      )
      ..cubicTo(
        w * 0.74,
        h * 0.032,
        w * 0.87,
        h * 0.020,
        w,
        0,
      )
      ..lineTo(w, h * 0.072)
      ..cubicTo(
        w * 0.84,
        h * 0.102,
        w * 0.68,
        h * 0.142,
        w * 0.46,
        h * 0.145,
      )
      ..cubicTo(
        w * 0.24,
        h * 0.148,
        w * 0.10,
        h * 0.125,
        0,
        h * 0.110,
      )
      ..close();

    final topWave1Paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: isDark
            ? [
                const Color(0xFF0A2A66).withValues(alpha: 0.05),
                const Color(0xFF1D4ED8).withValues(alpha: 0.30),
                const Color(0xFF0EA5E9).withValues(alpha: 0.34),
              ]
            : [
                const Color(0xFFDBEAFE).withValues(alpha: 0.35),
                const Color(0xFF93C5FD).withValues(alpha: 0.44),
                const Color(0xFF3B82F6).withValues(alpha: 0.32),
              ],
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.22));
    canvas.drawPath(topWave1, topWave1Paint);

    final topWave2 = Path()
      ..moveTo(0, h * 0.120)
      ..cubicTo(
        w * 0.22,
        h * 0.172,
        w * 0.42,
        h * 0.095,
        w * 0.66,
        h * 0.044,
      )
      ..cubicTo(
        w * 0.80,
        h * 0.014,
        w * 0.91,
        h * 0.010,
        w,
        h * 0.004,
      )
      ..lineTo(w, 0)
      ..lineTo(w * 0.72, 0)
      ..cubicTo(
        w * 0.56,
        h * 0.024,
        w * 0.40,
        h * 0.084,
        w * 0.20,
        h * 0.100,
      )
      ..cubicTo(
        w * 0.10,
        h * 0.108,
        w * 0.04,
        h * 0.096,
        0,
        h * 0.090,
      )
      ..close();

    final topWave2Paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? [
                const Color(0xFF0A326E).withValues(alpha: 0.18),
                const Color(0xFF0284C7).withValues(alpha: 0.28),
                Colors.transparent,
              ]
            : [
                const Color(0xFFBFDBFE).withValues(alpha: 0.40),
                const Color(0xFF60A5FA).withValues(alpha: 0.28),
                const Color(0xFFFFFFFF).withValues(alpha: 0.05),
              ],
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.22));
    canvas.drawPath(topWave2, topWave2Paint);

    // Subtle crisp crest highlight on top wave
    final topCrestPath = Path()
      ..moveTo(0, h * 0.088)
      ..cubicTo(
        w * 0.22,
        h * 0.140,
        w * 0.44,
        h * 0.110,
        w * 0.68,
        h * 0.044,
      )
      ..cubicTo(
        w * 0.82,
        h * 0.010,
        w * 0.92,
        h * 0.006,
        w,
        0,
      );
    final topCrestPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..shader = LinearGradient(
        colors: isDark
            ? [
                Colors.transparent,
                const Color(0xFF38BDF8).withValues(alpha: 0.30),
                const Color(0xFF60A5FA).withValues(alpha: 0.44),
              ]
            : [
                const Color(0xFFFFFFFF).withValues(alpha: 0.35),
                const Color(0xFFFFFFFF).withValues(alpha: 0.95),
                const Color(0xFF60A5FA).withValues(alpha: 0.50),
              ],
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.16));
    canvas.drawPath(topCrestPath, topCrestPaint);

    // 4. Bottom sweeping wave (ocean-cyan glow in dark, bright sky-ice crest in light)
    final bottomGlowRect = Rect.fromLTWH(0, h * 0.74, w, h * 0.26);
    final bottomWaveGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.45, 0.80),
        radius: 0.95,
        colors: isDark
            ? [
                const Color(0xFF06B6D4).withValues(alpha: 0.34),
                const Color(0xFF0D9488).withValues(alpha: 0.24),
                Colors.transparent,
              ]
            : [
                const Color(0xFFDBEAFE).withValues(alpha: 0.58),
                const Color(0xFFEFF6FF).withValues(alpha: 0.35),
                Colors.transparent,
              ],
      ).createShader(bottomGlowRect);
    canvas.drawRect(bottomGlowRect, bottomWaveGlow);

    final bottomWave = Path()
      ..moveTo(0, h * 0.865)
      ..cubicTo(
        w * 0.24,
        h * 0.80,
        w * 0.46,
        h * 0.885,
        w * 0.72,
        h * 0.935,
      )
      ..cubicTo(
        w * 0.86,
        h * 0.96,
        w * 0.94,
        h * 0.945,
        w,
        h * 0.905,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    final bottomWavePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? [
                const Color(0xFF1D4ED8).withValues(alpha: 0.16),
                const Color(0xFF0D9488).withValues(alpha: 0.32),
                const Color(0xFF06B6D4).withValues(alpha: 0.22),
              ]
            : [
                const Color(0xFFDBEAFE).withValues(alpha: 0.48),
                const Color(0xFFFFFFFF).withValues(alpha: 0.90),
                const Color(0xFFBFDBFE).withValues(alpha: 0.44),
              ],
      ).createShader(bottomGlowRect);
    canvas.drawPath(bottomWave, bottomWavePaint);
  }

  @override
  bool shouldRepaint(covariant _MafqudWavePainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
