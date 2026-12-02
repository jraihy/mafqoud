import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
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
      expect(find.byType(SvgPicture), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.search), findsNothing);
      await tester.tap(find.byIcon(CupertinoIcons.bell));
      expect(tapped, isTrue);
    });

    testWidgets('HomeAppBar delegates its stats action', (tester) async {
      var statsTapped = false;
      await tester.pumpWidget(
        _wrap(
          const SizedBox(),
          appBar: HomeAppBar(
            isAr: true,
            unreadNotificationsCount: 0,
            onNotificationTap: () {},
            onStatsTap: () => statsTapped = true,
          ),
        ),
      );

      await tester.tap(find.text('الإحصائيات'));
      expect(statsTapped, isTrue);
    });

    testWidgets(
      'HomeAppBar shows settings instead of stats and bell on profile',
      (tester) async {
        var settingsTapped = false;
        await tester.pumpWidget(
          _wrap(
            const SizedBox(),
            appBar: HomeAppBar(
              isAr: true,
              unreadNotificationsCount: 3,
              onNotificationTap: () {},
              isProfileTab: true,
              onSettingsTap: () => settingsTapped = true,
            ),
          ),
        );

        expect(find.text('الإحصائيات'), findsNothing);
        expect(find.byIcon(CupertinoIcons.bell), findsNothing);
        await tester.tap(find.byIcon(CupertinoIcons.gear_alt));
        expect(settingsTapped, isTrue);
      },
    );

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

    testWidgets('HomeSearchAndFilters handles text input and clear', (
      tester,
    ) async {
      final controller = TextEditingController();
      var query = '';
      var cleared = false;

      await tester.pumpWidget(
        _wrap(
          HomeSearchAndFilters(
            isAr: true,
            searchController: controller,
            searchQuery: 'هاتف',
            onSearchChanged: (v) => query = v,
            onClearSearch: () => cleared = true,
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'محفظة');
      expect(query, 'محفظة');

      await tester.tap(find.byIcon(Icons.close_rounded));
      expect(cleared, isTrue);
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
            currentStatus: null,
            currentCategory: null,
            onStatusChanged: (_) {},
            onCategoryChanged: (_) {},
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

    testWidgets('English feed header keeps the view toggle reachable', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var gridToggled = false;
      await tester.pumpWidget(
        _wrap(
          SizedBox(
            width: 320,
            child: HomeFeedHeader(
              isAr: false,
              totalVisibleCount: 12,
              currentSort: FeedSortOption.activeFirst,
              isGridView: false,
              onSortChanged: (_) {},
              currentStatus: null,
              currentCategory: null,
              onStatusChanged: (_) {},
              onCategoryChanged: (_) {},
              onToggleViewMode: () => gridToggled = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final toggle = find.byIcon(Icons.grid_view_rounded);
      expect(toggle, findsOneWidget);
      final toggleButton = find.ancestor(
        of: toggle,
        matching: find.byType(IconButton),
      );
      expect(tester.getSize(toggleButton).width, greaterThanOrEqualTo(44));

      await tester.tap(toggleButton);
      expect(gridToggled, isTrue);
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

      final surface = tester.widget<Container>(
        find.byKey(const ValueKey('home-bottom-nav-surface')),
      );
      final decoration = surface.decoration! as BoxDecoration;
      expect(decoration.borderRadius, BorderRadius.circular(26));
      final surfaceWidth = tester
          .getSize(find.byKey(const ValueKey('home-bottom-nav-surface')))
          .width;
      expect(
        surfaceWidth,
        lessThan(tester.getSize(find.byType(Scaffold)).width),
      );

      await tester.tap(find.text('المجتمعات'));
      expect(tab, 1);

      await tester.tap(find.text('حسابي'));
      expect(tab, 3);

      await tester.tap(find.byIcon(CupertinoIcons.plus));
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
            email: 'ahmad@example.com',
            phone: '01000000000',
            profession: 'مهندس',
            address: 'القاهرة',
            education: 'بكالوريوس',
            settings: AppSettingsStore.instance,
            onEditTap: () => edited = true,
          ),
        ),
      );

      expect(find.text('أحمد محمد'), findsNothing);
      expect(find.text('الاسم الكامل'), findsNothing);
      expect(find.text('01000000000'), findsOneWidget);
      expect(find.text('ahmad@example.com'), findsOneWidget);
      expect(find.text('مهندس'), findsOneWidget);
      expect(find.text('القاهرة'), findsOneWidget);
      expect(find.text('بكالوريوس'), findsOneWidget);
      await tester.tap(find.text('تعديل'));
      expect(edited, isTrue);
    });

    testWidgets('ProfileLogoutButton opens and cancels confirmation dialog', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const ProfileLogoutButton(isAr: true)));

      await tester.tap(find.text('تسجيل الخروج من الحساب'));
      await tester.pumpAndSettle();

      expect(
        find.text('هل أنت متأكد من أنك تريد تسجيل الخروج؟'),
        findsOneWidget,
      );

      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();

      expect(find.text('هل أنت متأكد من أنك تريد تسجيل الخروج؟'), findsNothing);
    });
  });
}
