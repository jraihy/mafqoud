import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/constants/app_strings.dart';
import 'package:mafqud/core/models/post_category.dart';
import 'package:mafqud/core/models/post_status.dart';
import 'package:mafqud/core/models/report_post.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/core/utils/time_ago.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/communities/presentation/pages/communities_page.dart';
import 'package:mafqud/features/communities/presentation/pages/community_statistics_page.dart';
import 'package:mafqud/features/notifications/application/notifications_providers.dart';
import 'package:mafqud/features/notifications/domain/app_notification.dart';
import 'package:mafqud/features/posts/application/posts_providers.dart';
import 'package:mafqud/features/posts/data/moderation_repository.dart';
import 'package:mafqud/features/posts/presentation/pages/create_post_page.dart';
import 'package:mafqud/features/posts/presentation/pages/post_detail_page.dart';
import 'package:mafqud/features/posts/presentation/pages/summary_page.dart';
import 'package:mafqud/features/posts/presentation/widgets/home/compact_post_card.dart';
import 'package:mafqud/features/posts/presentation/widgets/home/home_app_bar.dart';
import 'package:mafqud/features/posts/presentation/widgets/home/home_bottom_nav.dart';
import 'package:mafqud/features/posts/presentation/widgets/home/home_feed_header.dart';
import 'package:mafqud/features/posts/presentation/widgets/home/home_hero_banner.dart';
import 'package:mafqud/features/posts/presentation/widgets/home/home_search_and_filters.dart';
import 'package:mafqud/features/posts/presentation/widgets/post_card.dart';
import 'package:mafqud/features/posts/presentation/widgets/post_card_skeleton.dart';
import 'package:mafqud/features/profile/presentation/pages/profile_page.dart';

class MafqudHomePage extends ConsumerStatefulWidget {
  const MafqudHomePage({super.key});

  @override
  ConsumerState<MafqudHomePage> createState() => _MafqudHomePageState();
}

class _MafqudHomePageState extends ConsumerState<MafqudHomePage> {
  int _currentTab = 0;
  bool _showProfileSettings = false;
  bool _isGridView = false;
  FeedSortOption _feedSort = FeedSortOption.activeFirst;
  Position? _userPosition;
  final _profilePageKey = GlobalKey<MafqudProfilePageState>();

  PostStatus? _statusFilter;
  PostCategory? _categoryFilter;
  String _searchQuery = '';
  String _debouncedQuery = '';
  Timer? _searchDebounceTimer;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchDebounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onTabChanged(int index) {
    HapticFeedback.selectionClick();
    if (index != 3 && _showProfileSettings) {
      _profilePageKey.currentState?.setSettingsVisible(false);
    }
    setState(() {
      _currentTab = index;
      if (index != 3) _showProfileSettings = false;
    });
  }

  void _toggleProfileSettings() {
    final visible = !_showProfileSettings;
    setState(() => _showProfileSettings = visible);
    _profilePageKey.currentState?.setSettingsVisible(visible);
  }

  void _onSearchChanged(String value) {
    setState(() => _searchQuery = value);
    _searchDebounceTimer?.cancel();
    _searchDebounceTimer = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _debouncedQuery = value);
    });
  }

  void _clearSearch() {
    _searchController.clear();
    _onSearchChanged('');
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
                bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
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
                              duration: const Duration(milliseconds: 200),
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
                                  style: GoogleFonts.notoNaskhArabic(
                                    fontWeight: FontWeight.w700,
                                    color: selected
                                        ? context.tokens.textOnBrand
                                        : color,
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
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(
                      isAr ? 'متابعة' : 'Continue',
                      style: GoogleFonts.notoNaskhArabic(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  List<ReportPost> _applyChipFilters(List<ReportPost> posts) {
    final blockedIds =
        ref.watch(blockedUserIdsProvider).value ?? const <String>{};
    final filtered = posts.where((p) {
      if (blockedIds.contains(p.ownerUid)) return false;
      if (p.resolution.isClosed &&
          _debouncedQuery.isEmpty &&
          _statusFilter == null) {
        return false;
      }
      final statusMatch = _statusFilter == null || p.status == _statusFilter;
      final categoryMatch =
          _categoryFilter == null || p.category == _categoryFilter;
      return statusMatch && categoryMatch;
    }).toList();

    filtered.sort((a, b) {
      if (_feedSort == FeedSortOption.activeFirst) {
        final aActive = a.resolution == PostResolution.open ? 0 : 1;
        final bActive = b.resolution == PostResolution.open ? 0 : 1;
        final activeComparison = aActive.compareTo(bActive);
        if (activeComparison != 0) return activeComparison;
        return b.createdAt.compareTo(a.createdAt);
      } else if (_feedSort == FeedSortOption.mostInteractive) {
        final aScore = a.likesCount * 3 + a.commentsCount * 2 + a.viewsCount;
        final bScore = b.likesCount * 3 + b.commentsCount * 2 + b.viewsCount;
        return bScore.compareTo(aScore);
      } else if (_feedSort == FeedSortOption.nearest && _userPosition != null) {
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

  Future<void> _onSortSelected(FeedSortOption sort) async {
    if (sort == FeedSortOption.nearest && _userPosition == null) {
      final isAr = ref.read(isArabicProvider);
      try {
        if (!await Geolocator.isLocationServiceEnabled()) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  isAr
                      ? 'فعّل خدمة الموقع للترتيب حسب الأقرب.'
                      : 'Enable location services to sort by nearest.',
                ),
                action: SnackBarAction(
                  label: isAr ? 'فتح الإعدادات' : 'Open Settings',
                  onPressed: Geolocator.openLocationSettings,
                ),
              ),
            );
          }
          return;
        }
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  isAr
                      ? 'يجب السماح بالوصول للموقع للترتيب حسب الأقرب.'
                      : 'Location permission is required to sort by nearest.',
                ),
                action: SnackBarAction(
                  label: isAr ? 'فتح الإعدادات' : 'Open Settings',
                  onPressed: Geolocator.openAppSettings,
                ),
              ),
            );
          }
          return;
        }
        final pos =
            await Geolocator.getLastKnownPosition() ??
            await Geolocator.getCurrentPosition();
        if (!mounted) return;
        setState(() {
          _userPosition = pos;
          _feedSort = sort;
        });
        return;
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isAr
                    ? 'تعذر تحديد موقعك الحالي.'
                    : 'Could not determine your current location.',
              ),
              action: SnackBarAction(
                label: isAr ? 'فتح الإعدادات' : 'Open Settings',
                onPressed: Geolocator.openAppSettings,
              ),
            ),
          );
        }
        return;
      }
    }
    if (mounted) setState(() => _feedSort = sort);
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final theme = Theme.of(context);
    final unread = ref.watch(unreadNotificationsCountProvider);

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: HomeAppBar(
          isAr: isAr,
          unreadNotificationsCount: unread,
          onNotificationTap: () => _onTabChanged(2),
          onStatsTap: () {
            final page = _currentTab == 1
                ? const CommunitiesStatisticsPage()
                : const SummaryPage();
            Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => page));
          },
          isProfileTab: _currentTab == 3,
          isSettingsOpen: _showProfileSettings,
          onSettingsTap: _toggleProfileSettings,
        ),
        body: IndexedStack(
          index: _currentTab,
          children: [
            _buildHomeTab(isAr),
            const MafqudCommunitiesPage(),
            _buildNotificationsTab(isAr),
            MafqudProfilePage(key: _profilePageKey),
          ],
        ),
        bottomNavigationBar: HomeBottomNav(
          isAr: isAr,
          currentIndex: _currentTab,
          onTabSelected: _onTabChanged,
          onMiddleActionTap: () => _showPostTypeSheet(isAr),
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
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 110),
            children: const [
              SizedBox(height: 12),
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
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
              children: [
                // Soft Editorial Hero Banner with Interactive Stats
                HomeHeroBanner(
                  posts: posts,
                  isAr: isAr,
                  currentStatusFilter: _statusFilter,
                  onStatusFilterChanged: (status) =>
                      setState(() => _statusFilter = status),
                  onReportNowTap: () => _showPostTypeSheet(isAr),
                ),
                const SizedBox(height: 18),

                // Compact search
                HomeSearchAndFilters(
                  isAr: isAr,
                  searchController: _searchController,
                  searchQuery: _searchQuery,
                  onSearchChanged: _onSearchChanged,
                  onClearSearch: _clearSearch,
                ),
                const SizedBox(height: 20),

                // Feed Section Header with Sort & Grid Toggle
                HomeFeedHeader(
                  isAr: isAr,
                  totalVisibleCount: visible.length,
                  currentSort: _feedSort,
                  isGridView: _isGridView,
                  onSortChanged: _onSortSelected,
                  currentStatus: _statusFilter,
                  currentCategory: _categoryFilter,
                  onStatusChanged: (status) =>
                      setState(() => _statusFilter = status),
                  onCategoryChanged: (category) =>
                      setState(() => _categoryFilter = category),
                  onToggleViewMode: () =>
                      setState(() => _isGridView = !_isGridView),
                ),
                const SizedBox(height: 14),

                // Posts Feed (List or Grid) with smooth transition
                _buildPostsFeed(visible, isAr),
              ],
            );
          },
        ),
      );
    }

    // Search query active
    final searchAsync = ref.watch(searchResultsProvider(query));
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(searchResultsProvider(query)),
      child: searchAsync.when(
        loading: () => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
          children: [
            HomeSearchAndFilters(
              isAr: isAr,
              searchController: _searchController,
              searchQuery: _searchQuery,
              onSearchChanged: _onSearchChanged,
              onClearSearch: _clearSearch,
            ),
            const SizedBox(height: 16),
            const PostCardSkeleton(),
            const SizedBox(height: 14),
            const PostCardSkeleton(),
          ],
        ),
        error: (e, _) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
          children: [
            HomeSearchAndFilters(
              isAr: isAr,
              searchController: _searchController,
              searchQuery: _searchQuery,
              onSearchChanged: _onSearchChanged,
              onClearSearch: _clearSearch,
            ),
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
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
            children: [
              HomeSearchAndFilters(
                isAr: isAr,
                searchController: _searchController,
                searchQuery: _searchQuery,
                onSearchChanged: _onSearchChanged,
                onClearSearch: _clearSearch,
              ),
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
              const SizedBox(height: 14),
              HomeFeedHeader(
                isAr: isAr,
                totalVisibleCount: visible.length,
                currentSort: _feedSort,
                isGridView: _isGridView,
                onSortChanged: _onSortSelected,
                currentStatus: _statusFilter,
                currentCategory: _categoryFilter,
                onStatusChanged: (status) =>
                    setState(() => _statusFilter = status),
                onCategoryChanged: (category) =>
                    setState(() => _categoryFilter = category),
                onToggleViewMode: () =>
                    setState(() => _isGridView = !_isGridView),
              ),
              const SizedBox(height: 12),
              _buildPostsFeed(visible, isAr),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPostsFeed(List<ReportPost> posts, bool isAr) {
    final Widget content;
    if (posts.isEmpty) {
      content = KeyedSubtree(
        key: const ValueKey('empty'),
        child: _buildEmptyState(isAr),
      );
    } else if (_isGridView) {
      content = GridView.builder(
        key: const ValueKey('grid'),
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: posts.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 14,
          childAspectRatio: 0.68,
        ),
        itemBuilder: (context, index) =>
            CompactPostCard(post: posts[index], isAr: isAr),
      );
    } else {
      content = Column(
        key: const ValueKey('list'),
        children: [
          for (var index = 0; index < posts.length; index++) ...[
            PostCard(post: posts[index], heroTagPrefix: 'feed'),
            if (index < posts.length - 1)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Divider(
                  height: 12,
                  thickness: 1,
                  color: context.tokens.borderSubtle,
                ),
              ),
          ],
        ],
      );
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: content,
    );
  }

  Widget _buildEmptyState(bool isAr) {
    final t = context.tokens;
    final hasActiveFilters =
        _debouncedQuery.trim().isNotEmpty ||
        _statusFilter != null ||
        _categoryFilter != null;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(24),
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
            isAr ? 'لا توجد بلاغات تطابق البحث' : 'No matching reports',
            style: GoogleFonts.notoNaskhArabic(
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasActiveFilters
                ? (isAr
                      ? 'جرب تغيير شروط الفلترة أو مسح كلمات البحث.'
                      : 'Try adjusting filters or clearing search text.')
                : (isAr
                      ? 'كن أول من يضيف بلاغاً جديداً لمساعدة المجتمع.'
                      : 'Be the first to add a report and help others.'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: t.textMuted),
          ),
          if (hasActiveFilters) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  _searchController.clear();
                  _searchQuery = '';
                  _debouncedQuery = '';
                  _statusFilter = null;
                  _categoryFilter = null;
                });
              },
              icon: const Icon(Icons.clear_all_rounded, size: 18),
              label: Text(
                isAr ? 'إعادة ضبط الفلاتر' : 'Reset filters',
                style: GoogleFonts.notoNaskhArabic(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLoadError(bool isAr, {required VoidCallback onRetry}) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: t.surfaceCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Column(
        children: [
          Icon(Icons.wifi_off_rounded, size: 48, color: t.danger),
          const SizedBox(height: 12),
          Text(
            isAr ? 'تعذر تحميل البلاغات' : 'Failed to load posts',
            style: GoogleFonts.notoNaskhArabic(
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isAr
                ? 'تحقق من اتصالك بالإنترنت ثم حاول مرة أخرى'
                : 'Check your internet connection and try again',
            style: TextStyle(fontSize: 12, color: t.textMuted),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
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
            title: isAr
                ? 'تعذر تحميل الإشعارات'
                : 'Couldn’t load notifications',
            subtitle: isAr
                ? 'تحقق من الاتصال ثم حاول مرة أخرى.'
                : 'Check your connection and try again.',
            action: () => ref.invalidate(notificationsProvider),
          ),
        ],
      ),
      data: (items) {
        final unread = items.where((item) => !item.isRead).length;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
          children: [
            _notificationsHeader(
              isAr,
              unread,
              items.isEmpty
                  ? null
                  : () async {
                      final uid = ref
                          .read(supabaseUserStreamProvider)
                          .value
                          ?.id;
                      if (uid != null) {
                        try {
                          await ref
                              .read(notificationsRepositoryProvider)
                              .markAllRead(uid);
                        } catch (_) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isAr
                                      ? 'تعذر تحديث الإشعارات. حاول مرة أخرى.'
                                      : 'Couldn\'t update notifications. Try again.',
                                ),
                              ),
                            );
                          }
                        }
                      }
                    },
            ),
            const SizedBox(height: 16),
            if (items.isEmpty)
              _notificationStateCard(
                isAr,
                icon: Icons.notifications_none_rounded,
                title: isAr ? 'أنت على اطلاع' : 'You’re all caught up',
                subtitle: isAr
                    ? 'ستظهر هنا تعليقات وإعجابات وتنبيهات البلاغات الجديدة.'
                    : 'New comments, likes and report alerts will appear here.',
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
              Text(
                AppStrings.notificationsTitle,
                style: GoogleFonts.tajawal(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                unread > 0
                    ? (isAr
                          ? '$unread إشعار غير مقروء'
                          : '$unread unread notification${unread == 1 ? '' : 's'}')
                    : (isAr ? 'كل شيء محدث' : 'Everything is up to date'),
                style: TextStyle(fontSize: 12, color: t.textMuted),
              ),
            ],
          ),
        ),
        if (onMarkAll != null && unread > 0)
          TextButton(
            onPressed: onMarkAll,
            child: Text(isAr ? 'قراءة الكل' : 'Mark all read'),
          ),
      ],
    );
  }

  Widget _notificationStateCard(
    bool isAr, {
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? action,
  }) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 34, 24, 30),
      decoration: BoxDecoration(
        color: t.surfaceCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: t.brandPrimary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: t.brandPrimary, size: 28),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: GoogleFonts.notoNaskhArabic(
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 7),
          Text(
            subtitle,
            style: TextStyle(fontSize: 12.5, color: t.textMuted, height: 1.55),
            textAlign: TextAlign.center,
          ),
          if (action != null) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: action,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
            ),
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
        if (!item.isRead) {
          try {
            await ref.read(notificationsRepositoryProvider).markRead(item.id);
          } catch (_) {
            // Still navigate even if marking read fails.
          }
        }
        final postId = item.reportId;
        if (postId != null && postId.isNotEmpty && mounted) {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => PostDetailPage(postId: postId)),
          );
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: item.isRead
              ? t.surfaceCard
              : t.brandPrimary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: item.isRead
                ? t.borderSubtle
                : t.brandPrimary.withValues(alpha: 0.22),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: t.brandPrimary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: t.brandPrimary, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: GoogleFonts.tajawal(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: t.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    item.createdAt == null
                        ? (isAr ? 'الآن' : 'Now')
                        : timeAgoLabel(item.createdAt!, isArabic: isAr),
                    style: TextStyle(fontSize: 10.5, color: t.textMuted),
                  ),
                ],
              ),
            ),
            if (!item.isRead)
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(top: 6),
                decoration: BoxDecoration(
                  color: t.brandPrimary,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
