import 'package:material_ui/material_ui.dart';
import 'package:mafqud/core/presentation/widgets/app_shimmer.dart';
import 'package:mafqud/core/theme/app_dimens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';

/// A sleek shimmer skeleton loading placeholder for [PostCard].
class PostCardSkeleton extends StatelessWidget {
  const PostCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final screenWidth = MediaQuery.sizeOf(context).width;

    return Container(
      decoration: BoxDecoration(
        color: t.surfaceCard,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: t.borderSubtle, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: AppShimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image banner placeholder
            Container(
              height: 220,
              width: double.infinity,
              color: t.shimmerBase,
            ),

            // Content body placeholders
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title skeleton
                  AppShimmerBox(
                    width: screenWidth * 0.65,
                    height: 18,
                    borderRadius: 6,
                  ),
                  const SizedBox(height: 10),

                  // Location & date skeleton
                  Row(
                    children: [
                      const AppShimmerCircle(size: 16),
                      const SizedBox(width: 8),
                      AppShimmerBox(
                        width: screenWidth * 0.35,
                        height: 14,
                        borderRadius: 4,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Action bar placeholders
                  Row(
                    children: [
                      AppShimmerBox(
                        width: 60,
                        height: 32,
                        borderRadius: AppRadius.pill,
                      ),
                      const SizedBox(width: 10),
                      AppShimmerBox(
                        width: 60,
                        height: 32,
                        borderRadius: AppRadius.pill,
                      ),
                      const Spacer(),
                      const AppShimmerCircle(size: 32),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
