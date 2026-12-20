import 'package:flutter_animate/flutter_animate.dart';
import 'package:mafqud/core/presentation/widgets/app_shimmer.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mafqud/core/services/app_feedback.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/theme/app_dimens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/core/utils/text_direction_utils.dart';
import 'package:mafqud/core/utils/time_ago.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/posts/application/posts_providers.dart';
import 'package:mafqud/features/posts/presentation/pages/create_post_page.dart';
import 'package:mafqud/features/posts/presentation/pages/post_detail_page.dart';
import 'package:mafqud/features/posts/presentation/post_visuals.dart';
import 'package:mafqud/features/posts/presentation/widgets/post_author_avatar.dart';
import 'package:mafqud/core/models/report_post.dart';
import 'package:mafqud/core/models/report_issue.dart';
import 'package:mafqud/features/posts/data/moderation_repository.dart';
import 'package:mafqud/features/chat/application/chat_providers.dart';
import 'package:mafqud/features/chat/presentation/pages/private_chat_page.dart';

class PostCard extends ConsumerWidget {
  const PostCard({
    required this.post,
    this.heroTagPrefix,
    this.onSaveChanged,
    super.key,
  });

  final ReportPost post;
  final String? heroTagPrefix;
  final void Function(ReportPost post, bool isNowSaved)? onSaveChanged;

  String get heroTag {
    final prefix = heroTagPrefix != null ? '$heroTagPrefix-' : '';
    return '${prefix}post-image-${post.id}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(isArabicProvider);
    final t = context.tokens;
    final myUid = ref.watch(
      supabaseUserStreamProvider.select((s) => s.value?.id),
    );
    final liked = post.likedByUser(myUid);
    final isSaved = ref.watch(
      savedPostIdsProvider.select((s) => s.value?.contains(post.id) ?? false),
    );
    final accent = post.accent(t);
    final isOwner = myUid == post.ownerUid;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _openDetail(context),
            child: Container(
              decoration: BoxDecoration(
                color: t.surfaceElevated,
                borderRadius: BorderRadius.circular(AppRadius.xl),
                border: Border.all(color: t.borderSubtle, width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: t.shadow.withValues(alpha: 0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildContent(
                      context,
                      ref,
                      t,
                      isAr,
                      accent,
                      isOwner,
                    ),
                    _buildImageBanner(context, t, accent, isAr),
                    _buildActionBar(
                      context,
                      ref,
                      t,
                      accent,
                      liked,
                      isSaved,
                      isAr,
                      isOwner,
                    ),
                  ],
                ),
              ),
            ),
          )
          .animate()
          .fadeIn(duration: 250.ms)
          .slideY(begin: 0.03, end: 0, curve: Curves.easeOut),
    );
  }

  Widget _buildImageBanner(
    BuildContext context,
    AppColorTokens t,
    Color accent,
    bool isAr,
  ) {
    final hasImage = post.imageUrl.isNotEmpty;
    if (!hasImage) return const SizedBox.shrink();
    return Stack(
      children: [
        Hero(
          tag: heroTag,
          child: SizedBox(
            height: hasImage ? 220 : 105,
            width: double.infinity,
            child: ColoredBox(
              color: t.surfaceElevated,
              child: _buildImage(t, accent),
            ),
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
                border: Border.all(color: t.textOnBrand.withValues(alpha: 0.2)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(CupertinoIcons.photo, size: 12, color: t.textOnBrand),
                  const SizedBox(width: 4),
                  Text(
                    context.l10n.photoCount(post.imageUrls.length),
                    style: TextStyle(
                      color: t.textOnBrand,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _pill(String text, Color bg, Color fg) {
    final isSolid = bg.a >= 0.8;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSolid ? 10 : 8,
        vertical: isSolid ? 4.5 : 2.5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: isSolid
              ? Colors.white.withValues(alpha: 0.18)
              : fg.withValues(alpha: 0.16),
          width: 0.8,
        ),
        boxShadow: isSolid
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.16),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Text(
        text,
        style: GoogleFonts.tajawal(
          fontSize: isSolid ? 11 : 10.5,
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
          colors: [post.accentContainer(t), t.surfaceCard],
        ),
      ),
      child: Center(
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            shape: BoxShape.circle,
            border: Border.all(
              color: accent.withValues(alpha: 0.28),
              width: 1.2,
            ),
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
    bool isOwner,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: t.surfaceElevated,
        border: Border(top: BorderSide(color: t.borderSubtle, width: 0.8)),
      ),
      child: Row(
        children: [
          _actionPill(
            context: context,
            onTap: () async {
              AppFeedback.light();
              final messenger = ScaffoldMessenger.of(context);
              final myUid = ref.read(supabaseUserStreamProvider).value?.id;
              if (myUid == null) {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      isAr
                          ? 'يرجى تسجيل الدخول أولاً للإعجاب.'
                          : 'Please sign in to like reports.',
                    ),
                  ),
                );
                return;
              }
              final ok = await ref
                  .read(likeControllerProvider.notifier)
                  .toggle(post);
              if (!ok) {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      isAr
                          ? 'تعذر تحديث الإعجاب. حاول مرة أخرى.'
                          : "Couldn't update like. Try again.",
                    ),
                  ),
                );
              }
            },
            tooltip: liked
                ? (isAr ? 'إزالة الإعجاب' : 'Unlike')
                : (isAr ? 'إعجاب' : 'Like'),
            background: liked ? t.statusUrgentContainer : t.surfaceElevated,
            border: liked ? t.statusUrgent : t.borderSubtle,
            child: Row(
              children: [
                Icon(
                      liked ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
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
              AppFeedback.selection();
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
          if (!isOwner && !post.commentsOnly) ...[
            const SizedBox(width: 6),
            Tooltip(
              message: isAr ? 'مراسلة الناشر على الخاص' : 'Message author',
              child: IconButton(
                constraints: const BoxConstraints.tightFor(
                  width: 34,
                  height: 34,
                ),
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                onPressed: () => _openPrivateChat(context, ref, isAr),
                icon: Icon(
                  Icons.mail_outline_rounded,
                  size: 19,
                  color: t.brandPrimary,
                ),
              ),
            ),
          ],
          const Spacer(),
          Tooltip(
            message: isSaved
                ? (isAr ? 'إزالة من المحفوظات' : 'Remove from saved')
                : (isAr ? 'حفظ للمتابعة لاحقًا' : 'Save for later'),
            child: IconButton(
              onPressed: () async {
                AppFeedback.light();
                final messenger = ScaffoldMessenger.of(context);
                final myUid = ref.read(supabaseUserStreamProvider).value?.id;
                if (myUid == null) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        isAr
                            ? 'يرجى تسجيل الدخول أولاً لحفظ البلاغات.'
                            : 'Please sign in to save reports.',
                      ),
                    ),
                  );
                  return;
                }
                final ok = await ref
                    .read(savePostControllerProvider.notifier)
                    .toggle(postId: post.id, currentlySaved: isSaved);
                if (!ok) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        isAr
                            ? 'تعذر تحديث المحفوظات. حاول مرة أخرى.'
                            : "Couldn't update saved list. Try again.",
                      ),
                    ),
                  );
                  return;
                }
                onSaveChanged?.call(post, !isSaved);
              },
              icon: Icon(
                isSaved
                    ? CupertinoIcons.bookmark_fill
                    : CupertinoIcons.bookmark,
                color: isSaved ? t.brandPrimary : t.textMuted,
              ),
            ),
          ),
          if (!isOwner)
            Semantics(
              button: true,
              label: isAr ? 'الإبلاغ عن البلاغ' : 'Report this post',
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.md),
                onTap: () => _showReportReason(context, ref, isAr),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  child: Row(
                    children: [
                      Text(
                        isAr ? 'إبلاغ عن مخالفة' : 'Report',
                        style: GoogleFonts.tajawal(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: t.statusUrgent,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Icon(CupertinoIcons.flag, size: 14, color: t.statusUrgent),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _openPrivateChat(
    BuildContext context,
    WidgetRef ref,
    bool isAr,
  ) async {
    final myUid = ref.read(supabaseUserStreamProvider).value?.id;
    if (myUid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'يرجى تسجيل الدخول لمراسلة الناشر.'
                : 'Please sign in to message the author.',
          ),
        ),
      );
      return;
    }
    if (myUid == post.ownerUid) return;

    try {
      final conversation = await ref
          .read(chatControllerProvider.notifier)
          .openOrCreateConversation(postId: post.id, ownerUid: post.ownerUid);
      if (!context.mounted || conversation == null) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PrivateChatPage(conversation: conversation),
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تعذر فتح المحادثة. حاول مرة أخرى.'
                : 'Could not open the conversation. Try again.',
          ),
        ),
      );
    }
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

  Widget _buildActionsMenu(
    BuildContext context,
    WidgetRef ref,
    AppColorTokens t,
    bool isAr,
    bool isOwner,
  ) {
    return PopupMenuButton<_PostCardAction>(
      enabled: !ref.watch(deletePostControllerProvider).isLoading,
      tooltip: isAr ? 'إجراءات البلاغ' : 'Report actions',
      padding: EdgeInsets.zero,
      position: PopupMenuPosition.under,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Icon(Icons.more_vert_rounded, color: t.textMuted, size: 22),
      ),
      onSelected: (action) {
        switch (action) {
          case _PostCardAction.edit:
            _editPost(context);
          case _PostCardAction.delete:
            _confirmDelete(context, ref, isAr);
          case _PostCardAction.report:
            _showReportReason(context, ref, isAr);
        }
      },
      itemBuilder: (context) => [
        if (isOwner)
          PopupMenuItem(
            value: _PostCardAction.edit,
            child: Row(
              children: [
                const Icon(Icons.edit_outlined, size: 18),
                const SizedBox(width: 10),
                Text(isAr ? 'تعديل البلاغ' : 'Edit report'),
              ],
            ),
          ),
        if (!isOwner)
          PopupMenuItem(
            value: _PostCardAction.report,
            child: Row(
              children: [
                Icon(Icons.flag_outlined, size: 18, color: t.statusUrgent),
                const SizedBox(width: 10),
                Text(isAr ? 'الإبلاغ عن البلاغ' : 'Report post'),
              ],
            ),
          ),
        if (isOwner)
          PopupMenuItem(
            value: _PostCardAction.delete,
            child: Row(
              children: [
                Icon(Icons.delete_outline, size: 18, color: t.danger),
                const SizedBox(width: 10),
                Text(
                  isAr ? 'حذف البلاغ' : 'Delete report',
                  style: TextStyle(color: t.danger),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    AppColorTokens t,
    bool isAr,
    Color accent,
    bool isOwner,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 12, AppSpacing.lg, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    PostAuthorAvatar(
                      photoUrl: post.authorPhotoUrl,
                      tokens: t,
                      radius: 17,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  post.reporterName.isNotEmpty
                                      ? post.reporterName
                                      : (isAr ? 'مستخدم' : 'User'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.tajawal(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: t.textPrimary,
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
                          const SizedBox(height: 2),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              _pill(
                                post.category.label(isAr),
                                t.brandPrimary.withValues(alpha: 0.1),
                                t.brandPrimary,
                              ),
                              if (post.resolution != PostResolution.open)
                                _pill(
                                  post.resolution.label(isAr),
                                  post.resolution == PostResolution.resolved
                                      ? t.success
                                      : t.scrim,
                                  t.textOnBrand,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _pill(post.status.label(isAr), accent, t.textOnBrand),
              const SizedBox(width: 4),
              _buildActionsMenu(context, ref, t, isAr, isOwner),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: Text(
              post.title,
              textDirection: detectTextDirection(
                post.title,
                fallbackIsArabic: isAr,
              ),
              textAlign: TextAlign.start,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.tajawal(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: t.textPrimary,
                height: 1.35,
              ),
            ),
          ),
          if (post.body.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: Text(
                post.body,
                textDirection: detectTextDirection(
                  post.body,
                  fallbackIsArabic: isAr,
                ),
                textAlign: TextAlign.start,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  color: t.textSecondary,
                  height: 1.45,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  textDirection: detectTextDirection(
                    post.location.isNotEmpty
                        ? post.location
                        : (post.geoPoint != null
                              ? (isAr ? 'موقع محدد على الخريطة' : 'Pinned on map')
                              : (isAr ? 'غير محدد' : 'Not specified')),
                    fallbackIsArabic: isAr,
                  ),
                  children: [
                    Icon(
                      CupertinoIcons.location,
                      size: 14,
                      color: t.brandPrimary,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        post.location.isNotEmpty
                            ? post.location
                            : (post.geoPoint != null
                                  ? (isAr
                                        ? 'موقع محدد على الخريطة'
                                        : 'Pinned on map')
                                  : (isAr ? 'غير محدد' : 'Not specified')),
                        textDirection: detectTextDirection(
                          post.location.isNotEmpty
                              ? post.location
                              : (post.geoPoint != null
                                    ? (isAr
                                          ? 'موقع محدد على الخريطة'
                                          : 'Pinned on map')
                                    : (isAr ? 'غير محدد' : 'Not specified')),
                          fallbackIsArabic: isAr,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.tajawal(
                          fontSize: 12,
                          color: t.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(Icons.access_time_rounded, size: 13, color: t.textMuted),
              const SizedBox(width: 4),
              Text(
                timeAgoLabel(post.createdAt, isArabic: isAr),
                style: GoogleFonts.tajawal(
                  fontSize: 11,
                  color: t.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openDetail(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PostDetailPage(postId: post.id, heroTag: heroTag),
      ),
    );
  }

  void _editPost(BuildContext context) {
    Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CreatePostPage(
          postStatus: post.status,
          category: post.category,
          existingPost: post,
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    bool isAr,
  ) async {
    if (ref.read(deletePostControllerProvider).isLoading) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isAr ? 'حذف البلاغ' : 'Delete report'),
        content: Text(
          isAr
              ? 'هل أنت متأكد من حذف هذا البلاغ؟ لا يمكن التراجع عن هذا الإجراء.'
              : 'Are you sure you want to delete this report? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              isAr ? 'حذف' : 'Delete',
              style: TextStyle(color: dialogContext.tokens.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final success = await ref
        .read(deletePostControllerProvider.notifier)
        .delete(post);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? (isAr ? 'تم حذف البلاغ بنجاح.' : 'Report deleted successfully.')
              : (isAr
                    ? 'تعذر حذف البلاغ. حاول مرة أخرى.'
                    : 'Failed to delete report. Please try again.'),
        ),
        backgroundColor: success
            ? context.tokens.success
            : context.tokens.danger,
      ),
    );
  }

  void _showReportReason(BuildContext context, WidgetRef ref, bool isAr) {
    AppFeedback.medium();
    final myUid = ref.read(supabaseUserStreamProvider).value?.id;
    if (myUid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'يرجى تسجيل الدخول أولاً للإبلاغ.'
                : 'Please sign in to submit a report.',
          ),
        ),
      );
      return;
    }
    if (myUid == post.ownerUid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'لا يمكنك الإبلاغ عن بلاغك.'
                : 'You cannot report your own post.',
          ),
        ),
      );
      return;
    }

    final reasons = isAr
        ? const [
            'معلومات كاذبة أو احتيال',
            'محتوى غير لائق أو مسيء',
            'انتهاك خصوصية أو صور مسروقة',
            'بلاغ مكرر أو سبام',
            'سبب آخر',
          ]
        : const [
            'False information or scam',
            'Inappropriate content',
            'Privacy violation',
            'Duplicate or spam',
            'Other',
          ];

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final t = context.tokens;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'سبب الإبلاغ' : 'Reason for report',
                  style: GoogleFonts.tajawal(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: t.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                ...reasons.map(
                  (reason) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(CupertinoIcons.flag, color: t.statusUrgent),
                    title: Text(
                      reason,
                      style: GoogleFonts.tajawal(fontWeight: FontWeight.w600),
                    ),
                    onTap: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final successColor = t.success;
                      final urgentColor = t.statusUrgent;
                      Navigator.pop(sheetContext);
                      try {
                        await ref
                            .read(moderationRepositoryProvider)
                            .submitReport(
                              reporterUid: myUid,
                              targetType: ReportTargetType.post,
                              targetId: post.id,
                              reason: reason,
                            );
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              isAr
                                  ? 'شكرًا لك، تم إرسال البلاغ وسيتم مراجعته.'
                                  : 'Thanks, the report was submitted for review.',
                            ),
                            backgroundColor: successColor,
                          ),
                        );
                      } catch (_) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              isAr
                                  ? 'تعذر إرسال البلاغ. حاول مرة أخرى.'
                                  : 'Could not submit the report. Try again.',
                            ),
                            backgroundColor: urgentColor,
                          ),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

enum _PostCardAction { edit, delete, report }
