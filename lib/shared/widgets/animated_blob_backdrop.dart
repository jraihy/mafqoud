import 'package:material_ui/material_ui.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';

/// A subtle, high-performance ambient wash behind the auth screens.
/// Replaces generic, CPU-heavy floating AI blobs with a clean, dignified surface
/// that matches the humanitarian identity of Mafqud.
class AnimatedBlobBackdrop extends StatelessWidget {
  const AnimatedBlobBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0.7, -0.7),
            radius: 1.1,
            colors: [
              t.brandPrimary.withValues(alpha: 0.08),
              t.surfaceBase.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.75],
          ),
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}
