import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/core/models/post_category.dart';
import 'package:mafqud/core/models/post_status.dart';
import 'package:mafqud/core/models/report_post.dart';
import 'package:mafqud/core/services/app_settings_store.dart';
import 'package:mafqud/features/communities/application/communities_providers.dart';
import 'package:mafqud/features/posts/application/posts_providers.dart';
import 'package:mafqud/features/posts/presentation/pages/post_detail_page.dart';

enum _SummarySelection { all, missing, found, communities, category }

enum _TimeRange { all, today, thisWeek, thisMonth }

class SummaryPage extends ConsumerStatefulWidget {
  const SummaryPage({super.key});

  @override
  ConsumerState<SummaryPage> createState() => _SummaryPageState();
}

class _SummaryPageState extends ConsumerState<SummaryPage> {
  final _settings = AppSettingsStore.instance;

  _SummarySelection _selection = _SummarySelection.all;
  _TimeRange _timeRange = _TimeRange.all;
  PostCategory? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _settings.addListener(_onDataChanged);
  }

  @override
  void dispose() {
    _settings.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) setState(() {});
  }

  void _select(_SummarySelection selection, {PostCategory? category}) {
    HapticFeedback.selectionClick();
    setState(() {
      _selection = selection;
      _selectedCategory = category;
    });
  }

  List<ReportPost> _applyTimeFilter(List<ReportPost> posts) {
    final now = DateTime.now();
    switch (_timeRange) {
      case _TimeRange.all:
        return posts;
      case _TimeRange.today:
        final start = DateTime(now.year, now.month, now.day);
        return posts.where((p) => p.createdAt.isAfter(start)).toList();
      case _TimeRange.thisWeek:
        final start = now.subtract(const Duration(days: 7));
        return posts.where((p) => p.createdAt.isAfter(start)).toList();
      case _TimeRange.thisMonth:
        final start = DateTime(now.year, now.month, 1);
        return posts.where((p) => p.createdAt.isAfter(start)).toList();
    }
  }

  List<ReportPost> _filtered(List<ReportPost> all) {
    final timeFiltered = _applyTimeFilter(all);
    switch (_selection) {
      case _SummarySelection.all:
        return timeFiltered;
      case _SummarySelection.missing:
        return timeFiltered
            .where((p) => p.status == PostStatus.missing)
            .toList();
      case _SummarySelection.found:
        return timeFiltered.where((p) => p.status == PostStatus.found).toList();
      case _SummarySelection.communities:
        return const [];
      case _SummarySelection.category:
        return timeFiltered
            .where((p) => p.category == _selectedCategory)
            .toList();
    }
  }

  String _selectionTitle(bool isAr) {
    switch (_selection) {
      case _SummarySelection.all:
        return isAr ? 'كل البلاغات' : 'All Reports';
      case _SummarySelection.missing:
        return isAr ? 'بلاغات مفقودة' : 'Missing Reports';
      case _SummarySelection.found:
        return isAr ? 'بلاغات موجودة' : 'Found Reports';
      case _SummarySelection.communities:
        return isAr ? 'المجتمعات النشطة' : 'Active Communities';
      case _SummarySelection.category:
        return isAr
            ? 'فئة: ${_selectedCategory?.label(isAr) ?? ''}'
            : 'Category: ${_selectedCategory?.label(isAr) ?? ''}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = _settings.isArabic;
    final theme = Theme.of(context);
    final t = context.tokens;
    final postsAsync = ref.watch(publicFeedProvider);
    final rawPosts = postsAsync.value ?? const <ReportPost>[];
    final allPosts = _applyTimeFilter(rawPosts);

    final missing = allPosts
        .where((p) => p.status == PostStatus.missing)
        .length;
    final found = allPosts.where((p) => p.status == PostStatus.found).length;
    final closed = allPosts
        .where((p) => p.resolution == PostResolution.closed)
        .length;
    final communitiesAsync = ref.watch(allCommunitiesStreamProvider);
    final communities = communitiesAsync.value?.length ?? 0;
    final filtered = _filtered(rawPosts);

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            isAr ? 'ملخص البلاغات والإحصائيات' : 'Reports Summary & Stats',
            style: GoogleFonts.tajawal(fontWeight: FontWeight.w800),
          ),
          backgroundColor: theme.cardTheme.color ?? theme.colorScheme.surface,
          foregroundColor: theme.colorScheme.onSurface,
          elevation: 0,
          surfaceTintColor: theme.cardTheme.color ?? theme.colorScheme.surface,
        ),
        body: postsAsync.isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    isAr ? 'ملخص تفاعلي' : 'Interactive Summary',
                    style: GoogleFonts.tajawal(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isAr
                        ? 'اختر النطاق الزمني واضغط على أي فئة للفلترة.'
                        : 'Choose time range and tap any card to filter.',
                    style: GoogleFonts.tajawal(
                      fontSize: 13,
                      color: theme.hintColor,
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Time range chips
                  _buildTimeRangeChips(isAr, t),
                  const SizedBox(height: 16),
                  // Visual distribution chart
                  _buildDistributionChart(
                    allPosts.length,
                    missing,
                    found,
                    closed,
                    isAr,
                    t,
                  ),
                  const SizedBox(height: 16),
                  _buildSummaryCard(
                    label: isAr ? 'بلاغات مفقودة' : 'Missing Reports',
                    value: _countLabel(missing, isAr),
                    color: t.statusUrgent,
                    icon: Icons.search_outlined,
                    selected: _selection == _SummarySelection.missing,
                    onTap: () => _select(_SummarySelection.missing),
                  ),
                  const SizedBox(height: 12),
                  _buildSummaryCard(
                    label: isAr ? 'بلاغات موجودة' : 'Found Reports',
                    value: _countLabel(found, isAr),
                    color: t.success,
                    icon: Icons.check_circle_outline,
                    selected: _selection == _SummarySelection.found,
                    onTap: () => _select(_SummarySelection.found),
                  ),
                  const SizedBox(height: 12),
                  _buildSummaryCard(
                    label: isAr ? 'مجتمعات نشطة' : 'Active Communities',
                    value: isAr
                        ? '$communities ${communities == 1 ? "مجتمع" : "مجتمعات"}'
                        : '$communities ${communities == 1 ? "Community" : "Communities"}',
                    color: t.brandPrimary,
                    icon: Icons.groups_outlined,
                    selected: _selection == _SummarySelection.communities,
                    onTap: () => _select(_SummarySelection.communities),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: isAr
                        ? Alignment.centerLeft
                        : Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => _select(_SummarySelection.all),
                      child: Text(
                        isAr
                            ? 'عرض الكل (${allPosts.length})'
                            : 'Show All (${allPosts.length})',
                        style: GoogleFonts.tajawal(
                          fontWeight: FontWeight.w700,
                          color: t.brandPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isAr ? 'التفاصيل حسب الفئة' : 'Details by Category',
                    style: GoogleFonts.tajawal(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...PostCategory.values.map((category) {
                    final count = allPosts
                        .where((p) => p.category == category)
                        .length;
                    final selected =
                        _selection == _SummarySelection.category &&
                        _selectedCategory == category;
                    return _buildDetailTile(
                      title: category.label(isAr),
                      count: count,
                      isAr: isAr,
                      selected: selected,
                      onTap: () => _select(
                        _SummarySelection.category,
                        category: category,
                      ),
                    );
                  }),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _selectionTitle(isAr),
                          style: GoogleFonts.tajawal(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: t.brandPrimary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _selection == _SummarySelection.communities
                              ? '$communities'
                              : '${filtered.length}',
                          style: GoogleFonts.tajawal(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: t.brandPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_selection == _SummarySelection.communities)
                    _buildCommunitiesInfo(communities, isAr)
                  else if (filtered.isEmpty)
                    _buildEmptyFilterState(isAr)
                  else
                    ...filtered.map((post) => _buildPostTile(post, isAr)),
                  const SizedBox(height: 24),
                ],
              ),
      ),
    );
  }

  Widget _buildTimeRangeChips(bool isAr, AppColorTokens t) {
    final chips = [
      (_TimeRange.all, isAr ? 'الكل' : 'All Time'),
      (_TimeRange.today, isAr ? 'اليوم' : 'Today'),
      (_TimeRange.thisWeek, isAr ? 'هذا الأسبوع' : 'This Week'),
      (_TimeRange.thisMonth, isAr ? 'هذا الشهر' : 'This Month'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: chips.map((chip) {
          final isSelected = _timeRange == chip.$1;
          return Padding(
            padding: const EdgeInsets.only(left: 8),
            child: ChoiceChip(
              selected: isSelected,
              label: Text(chip.$2),
              labelStyle: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? t.brandOnPrimary : t.textSecondary,
              ),
              selectedColor: t.brandPrimary,
              backgroundColor: t.surfaceElevated,
              onSelected: (_) {
                HapticFeedback.selectionClick();
                setState(() => _timeRange = chip.$1);
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDistributionChart(
    int total,
    int missing,
    int found,
    int closed,
    bool isAr,
    AppColorTokens t,
  ) {
    if (total == 0) return const SizedBox.shrink();
    final missingRatio = missing / total;
    final foundRatio = found / total;
    final closedRatio = closed / total;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: t.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.pie_chart_outline_rounded,
                size: 18,
                color: t.brandPrimary,
              ),
              const SizedBox(width: 8),
              Text(
                isAr ? 'توزيع نسب الحالات' : 'Cases Status Distribution',
                style: GoogleFonts.tajawal(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: t.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 14,
              child: CustomPaint(
                painter: _StatusBarPainter(
                  missingRatio: missingRatio,
                  foundRatio: foundRatio,
                  closedRatio: closedRatio,
                  missingColor: t.statusUrgent,
                  foundColor: t.success,
                  closedColor: t.textMuted,
                  backgroundColor: t.surfaceElevated,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _chartLegend(
                t.statusUrgent,
                isAr ? 'مفقود' : 'Missing',
                '${(missingRatio * 100).toStringAsFixed(0)}%',
              ),
              _chartLegend(
                t.success,
                isAr ? 'تم العثور' : 'Found',
                '${(foundRatio * 100).toStringAsFixed(0)}%',
              ),
              if (closed > 0)
                _chartLegend(
                  t.textMuted,
                  isAr ? 'مغلق' : 'Closed',
                  '${(closedRatio * 100).toStringAsFixed(0)}%',
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chartLegend(Color color, String label, String percentage) {
    final legend = '$label ($percentage)';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          legend,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }

  String _countLabel(int count, bool isAr) {
    if (isAr) {
      if (count == 0) return '0 بلاغ';
      if (count == 1) return '1 بلاغ';
      return '$count بلاغات';
    }
    return count == 1 ? '1 Report' : '$count Reports';
  }

  Widget _buildSummaryCard({
    required String label,
    required String value,
    required Color color,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final isAr = _settings.isArabic;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: color.withValues(alpha: selected ? 0.18 : 0.12),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: color.withValues(alpha: selected ? 0.55 : 0.18),
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: color,
                child: Icon(icon, color: context.tokens.textOnBrand),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: GoogleFonts.tajawal(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      style: GoogleFonts.tajawal(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : (isAr
                          ? Icons.chevron_left_rounded
                          : Icons.chevron_right_rounded),
                color: selected ? color : theme.hintColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailTile({
    required String title,
    required int count,
    required bool isAr,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: selected
                  ? context.tokens.brandPrimary.withValues(alpha: 0.14)
                  : (theme.cardTheme.color ?? theme.colorScheme.surface),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected
                    ? context.tokens.brandPrimary
                    : theme.dividerColor,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.tajawal(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? context.tokens.brandPrimary
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? context.tokens.brandPrimary
                        : context.tokens.brandPrimary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    count.toString(),
                    style: GoogleFonts.tajawal(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: selected
                          ? context.tokens.brandOnPrimary
                          : context.tokens.brandPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCommunitiesInfo(int count, bool isAr) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.groups_outlined, color: context.tokens.brandPrimary),
              const SizedBox(width: 8),
              Text(
                isAr ? 'المجتمعات المتاحة' : 'Active Communities',
                style: GoogleFonts.tajawal(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            isAr
                ? 'يوجد حاليًا $count مجتمعات جغرافية وفئوية نشطة للمساعدة في نشر البلاغات محليًا.'
                : 'There are currently $count active regional and category communities helping report locally.',
            style: GoogleFonts.tajawal(
              fontSize: 13,
              color: theme.hintColor,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyFilterState(bool isAr) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        children: [
          Icon(Icons.inbox_outlined, size: 36, color: theme.hintColor),
          const SizedBox(height: 10),
          Text(
            isAr
                ? 'لا توجد بلاغات ضمن هذا الاختيار'
                : 'No reports under this selection',
            style: GoogleFonts.cairo(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isAr
                ? 'جرّب اختيارًا آخر أو أضف بلاغًا جديدًا.'
                : 'Try another selection or add a new report.',
            style: GoogleFonts.cairo(fontSize: 12, color: theme.hintColor),
          ),
        ],
      ),
    );
  }

  Widget _buildPostTile(ReportPost post, bool isAr) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => PostDetailPage(postId: post.id),
              ),
            );
          },
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.cardTheme.color ?? theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: theme.dividerColor),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: post.imageUrl.isEmpty
                        ? ColoredBox(
                            color: theme.colorScheme.surface,
                            child: Icon(
                              post.category.icon,
                              color: context.tokens.brandPrimary,
                            ),
                          )
                        : Image.network(
                            post.imageUrl,
                            fit: BoxFit.cover,
                            cacheWidth: 150,
                            errorBuilder: (_, _, _) => ColoredBox(
                              color: theme.colorScheme.surface,
                              child: Icon(
                                post.category.icon,
                                color: context.tokens.brandPrimary,
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.l10n.statusWithCategory(
                          post.status.label(isAr),
                          post.category.label(isAr),
                        ),
                        style: TextStyle(fontSize: 11, color: theme.hintColor),
                      ),
                    ],
                  ),
                ),
                Icon(
                  isAr
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                  color: post.status == PostStatus.missing
                      ? context.tokens.statusUrgent
                      : context.tokens.success,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusBarPainter extends CustomPainter {
  _StatusBarPainter({
    required this.missingRatio,
    required this.foundRatio,
    required this.closedRatio,
    required this.missingColor,
    required this.foundColor,
    required this.closedColor,
    required this.backgroundColor,
  });

  final double missingRatio;
  final double foundRatio;
  final double closedRatio;
  final Color missingColor;
  final Color foundColor;
  final Color closedColor;
  final Color backgroundColor;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    final clipRRect = RRect.fromRectAndRadius(Offset.zero & size, radius);
    canvas.clipRRect(clipRRect);

    final bgPaint = Paint()..color = backgroundColor;
    canvas.drawRect(Offset.zero & size, bgPaint);

    double currentX = 0;

    if (missingRatio > 0) {
      final w = size.width * missingRatio;
      canvas.drawRect(
        Rect.fromLTWH(currentX, 0, w, size.height),
        Paint()..color = missingColor,
      );
      currentX += w;
    }
    if (foundRatio > 0) {
      final w = size.width * foundRatio;
      canvas.drawRect(
        Rect.fromLTWH(currentX, 0, w, size.height),
        Paint()..color = foundColor,
      );
      currentX += w;
    }
    if (closedRatio > 0) {
      final w = size.width * closedRatio;
      canvas.drawRect(
        Rect.fromLTWH(currentX, 0, w, size.height),
        Paint()..color = closedColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StatusBarPainter oldDelegate) =>
      oldDelegate.missingRatio != missingRatio ||
      oldDelegate.foundRatio != foundRatio ||
      oldDelegate.closedRatio != closedRatio;
}
