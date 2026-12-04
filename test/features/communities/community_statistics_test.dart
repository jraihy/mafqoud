import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mafqud/core/models/post_category.dart';
import 'package:mafqud/core/models/post_status.dart';
import 'package:mafqud/core/models/report_post.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/theme/app_theme.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/communities/application/communities_providers.dart';
import 'package:mafqud/features/communities/domain/community.dart';
import 'package:mafqud/features/communities/presentation/pages/community_statistics_page.dart';
import 'package:mafqud/features/posts/application/posts_providers.dart';

Community _community(String id, int members) => Community(
  id: id,
  name: 'Community $id',
  description: '',
  creatorUid: 'creator',
  adminUids: const [],
  memberCount: members,
  createdAt: DateTime(2026, 1, 1),
);

ReportPost _post(
  String id,
  PostStatus status, {
  PostResolution resolution = PostResolution.open,
}) => ReportPost(
  id: id,
  ownerUid: 'member',
  title: id,
  body: '',
  category: PostCategory.people,
  status: status,
  location: '',
  imageUrls: const [],
  createdAt: DateTime(2026, 1, 1),
  resolution: resolution,
  communityId: 'community-1',
  audience: PostAudience.community,
);

void main() {
  testWidgets('community overview aggregates only community metrics', (
    tester,
  ) async {
    final communities = [_community('1', 5), _community('2', 8)];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isArabicProvider.overrideWith((ref) => true),
          allCommunitiesStreamProvider.overrideWith(
            (ref) => Stream.value(communities),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const CommunitiesStatisticsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2'), findsOneWidget);
    expect(find.text('13'), findsOneWidget);
    expect(find.text('Community 1'), findsOneWidget);
    expect(find.text('Community 2'), findsOneWidget);
    expect(find.text('إجمالي البلاغات'), findsNothing);
  });

  testWidgets('community statistics count reports within that community', (
    tester,
  ) async {
    final community = _community('community-1', 5);
    final posts = [
      _post('missing', PostStatus.missing),
      _post('found', PostStatus.found, resolution: PostResolution.resolved),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isArabicProvider.overrideWith((ref) => true),
          communityByIdProvider.overrideWith(
            (ref, id) => Stream.value(community),
          ),
          joinedCommunityIdsProvider.overrideWith(
            (ref) => Stream.value({'community-1'}),
          ),
          supabaseUserStreamProvider.overrideWith((ref) => Stream.value(null)),
          postsForCommunityProvider.overrideWith(
            (ref, id) => Stream.value(posts),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const CommunityStatisticsPage(communityId: 'community-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('إجمالي البلاغات'), findsOneWidget);
    expect(find.text('مفقود'), findsOneWidget);
    expect(find.text('موجود'), findsOneWidget);
    expect(find.text('تم الحل'), findsOneWidget);
    expect(find.text('انضم إلى المجتمع لعرض إحصائيات بلاغاته.'), findsNothing);
  });
}
