import 'package:material_ui/material_ui.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';
import 'package:mafqud/core/theme/app_dimens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';

class ProfileTabSwitcher extends StatelessWidget {
  const ProfileTabSwitcher({
    super.key,
    required this.isAr,
    required this.selectedTab,
    required this.onTabChanged,
  });

  final bool isAr;
  final int selectedTab;
  final ValueChanged<int> onTabChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Row(
        children: [
          Expanded(
            child: _TabButton(
              index: 0,
              icon: CupertinoIcons.doc_text,
              label: isAr ? 'بلاغاتي' : 'My Reports',
              selectedTab: selectedTab,
              onTap: onTabChanged,
              t: t,
            ),
          ),
          Expanded(
            child: _TabButton(
              index: 1,
              icon: CupertinoIcons.bookmark,
              label: isAr ? 'محفوظاتي' : 'Saved',
              selectedTab: selectedTab,
              onTap: onTabChanged,
              t: t,
            ),
          ),
          Expanded(
            child: _TabButton(
              index: 2,
              icon: CupertinoIcons.settings,
              label: isAr ? 'الإعدادات' : 'Settings',
              selectedTab: selectedTab,
              onTap: onTabChanged,
              t: t,
            ),
          ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.index,
    required this.icon,
    required this.label,
    required this.selectedTab,
    required this.onTap,
    required this.t,
  });

  final int index;
  final IconData icon;
  final String label;
  final int selectedTab;
  final ValueChanged<int> onTap;
  final AppColorTokens t;

  @override
  Widget build(BuildContext context) {
    final selected = selectedTab == index;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap(index);
      },
      child: AnimatedContainer(
        duration: AppMotion.fast,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? t.brandPrimary : null,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? t.brandOnPrimary : t.textMuted,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.notoNaskhArabic(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? t.brandOnPrimary : t.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
