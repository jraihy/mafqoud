import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/models/report_post.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';
import 'package:mafqud/core/theme/app_dimens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/posts/application/posts_providers.dart';
import 'package:mafqud/features/posts/presentation/widgets/post_card.dart';

/// Private reading list for reports a user wants to revisit. Post documents
/// remain the source of truth, so removed or inaccessible posts are skipped.
class SavedPostsPage extends ConsumerWidget {
  const SavedPostsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(isArabicProvider);
    final t = context.tokens;
    final savedIds = ref.watch(savedPostIdsProvider);

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(isAr ? 'البلاغات المحفوظة' : 'Saved reports'),
        ),
        body: savedIds.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(
            child: Text(
              isAr ? 'تعذر تحميل المحفوظات.' : 'Couldn’t load saved reports.',
            ),
          ),
          data: (ids) {
            if (ids.isEmpty) return _emptyState(context, isAr, t);
            final postStates = ids
                .map((id) => ref.watch(postByIdProvider(id)))
                .toList();
            final posts = postStates
                .map((s) => s.value)
                .whereType<ReportPost>()
                .toList();
            if (posts.isEmpty) {
              if (postStates.any((s) => s.isLoading)) {
                return const Center(child: CircularProgressIndicator());
              }
              return _emptyState(context, isAr, t);
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                Text(
                  isAr
                      ? '${posts.length} بلاغ محفوظ'
                      : '${posts.length} saved report${posts.length == 1 ? '' : 's'}',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: t.textMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ...posts.map(
                  (post) => PostCard(post: post, heroTagPrefix: 'saved-page'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _emptyState(BuildContext context, bool isAr, AppColorTokens t) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: t.brandPrimary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.bookmark_border_rounded,
                color: t.brandPrimary,
                size: 30,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isAr ? 'لا توجد بلاغات محفوظة' : 'No saved reports',
              style: GoogleFonts.tajawal(
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isAr
                  ? 'استخدم أيقونة الحفظ على البلاغ لمتابعته لاحقًا.'
                  : 'Use the save icon on a report to follow up later.',
              textAlign: TextAlign.center,
              style: TextStyle(color: t.textMuted, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
