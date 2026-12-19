import 'package:material_ui/material_ui.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';

class HomeBottomNav extends StatelessWidget {
  const HomeBottomNav({
    super.key,
    required this.isAr,
    required this.currentIndex,
    required this.onTabSelected,
    required this.onMiddleActionTap,
  });

  final bool isAr;
  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onMiddleActionTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = context.tokens;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Container(
        key: const ValueKey('home-bottom-nav-surface'),
        height: 68,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: theme.cardTheme.color ?? theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: theme.brightness == Brightness.dark ? 0.24 : 0.10,
              ),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: _NavItem(
                index: 0,
                inactiveIcon: CupertinoIcons.home,
                activeIcon: CupertinoIcons.house_fill,
                label: isAr ? 'الرئيسية' : 'Home',
                currentIndex: currentIndex,
                onTap: onTabSelected,
              ),
            ),
            Expanded(
              child: _NavItem(
                index: 1,
                inactiveIcon: CupertinoIcons.person_2,
                activeIcon: CupertinoIcons.person_2_fill,
                label: isAr ? 'المجتمعات' : 'Communities',
                currentIndex: currentIndex,
                onTap: onTabSelected,
              ),
            ),
            GestureDetector(
              onTap: () {
                HapticFeedback.mediumImpact();
                onMiddleActionTap();
              },
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: t.brandPrimary,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: t.brandPrimary.withValues(alpha: 0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  CupertinoIcons.plus,
                  color: t.brandOnPrimary,
                  size: 26,
                ),
              ),
            ),
            Expanded(
              child: _NavItem(
                index: 2,
                inactiveIcon: CupertinoIcons.chat_bubble,
                activeIcon: CupertinoIcons.chat_bubble_fill,
                label: isAr ? 'الدردشة' : 'Chat',
                /*
                label: isAr ? 'الإشعارات' : 'Alerts',
                */ currentIndex: currentIndex,
                onTap: onTabSelected,
              ),
            ),
            Expanded(
              child: _NavItem(
                index: 3,
                inactiveIcon: CupertinoIcons.person,
                activeIcon: CupertinoIcons.person_fill,
                label: isAr ? 'حسابي' : 'Profile',
                currentIndex: currentIndex,
                onTap: onTabSelected,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.index,
    required this.inactiveIcon,
    required this.activeIcon,
    required this.label,
    required this.currentIndex,
    required this.onTap,
  });

  final int index;
  final IconData inactiveIcon;
  final IconData activeIcon;
  final String label;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final isSelected = currentIndex == index;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap(index);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? t.brandPrimary.withValues(alpha: 0.08)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? activeIcon : inactiveIcon,
              size: 21,
              color: isSelected ? t.brandPrimary : t.textMuted,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.notoNaskhArabic(
                color: isSelected ? t.brandPrimary : t.textMuted,
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
