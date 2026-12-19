import 'package:flutter/cupertino.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mafqud/core/models/post_category.dart';
import 'package:mafqud/core/models/post_status.dart';
import 'package:mafqud/core/models/report_post.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/theme/app_theme.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/auth/domain/auth_user.dart';
import 'package:mafqud/features/posts/application/posts_providers.dart';
import 'package:mafqud/features/posts/presentation/widgets/post_card.dart';

void main() {
  testWidgets('reporter and report details appear above the full image', (
    tester,
  ) async {
    final post = ReportPost(
      id: 'post-1',
      ownerUid: 'user-1',
      title: 'بلاغ تجريبي',
      body: 'تفاصيل البلاغ',
      category: PostCategory.people,
      status: PostStatus.missing,
      location: 'القاهرة',
      imageUrls: const ['https://example.com/report.jpg'],
      createdAt: DateTime(2026),
      reporterName: 'أحمد محمد',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isArabicProvider.overrideWith((ref) => true),
          supabaseUserStreamProvider.overrideWith(
            (ref) => Stream<AuthUser?>.value(null),
          ),
          savedPostIdsProvider.overrideWith(
            (ref) => Stream.value(const <String>[]),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: SingleChildScrollView(child: PostCard(post: post)),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final reporter = find.text('أحمد محمد');
    final title = find.text('بلاغ تجريبي');
    final image = find.byType(Image);

    expect(reporter, findsOneWidget);
    expect(title, findsOneWidget);
    expect(image, findsOneWidget);
    final card = tester.getRect(find.byType(ClipRRect));
    expect(tester.getCenter(reporter).dx, greaterThan(card.center.dx));
    expect(
      tester.getTopLeft(reporter).dy,
      lessThan(tester.getTopLeft(title).dy),
    );
    expect(tester.getTopLeft(title).dy, lessThan(tester.getTopLeft(image).dy));
    expect(tester.widget<Image>(image).fit, BoxFit.cover);
    expect(
      tester.getTopLeft(find.byIcon(CupertinoIcons.bookmark)).dy,
      greaterThan(tester.getTopLeft(image).dy),
    );
  });
}
