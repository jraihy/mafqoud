import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/models/post_category.dart';
import 'package:mafqud/core/models/post_status.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';

enum FeedSortOption { activeFirst, newest, mostInteractive, nearest }

class HomeFeedHeader extends StatelessWidget {
  const HomeFeedHeader({
    super.key,
    required this.isAr,
    required this.totalVisibleCount,
    required this.currentSort,
    required this.isGridView,
    required this.onSortChanged,
    required this.currentStatus,
    required this.currentCategory,
    required this.onStatusChanged,
    required this.onCategoryChanged,
    required this.onToggleViewMode,
  });

  final bool isAr;
  final int totalVisibleCount;
  final FeedSortOption currentSort;
  final bool isGridView;
  final ValueChanged<FeedSortOption> onSortChanged;
  final PostStatus? currentStatus;
  final PostCategory? currentCategory;
  final ValueChanged<PostStatus?> onStatusChanged;
  final ValueChanged<PostCategory?> onCategoryChanged;
  final VoidCallback onToggleViewMode;

  String _sortLabel(FeedSortOption sort, {required bool compact}) {
    switch (sort) {
      case FeedSortOption.activeFirst:
        return isAr ? (compact ? 'نشطة' : 'النشطة أولاً') : 'Active';
      case FeedSortOption.newest:
        return isAr ? 'الأحدث' : 'Newest';
      case FeedSortOption.mostInteractive:
        return isAr ? (compact ? 'تفاعل' : 'الأكثر تفاعلاً') : 'Popular';
      case FeedSortOption.nearest:
        return isAr ? (compact ? 'الأقرب' : 'الأقرب لموقعي') : 'Near';
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final softFill = Theme.of(
      context,
    ).colorScheme.onSurface.withValues(alpha: 0.045);

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 360;
        final actionSpacing = compact ? 4.0 : 8.0;
        return Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      isAr ? 'أحدث البلاغات' : 'Latest Reports',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.tajawal(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: t.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: t.brandPrimary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$totalVisibleCount',
                      style: GoogleFonts.notoNaskhArabic(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: t.brandPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: actionSpacing),
            PopupMenuButton<FeedSortOption>(
              tooltip: isAr ? 'ترتيب النتائج' : 'Sort',
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              onSelected: (val) {
                HapticFeedback.selectionClick();
                onSortChanged(val);
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: FeedSortOption.activeFirst,
                  child: Text(isAr ? 'النشطة أولاً' : 'Active first'),
                ),
                PopupMenuItem(
                  value: FeedSortOption.newest,
                  child: Text(isAr ? 'الأحدث أولاً' : 'Newest first'),
                ),
                PopupMenuItem(
                  value: FeedSortOption.mostInteractive,
                  child: Text(isAr ? 'الأكثر تفاعلاً' : 'Most active'),
                ),
                PopupMenuItem(
                  value: FeedSortOption.nearest,
                  child: Text(isAr ? 'الأقرب لموقعي' : 'Nearest to me'),
                ),
              ],
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 8 : 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: softFill,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.sort_rounded, size: 15, color: t.brandPrimary),
                    const SizedBox(width: 5),
                    Text(
                      _sortLabel(currentSort, compact: compact),
                      style: GoogleFonts.notoNaskhArabic(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: t.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.expand_more_rounded,
                      size: 15,
                      color: t.textMuted,
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(width: actionSpacing),
            PopupMenuButton<Object>(
              tooltip: isAr ? 'تصفية البلاغات' : 'Filter reports',
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              onSelected: (value) {
                HapticFeedback.selectionClick();
                if (value is PostStatus ||
                    value is String && value == 'status-all') {
                  onStatusChanged(value is PostStatus ? value : null);
                } else if (value is PostCategory ||
                    value is String && value == 'category-all') {
                  onCategoryChanged(value is PostCategory ? value : null);
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  enabled: false,
                  height: 36,
                  child: Text(
                    isAr ? 'الحالة' : 'Status',
                    style: GoogleFonts.notoNaskhArabic(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: t.textMuted,
                    ),
                  ),
                ),
                PopupMenuItem(
                  value: 'status-all',
                  child: Text(isAr ? 'كل الحالات' : 'All statuses'),
                ),
                PopupMenuItem(
                  value: PostStatus.missing,
                  child: Text(isAr ? 'مفقود' : 'Missing'),
                ),
                PopupMenuItem(
                  value: PostStatus.found,
                  child: Text(isAr ? 'تم العثور عليه' : 'Found'),
                ),
                const PopupMenuDivider(),
                PopupMenuItem(
                  enabled: false,
                  height: 36,
                  child: Text(
                    isAr ? 'الفئة' : 'Category',
                    style: GoogleFonts.notoNaskhArabic(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: t.textMuted,
                    ),
                  ),
                ),
                PopupMenuItem(
                  value: 'category-all',
                  child: Text(isAr ? 'كل الفئات' : 'All categories'),
                ),
                ...PostCategory.values.map(
                  (category) => PopupMenuItem(
                    value: category,
                    child: Text(category.label(isAr)),
                  ),
                ),
              ],
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: currentStatus != null || currentCategory != null
                      ? t.brandPrimary.withValues(alpha: 0.12)
                      : softFill,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.tune_rounded,
                  size: 16,
                  color: currentStatus != null || currentCategory != null
                      ? t.brandPrimary
                      : t.textSecondary,
                ),
              ),
            ),
            SizedBox(width: actionSpacing),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                color: isGridView
                    ? t.brandPrimary.withValues(alpha: 0.12)
                    : softFill,
                borderRadius: BorderRadius.circular(13),
              ),
              child: IconButton(
                tooltip: isGridView
                    ? (isAr ? 'عرض القائمة' : 'List view')
                    : (isAr ? 'عرض الشبكة' : 'Grid view'),
                constraints: const BoxConstraints.tightFor(
                  width: 44,
                  height: 44,
                ),
                padding: EdgeInsets.zero,
                onPressed: () {
                  HapticFeedback.selectionClick();
                  onToggleViewMode();
                },
                icon: Icon(
                  isGridView
                      ? Icons.view_agenda_outlined
                      : Icons.grid_view_rounded,
                  size: 16,
                  color: isGridView ? t.brandPrimary : t.textSecondary,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
