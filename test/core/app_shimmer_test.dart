import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mafqud/core/presentation/widgets/app_shimmer.dart';
import 'package:mafqud/core/theme/app_theme.dart';
import 'package:mafqud/features/posts/presentation/widgets/post_card_skeleton.dart';

void main() {
  group('AppShimmer and Skeleton Widget Tests', () {
    testWidgets('AppShimmer renders child properly in light theme', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: AppShimmer(
              child: AppShimmerBox(width: 100, height: 20),
            ),
          ),
        ),
      );

      expect(find.byType(AppShimmer), findsOneWidget);
      expect(find.byType(AppShimmerBox), findsOneWidget);
    });

    testWidgets('AppShimmer renders child properly in dark theme', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(
            body: AppShimmer(
              child: Column(
                children: [
                  AppShimmerBox(width: 200, height: 30),
                  AppShimmerCircle(size: 48),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.byType(AppShimmer), findsOneWidget);
      expect(find.byType(AppShimmerBox), findsOneWidget);
      expect(find.byType(AppShimmerCircle), findsOneWidget);
    });

    testWidgets('PostCardSkeleton renders full placeholder structure', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: PostCardSkeleton(),
            ),
          ),
        ),
      );

      expect(find.byType(PostCardSkeleton), findsOneWidget);
      expect(find.byType(AppShimmer), findsOneWidget);
      expect(find.byType(AppShimmerBox), findsWidgets);
      expect(find.byType(AppShimmerCircle), findsWidgets);
    });
  });
}
