import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';

/// A theme-aware shimmer effect wrapper that automatically uses
/// `context.tokens.shimmerBase` and `context.tokens.shimmerHighlight`
/// to guarantee seamless light and dark mode support.
class AppShimmer extends StatelessWidget {
  const AppShimmer({
    super.key,
    required this.child,
    this.baseColor,
    this.highlightColor,
  });

  final Widget child;
  final Color? baseColor;
  final Color? highlightColor;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Skeletonizer(
      enabled: true,
      effect: ShimmerEffect(
        baseColor: baseColor ?? t.shimmerBase,
        highlightColor: highlightColor ?? t.shimmerHighlight,
        duration: const Duration(milliseconds: 1600),
      ),
      containersColor: baseColor ?? t.shimmerBase,
      enableSwitchAnimation: true,
      child: child,
    );
  }
}

/// A standard rounded rectangular skeleton block for loading placeholders.
class AppShimmerBox extends StatelessWidget {
  const AppShimmerBox({
    super.key,
    this.width,
    this.height = 16,
    this.borderRadius = 8,
    this.color,
  });

  final double? width;
  final double height;
  final double borderRadius;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color ?? t.shimmerBase,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

/// A circular skeleton block for avatars and action button placeholders.
class AppShimmerCircle extends StatelessWidget {
  const AppShimmerCircle({super.key, this.size = 40, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color ?? t.shimmerBase,
        shape: BoxShape.circle,
      ),
    );
  }
}
