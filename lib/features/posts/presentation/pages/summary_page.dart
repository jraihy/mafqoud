import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/core/models/post_category.dart';
import 'package:mafqud/core/models/post_status.dart';
import 'package:mafqud/core/models/report_post.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/utils/arabic_plural.dart';
import 'package:mafqud/features/posts/application/ownership_claim_providers.dart';
import 'package:mafqud/features/posts/application/posts_providers.dart';
import 'package:mafqud/features/posts/presentation/pages/post_detail_page.dart';

enum _SummarySelection { all, missing, found, closed, category }

enum _TimeRange { all, today, thisWeek, thisMonth }

class SummaryPage extends ConsumerStatefulWidget {
  const SummaryPage({super.key});

  @override
  ConsumerState<SummaryPage> createState() => _SummaryPageState();
}

class _SummaryPageState extends ConsumerState<SummaryPage> {
  _SummarySelection _selection = _SummarySelection.all;
  _TimeRange _timeRange = _TimeRange.all;
  PostCategory? _selectedCategory;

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
            .where(
              (p) => !p.resolution.isClosed && p.status == PostStatus.missing,
            )
            .toList();
      case _SummarySelection.found:
        return timeFiltered
            .where(
              (p) => !p.resolution.isClosed && p.status == PostStatus.found,
            )
            .toList();
      case _SummarySelection.closed:
        return timeFiltered.where((p) => p.resolution.isClosed).toList();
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
        return isAr ? 'مفقودات نشطة' : 'Active Missing';
      case _SummarySelection.found:
        return isAr ? 'موجودات نشطة' : 'Active Found';
      case _SummarySelection.closed:
        return isAr ? 'بلاغات مكتملة / مغلقة' : 'Resolved / Closed';
      case _SummarySelection.category:
        return isAr
            ? 'فئة: ${_selectedCategory?.label(isAr) ?? ''}'
            : 'Category: ${_selectedCategory?.label(isAr) ?? ''}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final theme = Theme.of(context);
    final t = context.tokens;
    final postsAsync = ref.watch(publicFeedProvider);
    final statsAsync = ref.watch(publicReportStatsProvider);
    final rawPosts = postsAsync.value ?? const <ReportPost>[];
    final allPosts = _applyTimeFilter(rawPosts);
    final serverStats = _timeRange == _TimeRange.all ? statsAsync.value : null;

    final totalCount = serverStats?.total ?? allPosts.length;
    final closed =
        serverStats?.resolved ??
        allPosts.where((p) => p.resolution.isClosed).length;
    final activeMissing =
        serverStats?.activeMissing ??
        allPosts
            .where(
              (p) => !p.resolution.isClosed && p.status == PostStatus.missing,
            )
            .length;
    final activeFound =
        serverStats?.activeFound ??
        allPosts
            .where(
              (p) => !p.resolution.isClosed && p.status == PostStatus.found,
            )
            .length;
    final filtered = _filtered(rawPosts);

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            isAr ? 'ملخص البلاغات والإحصائيات' : 'Reports Summary & Stats',
            style: GoogleFonts.tajawal(fontWeight: FontWeight.w800),
          ),
          backgroundColor: t.brandPrimary,
          foregroundColor: Colors.white,
          centerTitle: true,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 0,
        ),
        body: postsAsync.isLoading && !postsAsync.hasValue
            ? const Center(child: CircularProgressIndicator())
            : postsAsync.hasError && !postsAsync.hasValue
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 40,
                        color: t.statusUrgent,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        isAr
                            ? 'تعذر تحميل الإحصائيات. حاول مرة أخرى.'
                            : 'Couldn\'t load summary stats. Please try again.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.tajawal(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: t.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: () {
                          ref.invalidate(publicFeedProvider);
                          ref.invalidate(publicReportStatsProvider);
                        },
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
                      ),
                    ],
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          isAr ? 'نظرة عامة' : 'Overview',
                          style: GoogleFonts.tajawal(
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      Icon(Icons.insights_rounded, color: t.brandPrimary),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isAr
                        ? 'إحصائيات البلاغات حسب الفترة الزمنية.'
                        : 'Report activity for the selected time period.',
                    style: GoogleFonts.tajawal(
                      fontSize: 13,
                      color: t.textMuted,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildTimeRangeChips(isAr, t),
                  const SizedBox(height: 16),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.42,
                    children: [
                      _buildSummaryCard(
                        label: isAr ? 'كل البلاغات' : 'All reports',
                        value: formatReportCount(totalCount, isArabic: isAr),
                        color: t.brandPrimary,
                        icon: Icons.campaign_outlined,
                        selected: _selection == _SummarySelection.all,
                        onTap: () => _select(_SummarySelection.all),
                      ),
                      _buildSummaryCard(
                        label: isAr ? 'مفقود نشط' : 'Active missing',
                        value: formatReportCount(activeMissing, isArabic: isAr),
                        color: t.statusUrgent,
                        icon: Icons.search_outlined,
                        selected: _selection == _SummarySelection.missing,
                        onTap: () => _select(_SummarySelection.missing),
                      ),
                      _buildSummaryCard(
                        label: isAr ? 'موجود نشط' : 'Active found',
                        value: formatReportCount(activeFound, isArabic: isAr),
                        color: t.success,
                        icon: Icons.check_circle_outline_rounded,
                        selected: _selection == _SummarySelection.found,
                        onTap: () => _select(_SummarySelection.found),
                      ),
                      _buildSummaryCard(
                        label: isAr ? 'تم الحل' : 'Resolved',
                        value: formatReportCount(closed, isArabic: isAr),
                        color: t.textMuted,
                        icon: Icons.task_alt_rounded,
                        selected: _selection == _SummarySelection.closed,
                        onTap: () => _select(_SummarySelection.closed),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _buildDistributionChart(
                    totalCount,
                    activeMissing,
                    activeFound,
                    closed,
                    isAr,
                    t,
                  ),
                  if (totalCount > 0) const SizedBox(height: 14),
                  Consumer(
                    builder: (context, ref, _) {
                      final realCount =
                          ref.watch(realSuccessCountProvider).value ?? 0;
                      return _buildRealSuccessCard(realCount, isAr, t);
                    },
                  ),
                  const SizedBox(height: 22),
                  Text(
                    isAr ? 'التفاصيل حسب الفئة' : 'By category',
                    style: GoogleFonts.tajawal(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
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
                          '${filtered.length}',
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
                  if (filtered.isEmpty)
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
            padding: const EdgeInsetsDirectional.only(start: 8),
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
              Expanded(
                child: Text(
                  isAr ? 'توزيع نسب الحالات' : 'Cases Status Distribution',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.tajawal(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: t.textPrimary,
                  ),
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
                  textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceAround,
            children: [
              _chartLegend(
                t.statusUrgent,
                isAr ? 'مفقود نشط' : 'Active Missing',
                '${(missingRatio * 100).toStringAsFixed(0)}%',
              ),
              _chartLegend(
                t.success,
                isAr ? 'موجود نشط' : 'Active Found',
                '${(foundRatio * 100).toStringAsFixed(0)}%',
              ),
              if (closed > 0)
                _chartLegend(
                  t.textMuted,
                  isAr ? 'مكتمل / مغلق' : 'Resolved / Closed',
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

  Widget _buildRealSuccessCard(int count, bool isAr, AppColorTokens t) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: t.statusFoundContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: t.success.withValues(alpha: 0.3), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: t.success.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: t.success.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.verified_rounded, color: t.success, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr
                      ? 'رقم النجاح الحقيقي والتسليم الفعلي'
                      : 'Real Verified Success Handover Count',
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: t.textSecondary,
                  ),
                ),
                Text(
                  '$count ${isAr ? "حالة تسليم مؤكدة" : "verified handovers"}',
                  style: GoogleFonts.cairo(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: t.success,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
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
    final isAr = ref.watch(isArabicProvider);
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: color,
                    child: Icon(
                      icon,
                      color: context.tokens.textOnBrand,
                      size: 19,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : (isAr
                              ? Icons.chevron_left_rounded
                              : Icons.chevron_right_rounded),
                    color: selected ? color : theme.hintColor,
                    size: 20,
                  ),
                ],
              ),
              const Spacer(),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.tajawal(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                style: GoogleFonts.tajawal(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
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
            style: GoogleFonts.tajawal(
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
            style: GoogleFonts.tajawal(fontSize: 12, color: theme.hintColor),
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
                        style: GoogleFonts.tajawal(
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
    required this.textDirection,
  });

  final double missingRatio;
  final double foundRatio;
  final double closedRatio;
  final Color missingColor;
  final Color foundColor;
  final Color closedColor;
  final Color backgroundColor;
  final TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    final clipRRect = RRect.fromRectAndRadius(Offset.zero & size, radius);
    canvas.clipRRect(clipRRect);

    final bgPaint = Paint()..color = backgroundColor;
    canvas.drawRect(Offset.zero & size, bgPaint);

    final isRtl = textDirection == TextDirection.rtl;
    double cursor = isRtl ? size.width : 0;

    void drawSegment(double ratio, Color color) {
      if (ratio <= 0) return;
      final w = size.width * ratio;
      final left = isRtl ? cursor - w : cursor;
      canvas.drawRect(
        Rect.fromLTWH(left, 0, w, size.height),
        Paint()..color = color,
      );
      cursor = isRtl ? cursor - w : cursor + w;
    }

    drawSegment(missingRatio, missingColor);
    drawSegment(foundRatio, foundColor);
    drawSegment(closedRatio, closedColor);
  }

  @override
  bool shouldRepaint(covariant _StatusBarPainter oldDelegate) =>
      oldDelegate.missingRatio != missingRatio ||
      oldDelegate.foundRatio != foundRatio ||
      oldDelegate.closedRatio != closedRatio ||
      oldDelegate.missingColor != missingColor ||
      oldDelegate.foundColor != foundColor ||
      oldDelegate.closedColor != closedColor ||
      oldDelegate.backgroundColor != backgroundColor ||
      oldDelegate.textDirection != textDirection;
}
