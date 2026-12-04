import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/models/post_status.dart';
import 'package:mafqud/core/models/report_post.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';

class HomeHeroBanner extends StatelessWidget {
  const HomeHeroBanner({
    super.key,
    required this.posts,
    required this.isAr,
    required this.currentStatusFilter,
    required this.onStatusFilterChanged,
    required this.onReportNowTap,
  });

  final List<ReportPost> posts;
  final bool isAr;
  final PostStatus? currentStatusFilter;
  final ValueChanged<PostStatus?> onStatusFilterChanged;
  final VoidCallback onReportNowTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final missingCount =
        posts.where((p) => p.status == PostStatus.missing).length;
    final foundCount =
        posts.where((p) => p.status == PostStatus.found).length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: t.brandPrimary.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'البلاغات النشطة' : 'Live Community Feed',
                      style: GoogleFonts.notoNaskhArabic(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: t.brandPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isAr
                          ? 'معاً لمساعدة الآخرين'
                          : 'Together to help everyone',
                      style: GoogleFonts.tajawal(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: t.textPrimary,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: () {
                  HapticFeedback.mediumImpact();
                  onReportNowTap();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: t.brandPrimary,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.add_rounded,
                        color: t.brandOnPrimary,
                        size: 18,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isAr ? 'إبلاغ جديد' : 'New Report',
                        style: GoogleFonts.notoNaskhArabic(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: t.brandOnPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _QuickStatPill(
                  label: isAr ? 'مفقودات نشطة' : 'Active Missing',
                  count: '$missingCount',
                  icon: Icons.search_rounded,
                  accentColor: t.statusUrgent,
                  isSelected: currentStatusFilter == PostStatus.missing,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onStatusFilterChanged(
                      currentStatusFilter == PostStatus.missing
                          ? null
                          : PostStatus.missing,
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickStatPill(
                  label: isAr ? 'بلاغات موجودات' : 'Found Reports',
                  count: '$foundCount',
                  icon: Icons.check_circle_outline_rounded,
                  accentColor: t.success,
                  isSelected: currentStatusFilter == PostStatus.found,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onStatusFilterChanged(
                      currentStatusFilter == PostStatus.found
                          ? null
                          : PostStatus.found,
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickStatPill extends StatelessWidget {
  const _QuickStatPill({
    required this.label,
    required this.count,
    required this.icon,
    required this.accentColor,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final String count;
  final IconData icon;
  final Color accentColor;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? accentColor.withValues(alpha: 0.12)
              : t.surfaceCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected
                ? accentColor.withValues(alpha: 0.65)
                : Colors.transparent,
            width: 1.4,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: accentColor, size: 17),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    count,
                    style: GoogleFonts.notoNaskhArabic(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: accentColor,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.notoNaskhArabic(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: t.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
