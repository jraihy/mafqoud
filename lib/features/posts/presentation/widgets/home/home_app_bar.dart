import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/constants/app_strings.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/posts/presentation/pages/summary_page.dart';

class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  const HomeAppBar({
    super.key,
    required this.isAr,
    required this.unreadNotificationsCount,
    required this.onNotificationTap,
  });

  final bool isAr;
  final int unreadNotificationsCount;
  final VoidCallback onNotificationTap;

  @override
  Size get preferredSize => const Size.fromHeight(68);

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final theme = Theme.of(context);
    final softFill = theme.colorScheme.onSurface.withValues(alpha: 0.045);

    return AppBar(
      toolbarHeight: 68,
      backgroundColor: theme.scaffoldBackgroundColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 20,
      title: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: t.brandPrimary,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              CupertinoIcons.search,
              color: t.brandOnPrimary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppStrings.appName,
                style: GoogleFonts.tajawal(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.3,
                  color: t.textPrimary,
                ),
              ),
              Text(
                isAr ? 'دليل المفقودات' : 'Lost & Found Hub',
                style: GoogleFonts.cairo(
                  fontSize: 10.5,
                  color: t.textMuted,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        GestureDetector(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const SummaryPage()),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            decoration: BoxDecoration(
              color: softFill,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  CupertinoIcons.chart_bar,
                  size: 16,
                  color: t.brandPrimary,
                ),
                const SizedBox(width: 6),
                Text(
                  isAr ? 'الإحصائيات' : 'Stats',
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: t.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: onNotificationTap,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: softFill,
              shape: BoxShape.circle,
            ),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Icon(
                  CupertinoIcons.bell,
                  size: 20,
                  color: unreadNotificationsCount > 0
                      ? t.brandPrimary
                      : t.textSecondary,
                ),
                if (unreadNotificationsCount > 0)
                  Positioned(
                    top: 3,
                    right: 3,
                    child: IgnorePointer(
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: t.danger,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: theme.scaffoldBackgroundColor,
                            width: 1.5,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            unreadNotificationsCount > 9
                                ? '9+'
                                : '$unreadNotificationsCount',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: t.textOnBrand,
                              fontSize: 8.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 20),
      ],
    );
  }
}
