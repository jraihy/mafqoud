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

    // 1. Base vertical gradient
    final baseGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: isDark
          ? const [Color(0xFF030B1A), Color(0xFF041026), Color(0xFF030C1E)]
          : const [Color(0xFFF6F9FF), Color(0xFFF2F6FE), Color(0xFFECF3FE)],
    );
    canvas.drawRect(fullRect, Paint()..shader = baseGradient.createShader(fullRect));

    // 2. Soft top atmospheric glow
    final topGlowPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.65, -0.92),
        radius: 0.9,
        colors: isDark
            ? [
                const Color(0xFF1E56A0).withValues(alpha: 0.28),
                Colors.transparent,
              ]
            : [
                const Color(0xFFBBD7FF).withValues(alpha: 0.48),
                Colors.transparent,
              ],
      ).createShader(fullRect);
    canvas.drawRect(fullRect, topGlowPaint);

    // 3. Top overlapping flowing ribbon waves (upper edge sweeping right)
    final topWave1 = Path()
      ..moveTo(0, h * 0.085)
      ..cubicTo(
        w * 0.16,
        h * 0.135,
        w * 0.34,
        h * 0.145,
        w * 0.56,
        h * 0.082,
      )
      ..cubicTo(
        w * 0.72,
        h * 0.036,
        w * 0.86,
        h * 0.025,
        w,
        0,
      )
      ..lineTo(w, h * 0.075)
      ..cubicTo(
        w * 0.84,
        h * 0.105,
        w * 0.68,
        h * 0.145,
        w * 0.46,
        h * 0.148,
      )
      ..cubicTo(
        w * 0.24,
        h * 0.15,
        w * 0.1,
        h * 0.13,
        0,
        h * 0.115,
      )
      ..close();

    final topWave1Paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: isDark
            ? [
                const Color(0xFF0A2A66).withValues(alpha: 0.04),
                const Color(0xFF124EA8).withValues(alpha: 0.26),
                const Color(0xFF1D6FE0).withValues(alpha: 0.34),
              ]
            : [
                const Color(0xFFCFE3FF).withValues(alpha: 0.22),
                const Color(0xFF9AC5FF).withValues(alpha: 0.38),
                const Color(0xFF7CB2FA).withValues(alpha: 0.34),
              ],
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.22));
    canvas.drawPath(topWave1, topWave1Paint);

    final topWave2 = Path()
      ..moveTo(0, h * 0.125)
      ..cubicTo(
        w * 0.22,
        h * 0.18,
        w * 0.42,
        h * 0.10,
        w * 0.66,
        h * 0.048,
      )
      ..cubicTo(
        w * 0.80,
        h * 0.018,
        w * 0.91,
        h * 0.012,
        w,
        h * 0.005,
      )
      ..lineTo(w, 0)
      ..lineTo(w * 0.72, 0)
      ..cubicTo(
        w * 0.56,
        h * 0.028,
        w * 0.40,
        h * 0.088,
        w * 0.20,
        h * 0.105,
      )
      ..cubicTo(
        w * 0.10,
        h * 0.112,
        w * 0.04,
        h * 0.10,
        0,
        h * 0.095,
      )
      ..close();

    final topWave2Paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? [
                const Color(0xFF0A326E).withValues(alpha: 0.16),
                const Color(0xFF0E6BA8).withValues(alpha: 0.24),
                Colors.transparent,
              ]
            : [
                const Color(0xFFD8E8FF).withValues(alpha: 0.32),
                const Color(0xFFB3D3FF).withValues(alpha: 0.30),
                const Color(0xFFEDF4FF).withValues(alpha: 0.08),
              ],
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.22));
    canvas.drawPath(topWave2, topWave2Paint);

    // Subtle crisp crest highlight on top wave
    final topCrestPath = Path()
      ..moveTo(0, h * 0.092)
      ..cubicTo(
        w * 0.22,
        h * 0.145,
        w * 0.44,
        h * 0.115,
        w * 0.68,
        h * 0.048,
      )
      ..cubicTo(
        w * 0.82,
        h * 0.012,
        w * 0.92,
        h * 0.008,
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
                const Color(0xFF38BDF8).withValues(alpha: 0.25),
                const Color(0xFF60A5FA).withValues(alpha: 0.38),
              ]
            : [
                const Color(0xFFFFFFFF).withValues(alpha: 0.25),
                const Color(0xFFFFFFFF).withValues(alpha: 0.85),
                const Color(0xFF93C5FD).withValues(alpha: 0.45),
              ],
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.16));
    canvas.drawPath(topCrestPath, topCrestPaint);

    // 4. Bottom sweeping wave (cyan-teal glow in dark, soft white-blue crest in light)
    final bottomGlowRect = Rect.fromLTWH(0, h * 0.72, w, h * 0.28);
    final bottomWaveGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.45, 0.78),
        radius: 0.95,
        colors: isDark
            ? [
                const Color(0xFF0E7490).withValues(alpha: 0.38),
                const Color(0xFF0B4F6C).withValues(alpha: 0.22),
                Colors.transparent,
              ]
            : [
                const Color(0xFFFFFFFF).withValues(alpha: 0.95),
                const Color(0xFFDCEBFF).withValues(alpha: 0.45),
                Colors.transparent,
              ],
      ).createShader(bottomGlowRect);
    canvas.drawRect(bottomGlowRect, bottomWaveGlow);

    final bottomWave = Path()
      ..moveTo(0, h * 0.86)
      ..cubicTo(
        w * 0.24,
        h * 0.79,
        w * 0.46,
        h * 0.88,
        w * 0.72,
        h * 0.93,
      )
      ..cubicTo(
        w * 0.86,
        h * 0.955,
        w * 0.94,
        h * 0.94,
        w,
        h * 0.90,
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
                const Color(0xFF0D9488).withValues(alpha: 0.28),
                const Color(0xFF0891B2).withValues(alpha: 0.20),
              ]
            : [
                const Color(0xFFE3EEFF).withValues(alpha: 0.50),
                const Color(0xFFFFFFFF).withValues(alpha: 0.88),
                const Color(0xFFDCEBFF).withValues(alpha: 0.58),
              ],
      ).createShader(bottomGlowRect);
    canvas.drawPath(bottomWave, bottomWavePaint);
  }

  @override
  bool shouldRepaint(covariant _MafqudWavePainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
