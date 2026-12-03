import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/models/report_post.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/posts/application/posts_providers.dart';
import 'package:mafqud/features/posts/presentation/widgets/post_card.dart';
import 'package:mafqud/features/posts/presentation/widgets/post_card_skeleton.dart';

// ─── My Reports ───────────────────────────────────────────────────────────────

class ProfileMyReportsSection extends ConsumerWidget {
  const ProfileMyReportsSection({super.key, required this.isAr});

  final bool isAr;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final t = context.tokens;
    final myPostsAsync = ref.watch(myPostsProvider);

    return myPostsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: PostCardSkeleton(),
      ),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isAr ? 'تعذر تحميل بلاغاتك.' : 'Couldn\'t load your reports.',
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () => ref.invalidate(myPostsProvider),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (posts) {
        if (posts.isEmpty) {
          return _EmptyState(
            icon: Icons.inbox_outlined,
            title: isAr ? 'لم تنشر أي بلاغ بعد' : 'No reports submitted yet',
            subtitle: isAr
                ? 'عند نشر بلاغ عن مفقود أو موجود، ستتمكن من إدارته ومتابعة حالته هنا.'
                : 'When you post a lost or found report, you can manage and track it here.',
            theme: theme,
            t: t,
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Text(
                isAr
                    ? 'جميع بلاغاتي (${posts.length})'
                    : 'All My Reports (${posts.length})',
                style: GoogleFonts.notoNaskhArabic(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: t.textPrimary,
                ),
              ),
            ),
            ...posts.map(
              (post) => PostCard(post: post, heroTagPrefix: 'profile-my'),
            ),
          ],
        );
      },
    );
  }
}

// ─── Saved Reports ────────────────────────────────────────────────────────────

class ProfileSavedReportsSection extends ConsumerWidget {
  const ProfileSavedReportsSection({super.key, required this.isAr});

  final bool isAr;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final savedIds = ref.watch(savedPostIdsProvider);

    return savedIds.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: PostCardSkeleton(),
      ),
      error: (err, stack) => Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isAr ? 'تعذر تحميل المحفوظات.' : 'Couldn\'t load saved reports.',
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () => ref.invalidate(savedPostIdsProvider),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (ids) {
        final posts = ids
            .map((id) => ref.watch(postByIdProvider(id)).value)
            .whereType<ReportPost>()
            .toList();

        if (ids.isEmpty) {
          return _EmptyState(
            icon: Icons.bookmark_border_rounded,
            title: isAr
                ? 'لا توجد بلاغات محفوظة بعد'
                : 'No saved reports yet',
            subtitle: isAr
                ? 'يمكنك حفظ أي بلاغ ترغب بمتابعته لاحقاً عبر زر الحفظ في تفاصيل البلاغ.'
                : 'You can bookmark reports to track them later using the save button.',
            theme: Theme.of(context),
            t: t,
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Text(
                isAr
                    ? 'المحفوظات (${ids.length})'
                    : 'Saved Reports (${ids.length})',
                style: GoogleFonts.notoNaskhArabic(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: t.textPrimary,
                ),
              ),
            ),
            ...posts.map(
              (post) => PostCard(post: post, heroTagPrefix: 'profile-saved'),
            ),
          ],
        );
      },
    );
  }
}

// ─── Shared empty-state widget ─────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.theme,
    required this.t,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final ThemeData theme;
  final dynamic t; // AppColorTokens

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 48,
            color: t.textMuted.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: GoogleFonts.notoNaskhArabic(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: t.textMuted,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
