import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/models/post_category.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';

class HomeCategoriesBar extends StatelessWidget {
  const HomeCategoriesBar({
    super.key,
    required this.isAr,
    required this.selectedCategory,
    required this.onCategorySelected,
  });

  final bool isAr;
  final PostCategory? selectedCategory;
  final ValueChanged<PostCategory?> onCategorySelected;

  @override
  Widget build(BuildContext context) {
    final categories = PostCategory.values;

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: categories.length + 1,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          if (index == 0) {
            final isSelected = selectedCategory == null;
            return _CategoryPill(
              label: isAr ? 'الكل' : 'All',
              icon: Icons.dashboard_rounded,
              isSelected: isSelected,
              onTap: () {
                HapticFeedback.selectionClick();
                onCategorySelected(null);
              },
            );
          }

          final cat = categories[index - 1];
          final isSelected = selectedCategory == cat;

          return _CategoryPill(
            label: cat.label(isAr),
            icon: cat.icon,
            isSelected: isSelected,
            onTap: () {
              HapticFeedback.selectionClick();
              onCategorySelected(isSelected ? null : cat);
            },
          );
        },
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final softFill =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.045);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? t.brandPrimary : softFill,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: isSelected ? t.brandOnPrimary : t.brandPrimary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.notoNaskhArabic(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? t.brandOnPrimary : t.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
