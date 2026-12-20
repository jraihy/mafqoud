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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final missingCount = posts
        .where((p) => p.status == PostStatus.missing && !p.resolution.isClosed)
        .length;
    final foundCount = posts
        .where((p) => p.status == PostStatus.found && !p.resolution.isClosed)
        .length;

    return Row(
      children: [
        Expanded(
          child: _QuickStatPill(
            label: isAr ? 'مفقودات نشطة' : 'Active missing',
            count: '$missingCount',
            icon: Icons.search_rounded,
            accentColor: t.statusUrgent,
            gradientColors: isDark
                ? const [Color(0xFF2B1221), Color(0xFF191224)]
                : const [Color(0xFFFFF1F2), Color(0xFFFFE4E6)],
            isDark: isDark,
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
            gradientColors: isDark
                ? const [Color(0xFF0A2B26), Color(0xFF0B1C26)]
                : const [Color(0xFFECFDF5), Color(0xFFD1FAE5)],
            isDark: isDark,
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
    );
  }
}

class _QuickStatPill extends StatelessWidget {
  const _QuickStatPill({
    required this.label,
    required this.count,
    required this.icon,
    required this.accentColor,
    required this.gradientColors,
    required this.isDark,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final String count;
  final IconData icon;
  final Color accentColor;
  final List<Color> gradientColors;
  final bool isDark;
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradientColors,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? accentColor.withValues(alpha: 0.78)
                : accentColor.withValues(alpha: isDark ? 0.28 : 0.18),
            width: isSelected ? 1.8 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: accentColor.withValues(alpha: isDark ? 0.16 : 0.10),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: isDark ? 0.20 : 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: accentColor, size: 19),
            ),
            const SizedBox(height: 8),
            Text(
              count,
              style: GoogleFonts.tajawal(
                fontSize: 21,
                fontWeight: FontWeight.w900,
                color: accentColor,
                height: 1.05,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.tajawal(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: t.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
