import 'package:material_ui/material_ui.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/constants/app_strings.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/posts/presentation/pages/summary_page.dart';
import 'package:mafqud/features/notifications/application/notifications_providers.dart';

class HomeAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const HomeAppBar({
    super.key,
    required this.isAr,
    required this.onNotificationTap,
    this.onStatsTap,
    this.isProfileTab = false,
    this.isPlatformAdmin = false,
    this.onAdminTap,
    this.isSettingsOpen = false,
    this.onSettingsTap,
  });

  final bool isAr;
  final VoidCallback onNotificationTap;
  final VoidCallback? onStatsTap;
  final bool isProfileTab;
  final bool isPlatformAdmin;
  final VoidCallback? onAdminTap;
  final bool isSettingsOpen;
  final VoidCallback? onSettingsTap;

  @override
  Size get preferredSize => const Size.fromHeight(68);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fgColor = isDark ? Colors.white : const Color(0xFF0A2E5C);
    final pillFill = isDark
        ? const Color(0xFF13223B).withValues(alpha: 0.72)
        : Colors.white.withValues(alpha: 0.80);
    final pillBorder = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : const Color(0xFF0A2E5C).withValues(alpha: 0.08);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);

    return Directionality(
      textDirection: TextDirection.ltr,
      child: AppBar(
        toolbarHeight: 68,
        backgroundColor: Colors.transparent,
        foregroundColor: fgColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        leadingWidth: isProfileTab ? 64 : 132,
        leading: isProfileTab
            ? IconButton(
                tooltip: isSettingsOpen
                    ? (isAr ? 'رجوع' : 'Back')
                    : (isAr ? 'الإعدادات' : 'Settings'),
                onPressed: onSettingsTap,
                icon: Icon(
                  isSettingsOpen
                      ? CupertinoIcons.back
                      : CupertinoIcons.gear_alt,
                  color: fgColor,
                ),
              )
            : _HeaderAction(
                icon: Icons.bar_chart_rounded,
                label: isAr ? 'الإحصائيات' : 'Stats',
                onTap:
                    onStatsTap ??
                    () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const SummaryPage()),
                    ),
                fill: pillFill,
                border: pillBorder,
                iconColor: isDark
                    ? const Color(0xFF60A5FA)
                    : t.brandPrimary,
                textColor: fgColor,
                isDark: isDark,
              ),
        title: Directionality(
          textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SvgPicture.asset(
                'assets/icons/app_icon.svg',
                width: 28,
                height: 28,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  AppStrings.appName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.tajawal(
                    fontSize: 22,
                    height: 1.15,
                    letterSpacing: isAr ? 0 : 0.2,
                    fontWeight: FontWeight.w900,
                    color: fgColor,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: isProfileTab
            ? (isPlatformAdmin
                  ? [
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 10),
                        child: IconButton(
                          tooltip: isAr ? 'لوحة الإدارة' : 'Admin dashboard',
                          onPressed: onAdminTap,
                          style: IconButton.styleFrom(
                            backgroundColor: pillFill,
                            foregroundColor: fgColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(color: pillBorder),
                            ),
                          ),
                          icon: const Icon(
                            Icons.admin_panel_settings_outlined,
                            size: 21,
                          ),
                        ),
                      ),
                    ]
                  : const [SizedBox(width: 12)])
            : [
                IconButton(
                  tooltip: isAr ? 'الإشعارات' : 'Notifications',
                  onPressed: onNotificationTap,
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Icon(CupertinoIcons.bell, color: fgColor),
                      if (unreadCount > 0)
                        Positioned(
                          right: -8,
                          top: -8,
                          child: Container(
                            constraints: const BoxConstraints(
                              minWidth: 17,
                              minHeight: 17,
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              unreadCount > 99 ? '99+' : '$unreadCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
              ],
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.fill,
    required this.border,
    required this.iconColor,
    required this.textColor,
    required this.isDark,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color fill;
  final Color border;
  final Color iconColor;
  final Color textColor;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: iconColor),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.tajawal(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: textColor,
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
}
