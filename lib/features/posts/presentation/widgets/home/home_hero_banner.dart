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
  });

  final List<ReportPost> posts;
  final bool isAr;
  final PostStatus? currentStatusFilter;
  final ValueChanged<PostStatus?> onStatusFilterChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final missingCount = posts
        .where((p) => p.status == PostStatus.missing && !p.resolution.isClosed)
        .length;
    final foundCount = posts
        .where((p) => p.status == PostStatus.found && !p.resolution.isClosed)
        .length;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: t.brandPrimary.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _QuickStatPill(
                  label: isAr ? 'مفقودات نشطة' : 'Active missing',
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
                  label: isAr
                      ? 'بلاغات موجودات'
                      : (foundCount == 1 ? 'Found report' : 'Found reports'),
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: accentColor, size: 22),
            const SizedBox(height: 6),
            Text(
              count,
              style: GoogleFonts.notoNaskhArabic(
                fontSize: 18,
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
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: t.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
