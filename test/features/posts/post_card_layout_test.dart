import 'package:flutter/cupertino.dart';
import 'package:flutter_localizations/flutter_localizations.dart' hide GlobalMaterialLocalizations;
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
import 'package:mafqud/features/posts/presentation/pages/create_post_page.dart';
import 'package:mafqud/features/posts/presentation/widgets/post_card.dart';
import 'package:mafqud/generated/l10n.dart';

void main() {
  testWidgets('only the report owner can open edit and delete actions', (
    tester,
  ) async {
    final post = ReportPost(
      id: 'post-owner-actions',
      ownerUid: 'owner-1',
      title: 'بلاغ تجريبي',
      body: '',
      category: PostCategory.people,
      status: PostStatus.missing,
      location: '',
      imageUrls: const ['https://example.com/report.jpg'],
      createdAt: DateTime(2026),
    );

    await _pumpPostCard(tester, post: post, userId: 'other-user');
    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Report post'), findsOneWidget);
    expect(find.text('Edit report'), findsNothing);
    expect(find.text('Delete report'), findsNothing);

    await _pumpPostCard(tester, post: post, userId: 'owner-1');
    final menuButton = find.byIcon(Icons.more_vert_rounded);
    expect(menuButton, findsOneWidget);

    await tester.tap(menuButton);
    await tester.pumpAndSettle();
    expect(find.text('تعديل البلاغ'), findsOneWidget);
    expect(find.text('حذف البلاغ'), findsOneWidget);

    await tester.tap(find.text('تعديل البلاغ'));
    await tester.pumpAndSettle();
    final editor = tester.widget<CreatePostPage>(find.byType(CreatePostPage));
    expect(editor.existingPost?.title, post.title);
    expect(editor.existingPost?.imageUrls, post.imageUrls);
  });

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

Future<void> _pumpPostCard(
  WidgetTester tester, {
  required ReportPost post,
  required String userId,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      key: ValueKey(userId),
      overrides: [
        isArabicProvider.overrideWith((ref) => true),
        supabaseUserStreamProvider.overrideWith(
          (ref) => Stream.value(
            AuthUser(
              id: userId,
              email: '$userId@example.com',
              emailVerified: true,
            ),
          ),
        ),
        savedPostIdsProvider.overrideWith(
          (ref) => Stream.value(const <String>[]),
        ),
        createPostControllerProvider.overrideWith(CreatePostController.new),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(child: PostCard(post: post)),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
