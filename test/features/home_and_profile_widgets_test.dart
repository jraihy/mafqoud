import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mafqud/core/models/post_category.dart';
import 'package:mafqud/core/models/post_status.dart';
import 'package:mafqud/core/models/report_post.dart';
import 'package:mafqud/core/services/app_settings_store.dart';
import 'package:mafqud/core/theme/app_theme.dart';
import 'package:mafqud/features/posts/presentation/widgets/home/home_app_bar.dart';
import 'package:mafqud/features/posts/presentation/widgets/home/home_bottom_nav.dart';
import 'package:mafqud/features/posts/presentation/widgets/home/home_categories_bar.dart';
import 'package:mafqud/features/posts/presentation/widgets/home/home_feed_header.dart';
import 'package:mafqud/features/posts/presentation/widgets/home/home_hero_banner.dart';
import 'package:mafqud/features/posts/presentation/widgets/home/home_search_and_filters.dart';
import 'package:mafqud/features/profile/presentation/widgets/profile_info_section.dart';
import 'package:mafqud/features/profile/presentation/widgets/profile_settings_sections.dart';
import 'package:mafqud/features/profile/presentation/widgets/profile_tab_switcher.dart';

Widget _wrap(Widget child, {PreferredSizeWidget? appBar, Widget? bottomNav}) {
  return MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(
      appBar: appBar,
      body: SingleChildScrollView(child: child),
      bottomNavigationBar: bottomNav,
    ),
  );
}

ReportPost _samplePost(String id, PostStatus status) => ReportPost(
  id: id,
  ownerUid: 'u1',
  title: 'Test $id',
  body: 'Body',
  category: PostCategory.people,
  status: status,
  location: 'Cairo',
  imageUrls: const [],
  createdAt: DateTime.now(),
);

void main() {
  group('Home Widgets & Buttons', () {
    testWidgets('HomeAppBar triggers notification callback', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        _wrap(
          const SizedBox(),
          appBar: HomeAppBar(
            isAr: true,
            unreadNotificationsCount: 3,
            onNotificationTap: () => tapped = true,
          ),
        ),
      );

      expect(find.text('3'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.notifications_outlined));
      expect(tapped, isTrue);
    });

    testWidgets('HomeHeroBanner filters by status and opens new report', (
      tester,
    ) async {
      PostStatus? selectedStatus;
      var reported = false;
      final posts = [
        _samplePost('1', PostStatus.missing),
        _samplePost('2', PostStatus.missing),
        _samplePost('3', PostStatus.found),
      ];

      await tester.pumpWidget(
        _wrap(
          HomeHeroBanner(
            posts: posts,
            isAr: true,
            currentStatusFilter: null,
            onStatusFilterChanged: (s) => selectedStatus = s,
            onReportNowTap: () => reported = true,
          ),
        ),
      );

      expect(find.text('2'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);

      await tester.tap(find.text('مفقودات نشطة'));
      expect(selectedStatus, PostStatus.missing);

      await tester.tap(find.text('تم العثور عليها'));
      expect(selectedStatus, PostStatus.found);

      await tester.tap(find.text('إبلاغ جديد'));
      expect(reported, isTrue);
    });

    testWidgets('HomeSearchAndFilters handles text input, clear, and status', (
      tester,
    ) async {
      final controller = TextEditingController();
      var query = '';
      var cleared = false;
      PostStatus? status = PostStatus.missing;

      await tester.pumpWidget(
        _wrap(
          HomeSearchAndFilters(
            isAr: true,
            searchController: controller,
            searchQuery: 'هاتف',
            currentStatusFilter: status,
            onSearchChanged: (v) => query = v,
            onClearSearch: () => cleared = true,
            onStatusFilterSelected: (s) => status = s,
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'محفظة');
      expect(query, 'محفظة');

      await tester.tap(find.byIcon(Icons.close_rounded));
      expect(cleared, isTrue);

      await tester.tap(find.text('الكل'));
      expect(status, isNull);
    });

    testWidgets('HomeCategoriesBar selects category on tap', (tester) async {
      PostCategory? selected;
      await tester.pumpWidget(
        _wrap(
          HomeCategoriesBar(
            isAr: true,
            selectedCategory: null,
            onCategorySelected: (c) => selected = c,
          ),
        ),
      );

      await tester.tap(find.text(PostCategory.people.label(true)));
      expect(selected, PostCategory.people);
    });

    testWidgets('HomeFeedHeader toggles view mode and changes sort', (
      tester,
    ) async {
      var gridToggled = false;
      var sortOption = FeedSortOption.activeFirst;

      await tester.pumpWidget(
        _wrap(
          HomeFeedHeader(
            isAr: true,
            totalVisibleCount: 5,
            currentSort: sortOption,
            isGridView: false,
            onSortChanged: (s) => sortOption = s,
            onToggleViewMode: () => gridToggled = true,
          ),
        ),
      );

      expect(find.text('5'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.grid_view_rounded));
      expect(gridToggled, isTrue);

      await tester.tap(find.text('النشطة أولاً'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('الأحدث أولاً').last);
      await tester.pumpAndSettle();
      expect(sortOption, FeedSortOption.newest);
    });

    testWidgets('HomeBottomNav switches tabs and triggers middle add button', (
      tester,
    ) async {
      var tab = 0;
      var added = false;

      await tester.pumpWidget(
        _wrap(
          const SizedBox(),
          bottomNav: HomeBottomNav(
            isAr: true,
            currentIndex: 0,
            onTabSelected: (i) => tab = i,
            onMiddleActionTap: () => added = true,
          ),
        ),
      );

      await tester.tap(find.text('المجتمعات'));
      expect(tab, 1);

      await tester.tap(find.text('حسابي'));
      expect(tab, 3);

      await tester.tap(find.byIcon(Icons.add_rounded));
      expect(added, isTrue);
    });
  });

  group('Profile Widgets & Buttons', () {
    testWidgets('ProfileTabSwitcher switches between tabs', (tester) async {
      var tab = 0;
      await tester.pumpWidget(
        _wrap(
          ProfileTabSwitcher(
            isAr: true,
            selectedTab: 0,
            onTabChanged: (i) => tab = i,
          ),
        ),
      );

      await tester.tap(find.text('محفوظاتي'));
      expect(tab, 1);

      await tester.tap(find.text('الإعدادات'));
      expect(tab, 2);
    });

    testWidgets('ProfileInfoSection displays info and triggers edit', (
      tester,
    ) async {
      var edited = false;
      await tester.pumpWidget(
        _wrap(
          ProfileInfoSection(
            isAr: true,
            name: 'أحمد محمد',
            email: 'ahmad@example.com',
            phone: '01000000000',
            settings: AppSettingsStore.instance,
            onEditTap: () => edited = true,
          ),
        ),
      );

      expect(find.text('أحمد محمد'), findsOneWidget);
      await tester.tap(find.text('تعديل'));
      expect(edited, isTrue);
    });

    testWidgets('ProfileLogoutButton opens and cancels confirmation dialog', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(const ProfileLogoutButton(isAr: true)),
      );

      await tester.tap(find.text('تسجيل الخروج من الحساب'));
      await tester.pumpAndSettle();

      expect(find.text('هل أنت متأكد من أنك تريد تسجيل الخروج؟'), findsOneWidget);

      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();

      expect(find.text('هل أنت متأكد من أنك تريد تسجيل الخروج؟'), findsNothing);
    });
  });
}
