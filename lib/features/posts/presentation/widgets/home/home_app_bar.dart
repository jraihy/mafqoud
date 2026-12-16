import 'package:material_ui/material_ui.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/constants/app_strings.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/chat/presentation/pages/conversations_list_page.dart';
import 'package:mafqud/features/notifications/application/notifications_providers.dart';
import 'package:mafqud/features/posts/presentation/pages/summary_page.dart';

class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  const HomeAppBar({
    super.key,
    required this.isAr,
    required this.onNotificationTap,
    this.onStatsTap,
    this.isProfileTab = false,
    this.isSettingsOpen = false,
    this.onSettingsTap,
  });

  final bool isAr;
  final VoidCallback onNotificationTap;
  final VoidCallback? onStatsTap;
  final bool isProfileTab;
  final bool isSettingsOpen;
  final VoidCallback? onSettingsTap;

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
          SvgPicture.asset(
            'assets/icons/app_icon.svg',
            width: 38,
            height: 38,
            fit: BoxFit.contain,
            semanticsLabel: isAr ? 'أيقونة تطبيق مفقود' : 'Mafqud app icon',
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
                style: GoogleFonts.notoNaskhArabic(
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
        if (!isProfileTab) ...[
          GestureDetector(
            onTap:
                onStatsTap ??
                () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const SummaryPage())),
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
                    style: GoogleFonts.notoNaskhArabic(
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
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ConversationsListPage(),
                ),
              );
            },
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: softFill,
                shape: BoxShape.circle,
              ),
              child: Icon(
                CupertinoIcons.chat_bubble_text,
                size: 20,
                color: t.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Consumer(
            builder: (context, ref, _) {
              final unreadNotificationsCount = ref.watch(
                unreadNotificationsCountProvider,
              );
              return GestureDetector(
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
                        PositionedDirectional(
                          top: 3,
                          end: 3,
                          child: IgnorePointer(
                            child: Container(
                              constraints: const BoxConstraints(
                                minWidth: 16,
                                minHeight: 16,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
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
              );
            },
          ),
        ] else
          IconButton(
            tooltip: isSettingsOpen
                ? (isAr ? 'رجوع' : 'Back')
                : (isAr ? 'الإعدادات' : 'Settings'),
            onPressed: onSettingsTap,
            icon: Icon(
              isSettingsOpen ? CupertinoIcons.back : CupertinoIcons.gear_alt,
              color: t.brandPrimary,
            ),
          ),
        const SizedBox(width: 20),
      ],
    );
  }
}
