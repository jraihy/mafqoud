import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/constants/app_strings.dart';
import 'package:mafqud/core/models/post_category.dart';
import 'package:mafqud/core/models/post_status.dart';
import 'package:mafqud/core/models/report_post.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';
import 'package:mafqud/core/theme/app_dimens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/communities/presentation/pages/communities_page.dart';
import 'package:mafqud/features/posts/application/posts_providers.dart';
import 'package:mafqud/features/notifications/application/notifications_providers.dart';
import 'package:mafqud/features/notifications/domain/app_notification.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/posts/presentation/pages/create_post_page.dart';
import 'package:mafqud/features/posts/presentation/pages/post_detail_page.dart';
import 'package:mafqud/core/utils/time_ago.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mafqud/features/posts/data/moderation_repository.dart';
import 'package:mafqud/features/posts/presentation/pages/summary_page.dart';
import 'package:mafqud/features/posts/presentation/widgets/post_card.dart';
import 'package:mafqud/features/posts/presentation/widgets/post_card_skeleton.dart';
import 'package:mafqud/features/profile/presentation/pages/profile_page.dart';

enum _FeedSort { activeFirst, newest, mostInteractive, nearest }

class MafqudHomePage extends ConsumerStatefulWidget {
  const MafqudHomePage({super.key});

  @override
  ConsumerState<MafqudHomePage> createState() => _MafqudHomePageState();
}

class _MafqudHomePageState extends ConsumerState<MafqudHomePage>
    with TickerProviderStateMixin {
  int _currentTab = 0;
  late final AnimationController _fabController;
  final PageController _carouselController = PageController();
  int _carouselPage = 0;
  Timer? _carouselTimer;
  bool _showFilters = false;
  _FeedSort _feedSort = _FeedSort.activeFirst;
  Position? _userPosition;

  PostStatus? _statusFilter;
  PostCategory? _categoryFilter;
  String _searchQuery = '';
  String _debouncedQuery = '';
  Timer? _searchDebounceTimer;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    )..forward();
    _carouselTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!_carouselController.hasClients) return;
      final next = (_carouselPage + 1) % 3;
      _carouselController.animateToPage(
        next,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _fabController.dispose();
    _carouselController.dispose();
    _carouselTimer?.cancel();
    _searchDebounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onTabChanged(int index) {
    HapticFeedback.selectionClick();
    setState(() => _currentTab = index);
  }

  void _showPostTypeSheet(bool isAr) {
    HapticFeedback.mediumImpact();
    var status = PostStatus.missing;
    var category = PostCategory.people;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setInnerState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isAr ? 'إضافة بلاغ جديد' : 'Add New Report',
                    style: GoogleFonts.tajawal(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isAr ? 'حالة البلاغ' : 'Report Status',
                    style: GoogleFonts.tajawal(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: PostStatus.values.map((s) {
                      final selected = status == s;
                      final color = s == PostStatus.missing
                          ? context.tokens.statusUrgent
                          : context.tokens.success;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: GestureDetector(
                            onTap: () => setInnerState(() => status = s),
                            child: AnimatedContainer(
                              duration: AppMotion.fast,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              decoration: BoxDecoration(
                                color: selected
                                    ? color
                                    : color.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: color,
                                  width: selected ? 1.5 : 1,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  s.label(isAr),
                                  style: GoogleFonts.cairo(
                                    fontWeight: FontWeight.w700,
                                    color: selected ? context.tokens.textOnBrand : color,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    isAr ? 'نوع العنصر' : 'Category',
                    style: GoogleFonts.tajawal(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: PostCategory.values.map((c) {
                      final selected = category == c;
                      return GestureDetector(
                        onTap: () => setInnerState(() => category = c),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? context.tokens.brandPrimary
                                : context.tokens.brandPrimary.withValues(
                                    alpha: 0.12,
                                  ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            c.label(isAr),
                            style: GoogleFonts.tajawal(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? context.tokens.textOnBrand
                                  : context.tokens.brandPrimary,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      Navigator.of(this.context).push(
                        MaterialPageRoute(
                          builder: (_) => CreatePostPage(
                            postStatus: status,
                            category: category,
                          ),
                        ),
                      );
                    },
                    child: Text(isAr ? 'متابعة' : 'Continue'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final theme = Theme.of(context);

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: _buildAppBar(isAr),
        body: IndexedStack(
          index: _currentTab,
          children: [
            _buildHomeTab(isAr),
            const MafqudCommunitiesPage(),
            _buildNotificationsTab(isAr),
            const MafqudProfilePage(),
          ],
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        bottomNavigationBar: _buildBottomNav(isAr),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(bool isAr) {
    final t = context.tokens;
    return AppBar(
      toolbarHeight: 64,
      centerTitle: false,
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: t.brandGradient,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.search, color: t.brandOnPrimary, size: 20),
          ),
          const SizedBox(width: 10),
          Text(
            AppStrings.appName,
            style: GoogleFonts.tajawal(
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
      actions: [
        GestureDetector(
          onTap: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const SummaryPage())),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: t.brandPrimary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Icon(Icons.bar_chart_rounded, size: 16, color: t.brandPrimary),
                const SizedBox(width: 4),
                Text(
                  isAr ? 'الملخص' : 'Summary',
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: t.brandPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Consumer(
          builder: (context, ref, _) {
            final unread = ref.watch(unreadNotificationsCountProvider);
            return GestureDetector(
              onTap: () => _onTabChanged(2),
              child: Container(
                width: 38,
                height: 38,
                margin: const EdgeInsets.only(left: 8),
                decoration: BoxDecoration(
                  color: t.brandPrimary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Icon(Icons.notifications_outlined, size: 20, color: t.brandPrimary),
                    if (unread > 0)
                      Positioned(
                        top: -1,
                        right: -1,
                        child: Container(
                          constraints: const BoxConstraints(minWidth: 15, minHeight: 15),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(color: t.danger, shape: BoxShape.circle),
                          child: Text(
                            unread > 9 ? '9+' : '$unread',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: t.brandOnPrimary, fontSize: 8, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildBottomNav(bool isAr) {
    final theme = Theme.of(context);
    final t = context.tokens;
    return Container(
      decoration: BoxDecoration(
        color: theme.bottomNavigationBarTheme.backgroundColor,
        boxShadow: [
          BoxShadow(
            color: t.shadow.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Container(
          height: 72,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _navItem(
                0,
                Icons.home_outlined,
                Icons.home_rounded,
                isAr ? 'الرئيسية' : 'Home',
              ),
              _navItem(
                1,
                Icons.groups_outlined,
                Icons.groups_rounded,
                isAr ? 'المجتمعات' : 'Communities',
              ),
              _buildMiddleActionButton(isAr),
              _navItem(
                2,
                Icons.notifications_outlined,
                Icons.notifications_rounded,
                isAr ? 'الإشعارات' : 'Alerts',
              ),
              _navItem(
                3,
                Icons.person_outline_rounded,
                Icons.person_rounded,
                isAr ? 'حسابي' : 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMiddleActionButton(bool isAr) {
    final t = context.tokens;
    return GestureDetector(
      onTap: () => _showPostTypeSheet(isAr),
      child: Transform.translate(
        offset: const Offset(0, -10),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: t.brandGradient,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: t.brandPrimary.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.add_rounded,
                  color: t.brandOnPrimary,
                  size: 26,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                isAr ? 'بلاغ' : 'Report',
                style: GoogleFonts.cairo(
                  color: t.brandPrimary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData inactive, IconData active, String label) {
    final selected = _currentTab == index;
    final t = context.tokens;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _onTabChanged(index),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: AppMotion.fast,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: selected
                    ? t.brandPrimary.withValues(alpha: 0.12)
                    : null,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                selected ? active : inactive,
                color: selected ? t.brandPrimary : t.textMuted,
                size: 22,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.cairo(
                color: selected ? t.brandPrimary : t.textMuted,
                fontSize: 10,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeTab(bool isAr) {
    final query = _debouncedQuery.trim();
    if (query.isEmpty) {
      final postsAsync = ref.watch(publicFeedProvider);
      return RefreshIndicator(
        onRefresh: () async => ref.invalidate(publicFeedProvider),
        child: postsAsync.when(
          loading: () => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: const [
              SizedBox(height: 16),
              PostCardSkeleton(),
              SizedBox(height: 16),
              PostCardSkeleton(),
              SizedBox(height: 16),
              PostCardSkeleton(),
            ],
          ),
          error: (e, _) => _buildLoadError(
            isAr,
            onRetry: () => ref.invalidate(publicFeedProvider),
          ),
          data: (posts) {
            final visible = _applyChipFilters(posts);
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              children: [
                _buildCarousel(posts, isAr),
                const SizedBox(height: 16),
                _buildCategoriesBar(isAr),
                const SizedBox(height: 16),
                _buildSearchBar(isAr),
                const SizedBox(height: 16),
                _buildSortControl(isAr),
                const SizedBox(height: 10),
                _buildPostsSection(visible, isAr),
              ],
            );
          },
        ),
      );
    }

    // A real query: search the WHOLE collection server-side (see
    // `searchResultsProvider`) instead of only filtering whatever the
    // realtime feed happened to already have loaded.
    final searchAsync = ref.watch(searchResultsProvider(query));
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(searchResultsProvider(query)),
      child: searchAsync.when(
        loading: () => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          children: [
            _buildSearchBar(isAr),
            const SizedBox(height: 16),
            const PostCardSkeleton(),
            const SizedBox(height: 16),
            const PostCardSkeleton(),
          ],
        ),
        error: (e, _) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          children: [
            _buildSearchBar(isAr),
            _buildLoadError(
              isAr,
              onRetry: () => ref.invalidate(searchResultsProvider(query)),
            ),
          ],
        ),
        data: (results) {
          final visible = _applyChipFilters(results ?? const []);
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: [
              _buildSearchBar(isAr),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.travel_explore_rounded,
                    size: 16,
                    color: context.tokens.brandPrimary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isAr
                        ? 'نتائج البحث عن "$query"'
                        : 'Search results for "$query"',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: context.tokens.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildSortControl(isAr),
              const SizedBox(height: 10),
              _buildPostsSection(visible, isAr),
            ],
          );
        },
      ),
    );
  }

  List<ReportPost> _applyChipFilters(List<ReportPost> posts) {
    final blockedIds = ref.watch(blockedUserIdsProvider).value ?? const <String>{};
    final filtered = posts.where((p) {
      if (blockedIds.contains(p.ownerUid)) return false;
      if (p.resolution == PostResolution.closed && _debouncedQuery.isEmpty && _statusFilter == null) {
        return false;
      }
      final statusMatch = _statusFilter == null || p.status == _statusFilter;
      final categoryMatch =
          _categoryFilter == null || p.category == _categoryFilter;
      return statusMatch && categoryMatch;
    }).toList();

    filtered.sort((a, b) {
      if (_feedSort == _FeedSort.activeFirst) {
        final aActive = a.resolution == PostResolution.open ? 0 : 1;
        final bActive = b.resolution == PostResolution.open ? 0 : 1;
        final activeComparison = aActive.compareTo(bActive);
        if (activeComparison != 0) return activeComparison;
        return b.createdAt.compareTo(a.createdAt);
      } else if (_feedSort == _FeedSort.mostInteractive) {
        final aScore = a.likesCount * 3 + a.commentsCount * 2 + a.viewsCount;
        final bScore = b.likesCount * 3 + b.commentsCount * 2 + b.viewsCount;
        return bScore.compareTo(aScore);
      } else if (_feedSort == _FeedSort.nearest && _userPosition != null) {
        if (a.geoPoint != null && b.geoPoint != null) {
          final distA = Geolocator.distanceBetween(
            _userPosition!.latitude,
            _userPosition!.longitude,
            a.geoPoint!.latitude,
            a.geoPoint!.longitude,
          );
          final distB = Geolocator.distanceBetween(
            _userPosition!.latitude,
            _userPosition!.longitude,
            b.geoPoint!.latitude,
            b.geoPoint!.longitude,
          );
          return distA.compareTo(distB);
        }
        if (a.geoPoint != null) return -1;
        if (b.geoPoint != null) return 1;
        return b.createdAt.compareTo(a.createdAt);
      }
      return b.createdAt.compareTo(a.createdAt);
    });
    return filtered;
  }

  Widget _buildSortControl(bool isAr) {
    final t = context.tokens;
    String label;
    switch (_feedSort) {
      case _FeedSort.activeFirst:
        label = isAr ? 'النشطة أولاً' : 'Active first';
        break;
      case _FeedSort.newest:
        label = isAr ? 'الأحدث أولاً' : 'Newest first';
        break;
      case _FeedSort.mostInteractive:
        label = isAr ? 'الأكثر تفاعلاً' : 'Most active';
        break;
      case _FeedSort.nearest:
        label = isAr ? 'الأقرب لموقعي' : 'Nearest to me';
        break;
    }

    return Row(
      children: [
        Icon(Icons.sort_rounded, size: 17, color: t.textMuted),
        const SizedBox(width: 6),
        Text(isAr ? 'ترتيب النتائج' : 'Sort reports', style: TextStyle(fontSize: 12, color: t.textMuted, fontWeight: FontWeight.w700)),
        const Spacer(),
        PopupMenuButton<_FeedSort>(
          tooltip: isAr ? 'تغيير الترتيب' : 'Change sort order',
          onSelected: (sort) async {
            if (sort == _FeedSort.nearest && _userPosition == null) {
              try {
                final pos = await Geolocator.getLastKnownPosition() ??
                    await Geolocator.getCurrentPosition();
                if (mounted) setState(() => _userPosition = pos);
              } catch (_) {}
            }
            if (mounted) setState(() => _feedSort = sort);
          },
          itemBuilder: (_) => [
            PopupMenuItem(value: _FeedSort.activeFirst, child: Text(isAr ? 'النشطة أولاً' : 'Active first')),
            PopupMenuItem(value: _FeedSort.newest, child: Text(isAr ? 'الأحدث أولاً' : 'Newest first')),
            PopupMenuItem(value: _FeedSort.mostInteractive, child: Text(isAr ? 'الأكثر تفاعلاً' : 'Most active')),
            PopupMenuItem(value: _FeedSort.nearest, child: Text(isAr ? 'الأقرب لموقعي' : 'Nearest to me')),
          ],
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: t.surfaceElevated, borderRadius: BorderRadius.circular(AppRadius.pill), border: Border.all(color: t.borderSubtle)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(label, style: TextStyle(fontSize: 11.5, color: t.textPrimary, fontWeight: FontWeight.w700)),
              const SizedBox(width: 4),
              Icon(Icons.expand_more_rounded, size: 16, color: t.textMuted),
            ]),
          ),
        ),
      ],
    );
  }

  void _onSearchChanged(String value) {
    setState(() => _searchQuery = value);
    _searchDebounceTimer?.cancel();
    _searchDebounceTimer = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _debouncedQuery = value);
    });
  }

  Widget _buildCarousel(List<ReportPost> posts, bool isAr) {
    final missing = posts.where((p) => p.status == PostStatus.missing).length;
    final found = posts.where((p) => p.status == PostStatus.found).length;
    final t = context.tokens;

    final slides = [
      _buildWelcomeSlide(posts.length, isAr, t),
      _buildStatSlide(
        '$missing',
        isAr ? 'الحالات المفقودة النشطة' : 'Active Missing Cases',
        Icons.people_outline,
        t.statusUrgent,
        t.statusUrgentContainer,
      ),
      _buildStatSlide(
        '$found',
        isAr ? 'الحالات المكتملة' : 'Found / Resolved',
        Icons.check_circle_outline,
        t.success,
        t.statusFoundContainer,
      ),
    ];

    return Column(
      children: [
        SizedBox(
          height: 130,
          child: PageView.builder(
            controller: _carouselController,
            itemCount: slides.length,
            onPageChanged: (i) => setState(() => _carouselPage = i),
            itemBuilder: (context, i) => slides[i],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            slides.length,
            (i) => AnimatedContainer(
              duration: AppMotion.fast,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              height: 5,
              width: _carouselPage == i ? 16 : 5,
              decoration: BoxDecoration(
                color: _carouselPage == i
                    ? t.brandPrimary
                    : t.textMuted.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWelcomeSlide(int totalPosts, bool isAr, AppColorTokens t) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: t.brandGradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$totalPosts ${isAr ? "بلاغ نشط" : "active reports"}',
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    color: t.textOnBrand,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isAr
                      ? 'دليل المفقودات والأشياء الثمينة'
                      : 'Missing Items Directory',
                  style: GoogleFonts.cairo(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: t.textOnBrand,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => _showPostTypeSheet(isAr),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: t.surfaceCard,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                isAr ? 'إبلاغ الآن' : 'Report Now',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: t.brandPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatSlide(
    String value,
    String label,
    IconData icon,
    Color accent,
    Color bg,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            bg,
            bg.withValues(alpha: 0.65),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: accent.withValues(alpha: 0.28), width: 1.2),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          PositionedDirectional(
            end: -8,
            bottom: -16,
            child: Icon(
              icon,
              size: 92,
              color: accent.withValues(alpha: 0.09),
            ),
          ),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                  border: Border.all(color: accent.withValues(alpha: 0.35)),
                ),
                child: Icon(icon, color: accent, size: 26),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      value,
                      style: GoogleFonts.cairo(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: accent,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: context.tokens.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCategoriesBar(bool isAr) {
    return SizedBox(
      height: 42,
      child: ShaderMask(
        shaderCallback: (Rect bounds) {
          final isRtl = Directionality.of(context) == TextDirection.rtl;
          return LinearGradient(
            begin: isRtl ? Alignment.centerRight : Alignment.centerLeft,
            end: isRtl ? Alignment.centerLeft : Alignment.centerRight,
            colors: const [
              Colors.white,
              Colors.white,
              Colors.transparent,
            ],
            stops: const [0.0, 0.88, 1.0],
          ).createShader(bounds);
        },
        blendMode: BlendMode.dstIn,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          itemCount: PostCategory.values.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              final active = _categoryFilter == null;
              return _categoryChip(
                isAr ? 'الكل' : 'All',
                Icons.grid_view_rounded,
                context.tokens.brandPrimary,
                active,
                () => setState(() => _categoryFilter = null),
              );
            }
            final cat = PostCategory.values[index - 1];
            final active = _categoryFilter == cat;
            return _categoryChip(
              cat.label(isAr),
              cat.icon,
              context.tokens.brandPrimary,
              active,
              () => setState(() => _categoryFilter = active ? null : cat),
            );
          },
        ),
      ),
    );
  }

  Widget _categoryChip(
    String label,
    IconData icon,
    Color color,
    bool active,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        margin: const EdgeInsetsDirectional.only(end: 8),
        duration: AppMotion.fast,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: active ? color : context.tokens.surfaceElevated,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? color : context.tokens.borderSubtle,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: active ? context.tokens.textOnBrand : color),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 12,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                color: active ? context.tokens.textOnBrand : context.tokens.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar(bool isAr) {
    final t = context.tokens;
    final shouldShowFilters = _showFilters || _searchQuery.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: t.surfaceCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: shouldShowFilters
              ? t.brandPrimary.withValues(alpha: 0.5)
              : t.borderSubtle,
          width: shouldShowFilters ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: isAr
                        ? 'ابحث عن بلاغ، شيء، أو مكان...'
                        : 'Search reports, items, or places...',
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    prefixIcon: Icon(Icons.search_rounded, color: t.textMuted),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? GestureDetector(
                            onTap: () {
                              _searchController.clear();
                              _onSearchChanged('');
                            },
                            child: Icon(
                              Icons.close_rounded,
                              color: t.textMuted,
                              size: 18,
                            ),
                          )
                        : null,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: GestureDetector(
                  onTap: () => setState(() => _showFilters = !_showFilters),
                  child: Icon(
                    Icons.tune_rounded,
                    color: _showFilters ? t.brandPrimary : t.textMuted,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: PostStatus.values.map((s) {
                  final active = _statusFilter == s;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () =>
                          setState(() => _statusFilter = active ? null : s),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: active ? t.brandPrimary : t.surfaceElevated,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: active ? t.brandPrimary : t.borderSubtle,
                          ),
                        ),
                        child: Text(
                          s.label(isAr),
                          style: TextStyle(
                            fontSize: 11,
                            color: active ? t.brandOnPrimary : t.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            crossFadeState: shouldShowFilters
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: AppMotion.base,
          ),
        ],
      ),
    );
  }

  Widget _buildLoadError(bool isAr, {required VoidCallback onRetry}) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: t.danger.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.cloud_off_rounded, color: t.danger, size: 30),
          ),
          const SizedBox(height: 14),
          Text(
            isAr ? 'تعذر تحميل البيانات' : 'Couldn\'t load the data',
            style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            isAr ? 'تحقق من الاتصال ثم حاول مرة أخرى.' : 'Check your connection and try again.',
            textAlign: TextAlign.center,
            style: TextStyle(color: t.textMuted, height: 1.5),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildPostsSection(List<ReportPost> posts, bool isAr) {
    final t = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              isAr ? 'المنشورات' : 'Reports',
              style: GoogleFonts.cairo(
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: t.brandPrimary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${posts.length}',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: t.brandPrimary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (posts.isEmpty)
          _buildEmptyState(isAr)
        else
          ...posts.map((post) => PostCard(post: post, heroTagPrefix: 'feed')),
      ],
    );
  }

  Widget _buildEmptyState(bool isAr) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(
        color: t.surfaceCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: t.brandPrimary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.search_off_rounded,
              size: 36,
              color: t.brandPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isAr ? 'لا توجد منشورات' : 'No posts yet',
            style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            _debouncedQuery.trim().isNotEmpty || _statusFilter != null || _categoryFilter != null
                ? (isAr ? 'جرّب تغيير البحث أو إزالة بعض الفلاتر.' : 'Try changing your search or removing some filters.')
                : (isAr ? 'ابدأ بإضافة أول بلاغ عبر زر + في الشريط السفلي.' : 'Start by adding your first report via the + button.'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: t.textMuted, height: 1.6),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationsTab(bool isAr) {
    final asyncItems = ref.watch(notificationsProvider);
    final t = context.tokens;

    return asyncItems.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
        children: [
          _notificationsHeader(isAr, 0, null),
          const SizedBox(height: 16),
          _notificationStateCard(
            isAr,
            icon: Icons.cloud_off_rounded,
            title: isAr ? 'تعذر تحميل الإشعارات' : 'Couldn’t load notifications',
            subtitle: isAr ? 'تحقق من الاتصال ثم حاول مرة أخرى.' : 'Check your connection and try again.',
            action: () => ref.invalidate(notificationsProvider),
          ),
        ],
      ),
      data: (items) {
        final unread = items.where((item) => !item.isRead).length;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
          children: [
            _notificationsHeader(isAr, unread, items.isEmpty ? null : () async {
              final uid = ref.read(firebaseUserStreamProvider).value?.uid;
              if (uid != null) await ref.read(notificationsRepositoryProvider).markAllRead(uid);
            }),
            const SizedBox(height: 16),
            if (items.isEmpty)
              _notificationStateCard(
                isAr,
                icon: Icons.notifications_none_rounded,
                title: isAr ? 'أنت على اطلاع' : 'You’re all caught up',
                subtitle: isAr ? 'ستظهر هنا تعليقات وإعجابات وتنبيهات البلاغات الجديدة.' : 'New comments, likes and report alerts will appear here.',
              )
            else
              ...items.map((item) => _notificationTile(item, isAr, t)),
          ],
        );
      },
    );
  }

  Widget _notificationsHeader(bool isAr, int unread, VoidCallback? onMarkAll) {
    final t = context.tokens;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(AppStrings.notificationsTitle, style: GoogleFonts.tajawal(fontSize: 22, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(
                unread > 0 ? (isAr ? '$unread إشعار غير مقروء' : '$unread unread notification${unread == 1 ? '' : 's'}') : (isAr ? 'كل شيء محدث' : 'Everything is up to date'),
                style: TextStyle(fontSize: 12, color: t.textMuted),
              ),
            ],
          ),
        ),
        if (onMarkAll != null && unread > 0)
          TextButton(onPressed: onMarkAll, child: Text(isAr ? 'قراءة الكل' : 'Mark all read')),
      ],
    );
  }

  Widget _notificationStateCard(bool isAr, {required IconData icon, required String title, required String subtitle, VoidCallback? action}) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 34, 24, 30),
      decoration: BoxDecoration(color: t.surfaceCard, borderRadius: BorderRadius.circular(24), border: Border.all(color: t.borderSubtle)),
      child: Column(
        children: [
          Container(width: 58, height: 58, decoration: BoxDecoration(color: t.brandPrimary.withValues(alpha: 0.1), shape: BoxShape.circle), child: Icon(icon, color: t.brandPrimary, size: 28)),
          const SizedBox(height: 16),
          Text(title, style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.w800), textAlign: TextAlign.center),
          const SizedBox(height: 7),
          Text(subtitle, style: TextStyle(fontSize: 12.5, color: t.textMuted, height: 1.55), textAlign: TextAlign.center),
          if (action != null) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(onPressed: action, icon: const Icon(Icons.refresh_rounded), label: Text(isAr ? 'إعادة المحاولة' : 'Retry')),
          ],
        ],
      ),
    );
  }

  Widget _notificationTile(AppNotification item, bool isAr, AppColorTokens t) {
    final icon = switch (item.type) {
      'comment' || 'reply' => Icons.chat_bubble_outline_rounded,
      'like' => Icons.favorite_border_rounded,
      'community_post' => Icons.groups_outlined,
      _ => Icons.notifications_active_outlined,
    };
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () async {
        if (!item.isRead) await ref.read(notificationsRepositoryProvider).markRead(item.id);
        final postId = item.data['postId']?.toString();
        if (postId != null && postId.isNotEmpty && mounted) {
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => PostDetailPage(postId: postId)));
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: item.isRead ? t.surfaceCard : t.brandPrimary.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(18), border: Border.all(color: item.isRead ? t.borderSubtle : t.brandPrimary.withValues(alpha: 0.22))),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(width: 44, height: 44, decoration: BoxDecoration(color: t.brandPrimary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: t.brandPrimary, size: 21)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item.title, style: GoogleFonts.tajawal(fontSize: 13.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(item.body, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: t.textSecondary, height: 1.45)),
              const SizedBox(height: 7),
              Text(item.createdAt == null ? (isAr ? 'الآن' : 'Now') : timeAgoLabel(item.createdAt!, isArabic: isAr), style: TextStyle(fontSize: 10.5, color: t.textMuted)),
            ])),
            if (!item.isRead) Container(width: 8, height: 8, margin: const EdgeInsets.only(top: 6), decoration: BoxDecoration(color: t.brandPrimary, shape: BoxShape.circle)),
          ],
        ),
      ),
    );
  }

}
