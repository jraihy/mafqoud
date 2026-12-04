import 'package:material_ui/material_ui.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/communities/application/communities_providers.dart';
import 'package:mafqud/features/posts/application/posts_providers.dart';

class ProfileStatsSection extends ConsumerWidget {
  const ProfileStatsSection({super.key, required this.isAr});

  final bool isAr;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final myPosts = ref.watch(myPostsProvider).value ?? const [];
    final joinedCount =
        ref.watch(joinedCommunityIdsProvider).value?.length ?? 0;
    final likesReceived = myPosts.fold<int>(0, (acc, p) => acc + p.likesCount);

    return Row(
      children: [
        Expanded(
          child: _StatCard(
            value: '${myPosts.length}',
            label: isAr ? 'بلاغاتي' : 'My Reports',
            icon: Icons.report_outlined,
            bg: t.statusUrgentContainer,
            color: t.statusUrgent,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            value: '$joinedCount',
            label: isAr ? 'المجتمعات' : 'Communities',
            icon: CupertinoIcons.person_2,
            bg: t.statusFoundContainer,
            color: t.success,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            value: '$likesReceived',
            label: isAr ? 'إعجابات' : 'Likes',
            icon: CupertinoIcons.heart,
            bg: t.brandPrimary.withValues(alpha: 0.12),
            color: t.brandPrimary,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.bg,
    required this.color,
  });

  final String value;
  final String label;
  final IconData icon;
  final Color bg;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.notoNaskhArabic(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.notoNaskhArabic(
              fontSize: 11,
              color: color.withValues(alpha: 0.85),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
