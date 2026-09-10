import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';

/// Two slowly-drifting, blurred gradient blobs behind the auth screens.
/// Purely decorative, `IgnorePointer`-wrapped so it never eats taps,
/// and driven entirely by [context.tokens] so it repaints for dark mode.
class AnimatedBlobBackdrop extends StatefulWidget {
  const AnimatedBlobBackdrop({super.key});

  @override
  State<AnimatedBlobBackdrop> createState() => _AnimatedBlobBackdropState();
}

class _AnimatedBlobBackdropState extends State<AnimatedBlobBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final wave = math.sin(_controller.value * 2 * math.pi);
          final wave2 = math.cos(_controller.value * 2 * math.pi);
          return Stack(
            children: [
              Positioned(
                top: -120 + (wave * 18),
                right: -90 + (wave2 * 14),
                child: _blob(t.gradientStart.withValues(alpha: 0.35), 260),
              ),
              Positioned(
                bottom: -100 + (wave2 * 16),
                left: -80 + (wave * 12),
                child: _blob(t.gradientEnd.withValues(alpha: 0.28), 220),
              ),
              Positioned(
                top: 220 + (wave * 10),
                left: -60,
                child: _blob(t.brandPrimaryLight.withValues(alpha: 0.16), 140),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _blob(Color color, double size) {
    return ClipRRect(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
    );
  }
}
