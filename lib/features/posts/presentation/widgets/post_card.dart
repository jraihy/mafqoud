import 'package:flutter_animate/flutter_animate.dart';
import 'package:mafqud/core/presentation/widgets/app_shimmer.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/theme/app_dimens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/core/utils/time_ago.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/posts/application/posts_providers.dart';
import 'package:mafqud/features/posts/presentation/pages/post_detail_page.dart';
import 'package:mafqud/features/posts/presentation/post_visuals.dart';
import 'package:mafqud/core/models/report_post.dart';

class PostCard extends ConsumerWidget {
  const PostCard({
    required this.post,
    this.heroTagPrefix,
    super.key,
  });

  final ReportPost post;
  final String? heroTagPrefix;

  String get heroTag {
    final prefix = heroTagPrefix != null ? '$heroTagPrefix-' : '';
    return '${prefix}post-image-${post.id}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(isArabicProvider);
    final t = context.tokens;
    final myUid = ref.watch(firebaseUserStreamProvider).value?.uid;
    final liked = post.likedByUser(myUid);
    final savedIds = ref.watch(savedPostIdsProvider).value ?? const <String>[];
    final isSaved = savedIds.contains(post.id);
    final accent = post.accent(t);

    return Container(
          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
          decoration: BoxDecoration(
            color: t.surfaceCard,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: t.borderSubtle, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: t.shadow.withValues(alpha: 0.04),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildImageBanner(context, t, accent, isAr),
                _buildContent(context, t, isAr),
                _buildActionBar(context, ref, t, accent, liked, isSaved, isAr),
              ],
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 250.ms)
        .slideY(begin: 0.03, end: 0, curve: Curves.easeOut);
  }

  Widget _buildImageBanner(
    BuildContext context,
    AppColorTokens t,
    Color accent,
    bool isAr,
  ) {
    final hasImage = post.imageUrl.isNotEmpty;
    return Stack(
      children: [
        Hero(
          tag: heroTag,
          child: SizedBox(
            height: hasImage ? 220 : 105,
            width: double.infinity,
            child: _buildImage(t, accent),
          ),
        ),
        PositionedDirectional(
          top: 10,
          end: 10,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _pill(post.status.label(isAr), accent, Colors.white),
              const SizedBox(width: 6),
              _pill(post.category.label(isAr), t.scrim, Colors.white),
            ],
          ),
        ),
        if (post.imageUrls.length > 1)
          PositionedDirectional(
            bottom: 10,
            start: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: t.scrim.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.photo_library_outlined,
                    size: 12,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    context.l10n.photoCount(post.imageUrls.length),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (post.resolution != PostResolution.open)
          PositionedDirectional(
            bottom: 10,
            end: 10,
            child: _pill(
              post.resolution.label(isAr),
              post.resolution == PostResolution.resolved ? t.success : t.scrim,
              Colors.white,
            ),
          ),
      ],
    );
  }

  Widget _pill(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: bg.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18), width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        text,
        style: GoogleFonts.tajawal(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }

  Widget _buildImage(AppColorTokens t, Color accent) {
    Widget fallback() => Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            post.accentContainer(t),
            t.surfaceCard,
          ],
        ),
      ),
      child: Center(
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            shape: BoxShape.circle,
            border: Border.all(color: accent.withValues(alpha: 0.28), width: 1.2),
          ),
          child: Icon(post.category.icon, size: 26, color: accent),
        ),
      ),
    );

    if (post.imageUrl.isEmpty) return fallback();
    return Image.network(
      post.imageUrl,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      cacheWidth: 800,
      semanticLabel: post.title,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return AppShimmer(
          child: Container(
            color: t.shimmerBase,
            width: double.infinity,
            height: double.infinity,
          ),
        );
      },
      errorBuilder: (_, _, _) => fallback(),
    );
  }

  Widget _buildActionBar(
    BuildContext context,
    WidgetRef ref,
    AppColorTokens t,
    Color accent,
    bool liked,
    bool isSaved,
    bool isAr,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: t.surfaceCard,
        border: Border(top: BorderSide(color: t.borderSubtle, width: 0.8)),
      ),
      child: Row(
        children: [
          _actionPill(
            context: context,
            onTap: () {
              HapticFeedback.lightImpact();
              ref.read(likeControllerProvider.notifier).toggle(post);
            },
            tooltip: liked
                ? (isAr ? 'إزالة الإعجاب' : 'Unlike')
                : (isAr ? 'إعجاب' : 'Like'),
            background: liked ? t.statusUrgentContainer : t.surfaceElevated,
            border: liked ? t.statusUrgent : t.borderSubtle,
            child: Row(
              children: [
                Icon(
                      liked
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      size: 17,
                      color: liked ? t.statusUrgent : t.textMuted,
                    )
                    .animate(target: liked ? 1 : 0)
                    .scale(
                      duration: 200.ms,
                      curve: Curves.easeOutBack,
                      begin: const Offset(0.85, 0.85),
                      end: const Offset(1.15, 1.15),
                    ),
                const SizedBox(width: 6),
                Text(
                  post.likesCount.toString(),
                  style: GoogleFonts.tajawal(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: liked ? t.statusUrgent : t.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          _actionPill(
            context: context,
            onTap: () {
              HapticFeedback.selectionClick();
              _openDetail(context);
            },
            tooltip: isAr ? 'فتح التعليقات' : 'Open comments',
            background: t.brandPrimary.withValues(alpha: 0.08),
            border: t.brandPrimary.withValues(alpha: 0.3),
            child: Row(
              children: [
                Icon(
                  Icons.mode_comment_outlined,
                  size: 17,
                  color: t.brandPrimary,
                ),
                const SizedBox(width: 6),
                Text(
                  post.commentsCount.toString(),
                  style: GoogleFonts.tajawal(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: t.brandPrimary,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          Tooltip(
            message: isSaved
                ? (isAr ? 'إزالة من المحفوظات' : 'Remove from saved')
                : (isAr ? 'حفظ للمتابعة لاحقًا' : 'Save for later'),
            child: IconButton(
              onPressed: () {
                HapticFeedback.lightImpact();
                ref
                    .read(savePostControllerProvider.notifier)
                    .toggle(postId: post.id, currentlySaved: isSaved);
              },
              icon: Icon(
                isSaved
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                color: isSaved ? t.brandPrimary : t.textMuted,
              ),
            ),
          ),
          Semantics(
            button: true,
            label: isAr ? 'فتح تفاصيل البلاغ' : 'Open report details',
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.md),
              onTap: () {
                HapticFeedback.selectionClick();
                _openDetail(context);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child: Row(
                  children: [
                    Text(
                      isAr ? 'التفاصيل' : 'Details',
                      style: GoogleFonts.tajawal(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: t.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Icon(
                      isAr
                          ? Icons.arrow_back_rounded
                          : Icons.arrow_forward_rounded,
                      size: 14,
                      color: t.textPrimary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionPill({
    required BuildContext context,
    required VoidCallback onTap,
    required String tooltip,
    required Color background,
    required Color border,
    required Widget child,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: AnimatedContainer(
            duration: AppMotion.fast,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: border),
            ),
            child: child,
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, AppColorTokens t, bool isAr) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        12,
        AppSpacing.lg,
        12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (post.reporterName.isNotEmpty) ...[
            Row(
              children: [
                Icon(
                  Icons.person_outline_rounded,
                  size: 14,
                  color: t.brandPrimary,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    post.reporterName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.tajawal(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: t.textSecondary,
                    ),
                  ),
                ),
                if (post.isAuthorVerified) ...[
                  const SizedBox(width: 4),
                  Tooltip(
                    message: isAr ? 'حساب موثق' : 'Verified account',
                    child: Icon(
                      Icons.verified_rounded,
                      size: 14,
                      color: t.brandPrimary,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 5),
          ],
          Text(
            post.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.tajawal(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: t.textPrimary,
              height: 1.35,
            ),
          ),
          if (post.body.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              post.body,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: t.textSecondary,
                height: 1.45,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.location_on_outlined, size: 14, color: t.brandPrimary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  post.location.isNotEmpty
                      ? post.location
                      : (post.geoPoint != null
                            ? (isAr ? 'موقع محدد على الخريطة' : 'Pinned on map')
                            : (isAr ? 'غير محدد' : 'Not specified')),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.tajawal(fontSize: 12, color: t.textMuted, fontWeight: FontWeight.w500),
                ),
              ),
              Icon(Icons.access_time_rounded, size: 13, color: t.textMuted),
              const SizedBox(width: 4),
              Text(
                timeAgoLabel(post.createdAt, isArabic: isAr),
                style: GoogleFonts.tajawal(fontSize: 11, color: t.textMuted, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openDetail(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => PostDetailPage(postId: post.id, heroTag: heroTag)));
  }
}
