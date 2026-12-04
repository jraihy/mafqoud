import 'package:flutter_localizations/flutter_localizations.dart' hide GlobalMaterialLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mafqud/core/models/post_category.dart';
import 'package:mafqud/core/models/post_status.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/theme/app_theme.dart';
import 'package:mafqud/features/posts/application/posts_providers.dart';
import 'package:mafqud/features/posts/presentation/pages/create_post_page.dart';
import 'package:mafqud/generated/l10n.dart';

void main() {
  testWidgets('audience and status details are revealed on demand', (
    tester,
  ) async {
    await _pumpCreatePostPage(tester);

    expect(find.text('العام'), findsNothing);
    expect(find.text('موجود'), findsNothing);

    await tester.tap(find.text('نطاق نشر البلاغ'));
    await tester.pumpAndSettle();
    expect(find.text('العام'), findsOneWidget);

    await tester.tap(find.text('حالة البلاغ'));
    await tester.pumpAndSettle();
    expect(find.text('موجود'), findsOneWidget);
  });

  testWidgets('community reports show their audience summary while collapsed', (
    tester,
  ) async {
    await _pumpCreatePostPage(tester, communityId: 'community-1');

    expect(find.text('داخل مجتمع محدد'), findsOneWidget);
    expect(find.text('العام'), findsNothing);

    await tester.tap(find.text('نطاق نشر البلاغ'));
    await tester.pumpAndSettle();
    expect(find.text('مجتمع معين'), findsOneWidget);
  });
}

Future<void> _pumpCreatePostPage(
  WidgetTester tester, {
  String? communityId,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        isArabicProvider.overrideWith((ref) => true),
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
        home: CreatePostPage(
          postStatus: PostStatus.missing,
          category: PostCategory.people,
          communityId: communityId,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
