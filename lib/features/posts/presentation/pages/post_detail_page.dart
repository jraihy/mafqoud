import 'package:mafqud/core/theme/app_color_tokens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:mafqud/core/models/contact_request.dart';
import 'package:mafqud/core/models/ownership_claim.dart';
import 'package:mafqud/core/models/report_post.dart';
import 'package:mafqud/core/models/post_status.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/features/chat/application/chat_providers.dart';
import 'package:mafqud/features/chat/presentation/pages/private_chat_page.dart';
import 'package:mafqud/features/posts/application/contact_request_providers.dart';
import 'package:mafqud/features/posts/application/ownership_claim_providers.dart';
import 'package:mafqud/core/theme/app_dimens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/core/utils/time_ago.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/posts/application/comments_providers.dart';
import 'package:mafqud/features/posts/application/posts_providers.dart';
import 'package:mafqud/features/posts/domain/post_comment.dart';
import 'package:mafqud/features/posts/presentation/pages/create_post_page.dart';
import 'package:mafqud/features/posts/presentation/post_visuals.dart';
import 'package:mafqud/features/posts/presentation/widgets/fullscreen_image_viewer.dart';
import 'package:mafqud/features/posts/presentation/widgets/post_author_avatar.dart';
import 'package:mafqud/core/models/report_issue.dart';
import 'package:mafqud/features/posts/data/moderation_repository.dart';
import 'package:mafqud/features/posts/presentation/widgets/post_card_skeleton.dart';

class PostDetailPage extends ConsumerStatefulWidget {
  const PostDetailPage({required this.postId, this.heroTag, super.key});

  final String postId;
  final String? heroTag;

  @override
  ConsumerState<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends ConsumerState<PostDetailPage> {
  final _commentController = TextEditingController();
  final _commentFocus = FocusNode();
  bool _asClue = false;

  @override
  void dispose() {
    _commentController.dispose();
    _commentFocus.dispose();
    super.dispose();
  }

  Future<void> _addComment(bool isAr) async {
    if (ref.read(addCommentControllerProvider).isLoading) return;
    final myUid = ref.read(supabaseUserStreamProvider).value?.id;
    if (myUid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'يرجى تسجيل الدخول أولاً لإضافة تعليق.'
                : 'Please sign in to add a comment.',
          ),
          backgroundColor: context.tokens.statusWarning,
        ),
      );
      return;
    }

    final text = _commentController.text.trim();
    if (text.isEmpty) return;
    if (text.length > 2000) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'التعليق طويل جدًا (الحد الأقصى 2000 حرف).'
                : 'Comment is too long (max 2000 characters).',
          ),
          backgroundColor: context.tokens.statusWarning,
        ),
      );
      return;
    }
    HapticFeedback.lightImpact();
    final isClue = _asClue;

    final success = await ref
        .read(addCommentControllerProvider.notifier)
        .submit(postId: widget.postId, text: text, isClue: isClue);

    if (!mounted) return;
    if (success) {
      _commentController.clear();
      FocusScope.of(context).unfocus();
      setState(() => _asClue = false);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تعذر إرسال التعليق. تحقق من اتصالك وحاول مرة أخرى.'
                : 'Couldn’t send comment. Check your connection.',
          ),
          backgroundColor: context.tokens.danger,
        ),
      );
    }
  }

  Future<void> _confirmDelete(bool isAr, ReportPost post) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAr ? 'حذف البلاغ' : 'Delete Report'),
        content: Text(
          isAr
              ? 'هل أنت متأكد من حذف هذا البلاغ؟'
              : 'Are you sure you want to delete this report?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              isAr ? 'حذف' : 'Delete',
              style: TextStyle(color: context.tokens.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final success = await ref
        .read(deletePostControllerProvider.notifier)
        .delete(post);
    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr ? 'تم حذف البلاغ بنجاح.' : 'Report deleted successfully.',
          ),
          backgroundColor: context.tokens.success,
        ),
      );
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تعذر حذف البلاغ. حاول مرة أخرى.'
                : 'Failed to delete report. Please try again.',
          ),
          backgroundColor: context.tokens.danger,
        ),
      );
    }
  }

  Future<void> _chooseResolution(bool isAr, ReportPost post) async {
    final selected = await showModalBottomSheet<PostResolution>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isAr ? 'تحديث حالة البلاغ' : 'Update report status',
                style: GoogleFonts.tajawal(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isAr
                    ? 'اختر الحالة الدقيقة ليعرف المجتمع ما إذا كانت المساعدة ما زالت مطلوبة.'
                    : 'Choose the accurate status so the community knows whether help is still needed.',
                style: TextStyle(
                  fontSize: 13,
                  color: context.tokens.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 14),
              _resolutionOption(
                sheetContext,
                PostResolution.open,
                Icons.flag_outlined,
                isAr ? 'منشور نشط' : 'Active report',
                isAr,
              ),
              const SizedBox(height: 8),
              _resolutionOption(
                sheetContext,
                PostResolution.underReview,
                Icons.search_rounded,
                isAr ? 'قيد المراجعة والتدقيق' : 'Under review',
                isAr,
              ),
              const SizedBox(height: 8),
              _resolutionOption(
                sheetContext,
                PostResolution.found,
                Icons.check_circle_outline_rounded,
                isAr ? 'تم العثور عليه' : 'Item/person has been found',
                isAr,
              ),
              const SizedBox(height: 8),
              _resolutionOption(
                sheetContext,
                PostResolution.delivered,
                Icons.volunteer_activism_rounded,
                isAr ? 'تم التسليم لأصحابه' : 'Delivered to owner',
                isAr,
              ),
              const SizedBox(height: 8),
              _resolutionOption(
                sheetContext,
                PostResolution.closed,
                Icons.archive_outlined,
                isAr ? 'إغلاق وأرشفة البلاغ' : 'Close and archive report',
                isAr,
              ),
            ],
          ),
        ),
      ),
    );
    if (selected == null || !mounted) return;

    String? enteredReason;
    if (selected != PostResolution.open) {
      final reasonController = TextEditingController();
      try {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(
              isAr ? 'تأكيد تحديث الحالة' : 'Confirm resolution update',
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr
                      ? 'هل أنت متأكد من تغيير حالة البلاغ إلى "${selected.label(isAr)}"؟'
                      : 'Update status to "${selected.label(isAr)}"?',
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: isAr
                        ? 'ملاحظة الإغلاق أو سبب الاستعادة (اختياري)'
                        : 'Closing note or recovery reason (optional)',
                    hintText: isAr
                        ? 'مثال: تم العثور عليه وتسليمه لأصحابه'
                        : 'e.g. Found and returned to owner',
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(isAr ? 'إلغاء' : 'Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(isAr ? 'تأكيد' : 'Confirm'),
              ),
            ],
          ),
        );
        if (confirm != true || !mounted) return;
        final trimmed = reasonController.text.trim();
        if (trimmed.isNotEmpty) enteredReason = trimmed;
      } finally {
        reasonController.dispose();
      }
    }

    final success = await ref
        .read(postResolutionControllerProvider.notifier)
        .setResolution(post, selected, closingReason: enteredReason);
    if (!mounted) return;
    if (success) {
      HapticFeedback.mediumImpact();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? (isAr
                    ? 'تم تحديث حالة البلاغ بنجاح.'
                    : 'Report status updated.')
              : (isAr
                    ? 'تعذر تحديث حالة البلاغ.'
                    : 'Couldn’t update report status.'),
        ),
        backgroundColor: success
            ? context.tokens.success
            : context.tokens.danger,
      ),
    );
  }

  Widget _resolutionOption(
    BuildContext context,
    PostResolution resolution,
    IconData icon,
    String title,
    bool isAr,
  ) {
    final t = context.tokens;
    final color = switch (resolution) {
      PostResolution.delivered || PostResolution.found => t.success,
      PostResolution.underReview => t.statusWarning,
      PostResolution.closed => t.textSecondary,
      _ => t.brandPrimary,
    };
    return Material(
      color: t.surfaceElevated,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: () => Navigator.pop(context, resolution),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.tajawal(fontWeight: FontWeight.w800),
                ),
              ),
              Icon(
                isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                color: t.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showReportSheet(bool isAr, ReportPost post) {
    HapticFeedback.mediumImpact();
    final myUid = ref.read(supabaseUserStreamProvider).value?.id;
    if (myUid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'يرجى تسجيل الدخول أولاً للإبلاغ.'
                : 'Please sign in to submit a report.',
          ),
          backgroundColor: context.tokens.statusWarning,
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Material(
          color:
              Theme.of(context).cardTheme.color ??
              Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr ? 'خيارات الأمان والإبلاغ' : 'Safety & Reporting',
                    style: GoogleFonts.tajawal(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.report_outlined,
                      color: context.tokens.statusUrgent,
                    ),
                    title: Text(
                      isAr ? 'الإبلاغ عن هذا البلاغ' : 'Report this post',
                      style: GoogleFonts.tajawal(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      isAr
                          ? 'محتوى مضلل، احتيال، أو صور غير لائقة'
                          : 'Misleading info, scam, or inappropriate photos',
                      style: TextStyle(
                        fontSize: 11,
                        color: context.tokens.textMuted,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      _openReasonPicker(isAr, ReportTargetType.post, post.id);
                    },
                  ),
                  Divider(height: 1, color: context.tokens.borderSubtle),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.person_off_outlined,
                      color: context.tokens.statusUrgent,
                    ),
                    title: Text(
                      isAr ? 'الإبلاغ عن صاحب البلاغ' : 'Report user',
                      style: GoogleFonts.tajawal(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      isAr
                          ? 'حساب زائف، إساءة، أو تكرار مزعج'
                          : 'Fake account, harassment, or spam',
                      style: TextStyle(
                        fontSize: 11,
                        color: context.tokens.textMuted,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      _openReasonPicker(
                        isAr,
                        ReportTargetType.user,
                        post.ownerUid,
                      );
                    },
                  ),
                  if (myUid != post.ownerUid) ...[
                    Divider(height: 1, color: context.tokens.borderSubtle),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.block_rounded,
                        color: context.tokens.danger,
                      ),
                      title: Text(
                        isAr ? 'حظر هذا المستخدم' : 'Block this user',
                        style: GoogleFonts.tajawal(
                          fontWeight: FontWeight.w700,
                          color: context.tokens.danger,
                        ),
                      ),
                      subtitle: Text(
                        isAr
                            ? 'لن تشاهد أي بلاغات أو تعليقات منه مجددًا'
                            : 'You will no longer see reports or comments from them',
                        style: TextStyle(
                          fontSize: 11,
                          color: context.tokens.textMuted,
                        ),
                      ),
                      onTap: () async {
                        Navigator.pop(ctx);
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (dCtx) => AlertDialog(
                            title: Text(isAr ? 'تأكيد الحظر' : 'Confirm Block'),
                            content: Text(
                              isAr
                                  ? 'هل أنت متأكد من حظر هذا المستخدم؟'
                                  : 'Are you sure you want to block this user?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dCtx, false),
                                child: Text(isAr ? 'إلغاء' : 'Cancel'),
                              ),
                              ElevatedButton(
                                onPressed: () => Navigator.pop(dCtx, true),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: context.tokens.danger,
                                ),
                                child: Text(
                                  isAr ? 'حظر' : 'Block',
                                  style: TextStyle(
                                    color: context.tokens.textOnBrand,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                        if (confirm != true || !mounted) return;
                        try {
                          await ref
                              .read(moderationRepositoryProvider)
                              .blockUser(
                                myUid: myUid,
                                targetUid: post.ownerUid,
                              );
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isAr
                                    ? 'تم حظر المستخدم بنجاح.'
                                    : 'User blocked successfully.',
                              ),
                            ),
                          );
                          Navigator.of(context).pop();
                        } catch (_) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isAr
                                    ? 'تعذر حظر المستخدم. حاول مرة أخرى.'
                                    : 'Couldn\'t block user. Try again.',
                              ),
                              backgroundColor: context.tokens.danger,
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _openReasonPicker(
    bool isAr,
    ReportTargetType targetType,
    String targetId,
  ) {
    final reasons = isAr
        ? [
            'معلومات كاذبة أو احتيال',
            'محتوى غير لائق أو مسيء',
            'انتهاك خصوصية أو صور مسروقة',
            'بلاغ مكرر أو سبام',
            'سبب آخر',
          ]
        : [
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
      builder: (ctx) {
        return Material(
          color:
              Theme.of(context).cardTheme.color ??
              Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr ? 'سبب الإبلاغ' : 'Reason for report',
                    style: GoogleFonts.tajawal(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...reasons.map(
                    (r) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.flag_outlined),
                      title: Text(
                        r,
                        style: GoogleFonts.tajawal(fontWeight: FontWeight.w600),
                      ),
                      onTap: () async {
                        Navigator.pop(ctx);
                        final myUid =
                            ref.read(supabaseUserStreamProvider).value?.id ??
                            '';
                        try {
                          await ref
                              .read(moderationRepositoryProvider)
                              .submitReport(
                                reporterUid: myUid,
                                targetType: targetType,
                                targetId: targetId,
                                reason: r,
                              );
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isAr
                                    ? 'شكرًا لك، تم إرسال البلاغ وسيقوم المشرف بمراجعته.'
                                    : 'Thanks — report submitted for review.',
                              ),
                              backgroundColor: context.tokens.success,
                            ),
                          );
                        } catch (_) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isAr
                                    ? 'تعذر إرسال البلاغ. حاول مرة أخرى.'
                                    : 'Couldn\'t submit report. Try again.',
                              ),
                              backgroundColor: context.tokens.danger,
                            ),
                          );
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final t = context.tokens;
    final postAsync = ref.watch(postByIdProvider(widget.postId));

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(title: Text(isAr ? 'تفاصيل البلاغ' : 'Report Details')),
        body: postAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: PostCardSkeleton(),
          ),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 40,
                    color: t.statusUrgent,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isAr
                        ? 'حدث خطأ في تحميل البلاغ.'
                        : 'Failed to load this report.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: () =>
                        ref.invalidate(postByIdProvider(widget.postId)),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (post) {
            if (post == null) {
              return Center(
                child: Text(
                  isAr
                      ? 'هذا البلاغ لم يعد متاحًا.'
                      : 'This report is no longer available.',
                ),
              );
            }
            return _buildBody(context, isAr, t, post);
          },
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    bool isAr,
    AppColorTokens t,
    ReportPost post,
  ) {
    final myUid = ref.watch(supabaseUserStreamProvider).value?.id;
    final isOwner = myUid != null && myUid == post.ownerUid;
    final liked = post.likedByUser(myUid);
    final accent = post.accent(t);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: [
              _buildHero(post, accent, isAr, isOwner),
              const SizedBox(height: AppSpacing.lg),
              _buildStatusBanner(post, accent, isAr, liked),
              const SizedBox(height: AppSpacing.md),
              _buildLifecycleCard(post, isAr, t, isOwner),
              const SizedBox(height: AppSpacing.md),
              _buildInfoCard(post, isAr, t),
              const SizedBox(height: AppSpacing.md),
              if (post.commentsOnly) ...[
                _buildCommentsOnlyCard(isAr, t),
                const SizedBox(height: AppSpacing.md),
              ] else if (post.phone.isNotEmpty) ...[
                _buildContactSection(post, isAr, t, isOwner),
                const SizedBox(height: AppSpacing.md),
              ],
              _buildOwnershipClaimSection(post, isAr, t, isOwner),
              const SizedBox(height: AppSpacing.md),
              _buildPossibleMatches(post, isAr, t),
              _buildCommentsSection(isAr, t, post, isOwner: isOwner),
            ],
          ),
        ),
        if (!isOwner) _buildPrivateChatFab(post, isAr, t),
      ],
    );
  }

  Widget _buildHero(ReportPost post, Color accent, bool isAr, bool isOwner) {
    final images = post.imageUrls;
    final hasImages = images.isNotEmpty;
    final content = ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: SizedBox(
        height: hasImages ? 240 : 180,
        width: double.infinity,
        child: !hasImages
            ? Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      post.accentContainer(context.tokens),
                      context.tokens.surfaceCard,
                    ],
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: accent.withValues(alpha: 0.32),
                        width: 1.5,
                      ),
                    ),
                    child: Icon(post.category.icon, size: 34, color: accent),
                  ),
                ),
              )
            : _ImageGallery(
                imageUrls: images,
                fallbackColor: post.accentContainer(context.tokens),
                fallbackIcon: post.category.icon,
                accent: accent,
              ),
      ),
    );

    return Stack(
      children: [
        if (widget.heroTag != null)
          Hero(tag: widget.heroTag!, child: content)
        else
          content,
        if (isOwner)
          PositionedDirectional(
            top: 12,
            start: 12,
            child: Row(
              children: [
                _circleIcon(Icons.edit_rounded, () async {
                  final updated = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => CreatePostPage(
                        postStatus: post.status,
                        category: post.category,
                        existingPost: post,
                      ),
                    ),
                  );
                  if (updated == true && mounted) {
                    ref.invalidate(possibleMatchesProvider(post.id));
                    setState(() {});
                  }
                }),
                const SizedBox(width: 8),
                _circleIcon(
                  Icons.task_alt_rounded,
                  () => _chooseResolution(isAr, post),
                  color: context.tokens.success,
                ),
                const SizedBox(width: 8),
                _circleIcon(
                  Icons.delete_outline_rounded,
                  () => _confirmDelete(isAr, post),
                  color: context.tokens.danger,
                ),
              ],
            ),
          ),
        PositionedDirectional(
          top: 12,
          end: 12,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _circleIcon(Icons.link_rounded, () {
                HapticFeedback.lightImpact();
                final postUrl = 'https://mafqoud-81185.web.app/post/${post.id}';
                Clipboard.setData(ClipboardData(text: postUrl));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isAr
                          ? 'تم نسخ رابط البلاغ المباشر إلى الحافظة'
                          : 'Direct report link copied to clipboard',
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
              }),
              const SizedBox(width: 8),
              _circleIcon(Icons.share_outlined, () {
                HapticFeedback.lightImpact();
                final box = context.findRenderObject() as RenderBox?;
                final postUrl = 'https://mafqoud-81185.web.app/post/${post.id}';
                final locationLine = post.location.isNotEmpty
                    ? (isAr
                          ? '📍 الموقع: ${post.location}\n'
                          : '📍 Location: ${post.location}\n')
                    : (post.geoPoint != null
                          ? (isAr
                                ? '📍 موقع جغرافي محدد بالخريطة\n'
                                : '📍 Pinned map location\n')
                          : '');
                final text = isAr
                    ? '📢 بلاغ ${post.status.label(true)}: ${post.title}\n\n'
                          '${post.body.isNotEmpty ? "${post.body}\n\n" : ""}'
                          '$locationLine'
                          '🔗 رابط البلاغ المباشر:\n$postUrl\n\n'
                          '📱 تطبيق «مفقود» - منصة بلاغات المفقودات والموجودات'
                    : '📢 ${post.status.label(false)} Report: ${post.title}\n\n'
                          '${post.body.isNotEmpty ? "${post.body}\n\n" : ""}'
                          '$locationLine'
                          '🔗 Direct report link:\n$postUrl\n\n'
                          '📱 Mafqud App - Lost & Found Platform';
                // ignore: deprecated_member_use
                Share.share(
                  text,
                  subject: post.title,
                  sharePositionOrigin: box != null
                      ? (box.localToGlobal(Offset.zero) & box.size)
                      : null,
                );
              }),
              if (!isOwner) ...[
                const SizedBox(width: 8),
                _circleIcon(
                  Icons.report_problem_outlined,
                  () => _showReportSheet(isAr, post),
                  color: context.tokens.statusWarning,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _circleIcon(IconData icon, VoidCallback onTap, {Color? color}) {
    final t = context.tokens;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: t.scrim.withValues(alpha: 0.75),
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.18),
            width: 0.8,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, color: color ?? Colors.white, size: 18),
      ),
    );
  }

  Widget _buildStatusBanner(
    ReportPost post,
    Color accent,
    bool isAr,
    bool liked,
  ) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: post.accentContainer(t),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.info_outline_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.statusLabel(post.status.label(isAr)),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: accent,
                  ),
                ),
                Text(
                  context.l10n.categoryWithTime(
                    post.category.label(isAr),
                    timeAgoLabel(post.createdAt, isArabic: isAr),
                  ),
                  style: GoogleFonts.tajawal(
                    fontSize: 12.5,
                    color: t.textPrimary.withValues(alpha: 0.9),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              ref.read(likeControllerProvider.notifier).toggle(post);
            },
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Icon(
                    liked
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    size: 16,
                    color: accent,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    context.l10n.likesCount(post.likesCount),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: accent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLifecycleCard(
    ReportPost post,
    bool isAr,
    AppColorTokens t,
    bool isOwner,
  ) {
    final steps = [
      (
        label: isAr ? 'تم الإبلاغ' : 'Reported',
        icon: Icons.campaign_rounded,
        reached: true,
      ),
      (
        label: isAr ? 'قيد المتابعة' : 'In Review',
        icon: Icons.search_rounded,
        reached: post.resolution != PostResolution.open,
      ),
      (
        label: isAr ? 'تم الاستعادة' : 'Recovered',
        icon: Icons.verified_rounded,
        reached:
            post.resolution == PostResolution.found ||
            post.resolution == PostResolution.delivered ||
            post.resolution == PostResolution.resolved,
      ),
      (
        label: isAr ? 'مغلق' : 'Closed',
        icon: Icons.check_circle_outline_rounded,
        reached: post.resolution == PostResolution.closed,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: t.surfaceCard,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.timeline_rounded, color: t.brandPrimary, size: 20),
              const SizedBox(width: 8),
              Text(
                isAr ? 'مسار تقدم البلاغ' : 'Report Lifecycle',
                style: GoogleFonts.tajawal(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: t.textPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: t.brandPrimary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  post.resolution.label(isAr),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: t.brandPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final stepWidth = constraints.maxWidth / steps.length;
              return Stack(
                alignment: Alignment.topCenter,
                children: [
                  PositionedDirectional(
                    top: 16,
                    start: stepWidth / 2,
                    end: stepWidth / 2,
                    child: Row(
                      children: [
                        for (int i = 0; i < steps.length - 1; i++)
                          Expanded(
                            child: Container(
                              height: 2.5,
                              color: steps[i + 1].reached
                                  ? t.brandPrimary
                                  : t.borderSubtle,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (int i = 0; i < steps.length; i++)
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: steps[i].reached
                                      ? t.brandPrimary
                                      : t.surfaceElevated,
                                  border: Border.all(
                                    color: steps[i].reached
                                        ? t.brandPrimary
                                        : t.borderSubtle,
                                    width: 2,
                                  ),
                                ),
                                child: Icon(
                                  steps[i].icon,
                                  size: 16,
                                  color: steps[i].reached
                                      ? Colors.white
                                      : t.textMuted,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                steps[i].label,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                softWrap: true,
                                style: GoogleFonts.tajawal(
                                  fontSize: 11,
                                  height: 1.25,
                                  fontWeight: steps[i].reached
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: steps[i].reached
                                      ? t.textPrimary
                                      : t.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
          if (post.closingReason.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: t.surfaceElevated,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: t.borderSubtle),
              ),
              child: Row(
                children: [
                  Icon(Icons.notes_rounded, size: 16, color: t.textSecondary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${isAr ? 'ملاحظة الإغلاق: ' : 'Closing note: '}${post.closingReason}',
                      style: TextStyle(fontSize: 12, color: t.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (isOwner) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _chooseResolution(isAr, post),
                icon: const Icon(Icons.edit_note_rounded, size: 18),
                label: Text(
                  isAr ? 'تحديث حالة البلاغ' : 'Update report status',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoCard(ReportPost post, bool isAr, AppColorTokens t) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: t.surfaceCard,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PostAuthorAvatar(photoUrl: post.authorPhotoUrl, tokens: t),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        post.reporterName.isNotEmpty
                            ? post.reporterName
                            : (isAr ? 'صاحب البلاغ' : 'Reporter'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.tajawal(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: t.textPrimary,
                        ),
                      ),
                    ),
                    if (post.isAuthorVerified) ...[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.verified_rounded,
                        size: 16,
                        color: t.brandPrimary,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.visibility_outlined, size: 15, color: t.textMuted),
              const SizedBox(width: 4),
              Text(
                post.viewsCount.toString(),
                style: TextStyle(fontSize: 12, color: t.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            post.title,
            style: GoogleFonts.tajawal(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: t.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            post.body.isEmpty
                ? (isAr ? 'لا يوجد وصف إضافي' : 'No description provided')
                : post.body,
            style: TextStyle(
              fontSize: 15,
              color: t.textSecondary,
              height: 1.65,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(Icons.location_on_outlined, color: t.brandPrimary, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  post.location.isNotEmpty
                      ? post.location
                      : (post.geoPoint != null
                            ? (isAr ? 'موقع محدد على الخريطة' : 'Pinned on map')
                            : (isAr ? 'غير محدد' : 'Not specified')),
                  style: TextStyle(fontSize: 13, color: t.textSecondary),
                ),
              ),
              if (post.geoPoint != null) ...[
                const SizedBox(width: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  onTap: () async {
                    HapticFeedback.lightImpact();
                    final uri = Uri.parse(
                      'https://www.google.com/maps/search/?api=1&query=${post.geoPoint!.latitude},${post.geoPoint!.longitude}',
                    );
                    try {
                      final launched = await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                      if (!launched && mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              isAr
                                  ? 'تعذر فتح تطبيق الخرائط'
                                  : 'Could not open maps',
                            ),
                            backgroundColor: t.danger,
                          ),
                        );
                      }
                    } catch (_) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              isAr
                                  ? 'تعذر فتح تطبيق الخرائط'
                                  : 'Could not open maps',
                            ),
                            backgroundColor: t.danger,
                          ),
                        );
                      }
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: t.brandPrimary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      border: Border.all(
                        color: t.brandPrimary.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.map_outlined,
                          size: 14,
                          color: t.brandPrimary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          isAr ? 'عرض بالخريطة' : 'View map',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: t.brandPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCommentsOnlyCard(bool isAr, AppColorTokens t) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: t.brandPrimary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: t.brandPrimary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(Icons.speaker_notes_outlined, color: t.brandPrimary, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              isAr
                  ? 'صاحب البلاغ فضّل قصر التواصل على التعليقات لحماية الخصوصية.'
                  : 'The author chose to communicate via comments only for privacy.',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: t.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _normalizePhoneDigits(String raw) {
    const arabicIndic = '٠١٢٣٤٥٦٧٨٩';
    const easternArabic = '۰۱۲۳۴۵۶۷۸۹';
    final buffer = StringBuffer();
    for (final rune in raw.runes) {
      final ch = String.fromCharCode(rune);
      final arIdx = arabicIndic.indexOf(ch);
      if (arIdx != -1) {
        buffer.write(arIdx);
        continue;
      }
      final faIdx = easternArabic.indexOf(ch);
      if (faIdx != -1) {
        buffer.write(faIdx);
        continue;
      }
      buffer.write(ch);
    }
    return buffer.toString();
  }

  String _formatWhatsAppDigits(String raw) {
    final normalized = _normalizePhoneDigits(raw).trim();
    var digits = normalized.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return '';
    if (digits.startsWith('00')) {
      digits = digits.substring(2);
    } else if (digits.length == 11 && digits.startsWith('01')) {
      digits = '20${digits.substring(1)}';
    } else if (digits.startsWith('0') && !normalized.startsWith('+')) {
      digits = digits.replaceFirst(RegExp(r'^0+'), '');
    }
    return digits;
  }

  Widget _buildOwnershipClaimSection(
    ReportPost post,
    bool isAr,
    AppColorTokens t,
    bool isOwner,
  ) {
    if (isOwner) {
      final claimsAsync = ref.watch(postClaimsProvider(post.id));
      final pendingClaims =
          claimsAsync.value?.where((c) => c.status.isPending).toList() ??
          const [];

      if (pendingClaims.isEmpty) return const SizedBox.shrink();

      return InkWell(
        onTap: () => _showOwnerClaimsSheet(post, isAr, t),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: t.statusFoundContainer,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: t.success.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Icon(Icons.verified_user_rounded, color: t.success, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr
                          ? 'مطالبات الملكية المعلقة (أنا صاحبه) (${pendingClaims.length})'
                          : 'Pending Ownership Claims (${pendingClaims.length})',
                      style: GoogleFonts.tajawal(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: t.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isAr
                          ? 'اضغط لمراجعة إثباتات المطالبين والموافقة لتسجيل النتيجة النجاح الحقيقي.'
                          : 'Tap to review proofs and confirm handover to record real success metric.',
                      style: TextStyle(fontSize: 11.5, color: t.textSecondary),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, color: t.success, size: 14),
            ],
          ),
        ),
      );
    }

    final claimStatusAsync = ref.watch(ownershipClaimStatusProvider(post.id));
    final claimStatus = claimStatusAsync.value ?? OwnershipClaimStatus.none;

    switch (claimStatus) {
      case OwnershipClaimStatus.approved:
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: t.statusFoundContainer,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: t.success.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Icon(Icons.task_alt_rounded, color: t.success, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr
                          ? 'تهانينا! تم تأكيد ملكيتك وتسليم الغرض بنجاح 🎉'
                          : 'Congratulations! Ownership confirmed and item handed over 🎉',
                      style: GoogleFonts.tajawal(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: t.success,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isAr
                          ? 'تم تسجيل هذه النتيجة بنجاح في الإحصائيات الرسمية للإنقاذ.'
                          : 'This result has been recorded in official success metrics.',
                      style: TextStyle(fontSize: 11.5, color: t.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

      case OwnershipClaimStatus.pending:
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: t.statusWarningContainer,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: t.statusWarning.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Icon(
                Icons.hourglass_top_rounded,
                color: t.statusWarning,
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr
                          ? 'طلب المطالبة بالملكية (أنا صاحبه) قيد المراجعة'
                          : 'Ownership Claim Pending Review',
                      style: GoogleFonts.tajawal(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: t.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isAr
                          ? 'تم إرسال إثباتك وفي انتظار موافقة الناشر لتأكيد التسليم.'
                          : 'Your claim proof was sent. Waiting for publisher confirmation.',
                      style: TextStyle(fontSize: 11.5, color: t.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

      case OwnershipClaimStatus.rejected:
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: t.surfaceElevated,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: t.borderSubtle),
          ),
          child: Row(
            children: [
              Icon(Icons.block_rounded, color: t.textMuted, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isAr
                      ? 'اعتذر الناشر عن تأكيد المطالبة بالملكية لهذا البلاغ.'
                      : 'The publisher declined the ownership claim for this post.',
                  style: TextStyle(fontSize: 12.5, color: t.textSecondary),
                ),
              ),
            ],
          ),
        );

      case OwnershipClaimStatus.none:
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: t.surfaceCard,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: t.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: t.brandPrimary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.back_hand_rounded,
                      color: t.brandPrimary,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr ? 'هل هذا الغرض ملكك؟' : 'Is this item yours?',
                          style: GoogleFonts.tajawal(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: t.textPrimary,
                          ),
                        ),
                        Text(
                          isAr
                              ? 'أرسل طلب إثبات ملكية للناشر لاستعادته وتسجيل التسليم الحقيقي.'
                              : 'Send an ownership claim to the publisher to recover it.',
                          style: TextStyle(fontSize: 11.5, color: t.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () => _showSubmitClaimSheet(post, isAr, t),
                icon: const Icon(Icons.verified_user_outlined, size: 16),
                label: Text(
                  isAr
                      ? 'أنا صاحبه - المطالبة بالملكية'
                      : 'I am the owner - Claim item',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  backgroundColor: t.brandPrimary,
                  foregroundColor: t.brandOnPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        );
    }
  }

  void _showSubmitClaimSheet(ReportPost post, bool isAr, AppColorTokens t) {
    final noteController = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        var isSubmitting = false;
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(sheetContext).bottom + 20,
                left: 20,
                right: 20,
                top: 16,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr ? 'المطالبة بالملكية (أنا صاحبه)' : 'Claim Ownership',
                    style: GoogleFonts.tajawal(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: t.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isAr
                        ? 'اكتب ملاحظة أو إثبات بسيط للناشر لتأكيد أن الغرض يخصك.'
                        : 'Provide a short proof or note for the publisher to verify ownership.',
                    style: TextStyle(fontSize: 12.5, color: t.textMuted),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: noteController,
                    maxLines: 3,
                    style: GoogleFonts.tajawal(fontSize: 13.5),
                    decoration: InputDecoration(
                      hintText: isAr
                          ? 'مثال: علامة مميزة على الغرض، الرقم التسلسلي، أو مكان فقدانه...'
                          : 'E.g., distinctive mark, serial number, or exact location lost...',
                      filled: true,
                      fillColor: t.surfaceElevated,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: isSubmitting
                        ? null
                        : () async {
                            final myUid = ref
                                .read(supabaseUserStreamProvider)
                                .value
                                ?.id;
                            if (myUid == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isAr
                                        ? 'يرجى تسجيل الدخول أولاً لإرسال المطالبة.'
                                        : 'Please sign in to submit a claim.',
                                  ),
                                ),
                              );
                              return;
                            }
                            setSheetState(() => isSubmitting = true);
                            final ok = await ref
                                .read(ownershipClaimControllerProvider.notifier)
                                .submitClaim(
                                  postId: post.id,
                                  ownerUid: post.ownerUid,
                                  proofNote: noteController.text,
                                );
                            if (!sheetContext.mounted) return;
                            Navigator.pop(sheetContext);
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? (isAr
                                            ? 'تم إرسال طلب المطالبة بالملكية للناشر بنجاح!'
                                            : 'Ownership claim sent successfully!')
                                      : (isAr
                                            ? 'تعذر إرسال طلب المطالبة.'
                                            : 'Failed to send claim.'),
                                ),
                                backgroundColor: ok ? t.success : t.danger,
                              ),
                            );
                          },
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      backgroundColor: t.brandPrimary,
                      foregroundColor: t.brandOnPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: isSubmitting
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: t.brandOnPrimary,
                            ),
                          )
                        : Text(
                            isAr ? 'إرسال طلب إثبات الملكية' : 'Submit Claim',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showOwnerClaimsSheet(ReportPost post, bool isAr, AppColorTokens t) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Consumer(
          builder: (context, sheetRef, _) {
            final claimsAsync = sheetRef.watch(postClaimsProvider(post.id));
            final claims = claimsAsync.value ?? const [];
            final pendingClaims = claims
                .where((c) => c.status.isPending)
                .toList();

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'مطالبات الملكية (أنا صاحبه)' : 'Ownership Claims',
                      style: GoogleFonts.tajawal(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: t.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (pendingClaims.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Center(
                          child: Text(
                            isAr
                                ? 'لا توجد مطالبات معلقة حالياً'
                                : 'No pending claims',
                            style: TextStyle(color: t.textMuted),
                          ),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        itemCount: pendingClaims.length,
                        separatorBuilder: (_, _) =>
                            Divider(color: t.borderSubtle),
                        itemBuilder: (context, index) {
                          final claim = pendingClaims[index];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              isAr ? 'مطالبة بالملكية' : 'Ownership Claim',
                              style: GoogleFonts.tajawal(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (claim.proofNote.isNotEmpty) ...[
                                  Text(
                                    '«${claim.proofNote}»',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: t.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                ],
                                Text(
                                  timeAgoLabel(claim.createdAt, isArabic: isAr),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: t.textMuted,
                                  ),
                                ),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: t.success,
                                    foregroundColor: t.brandOnPrimary,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                  ),
                                  onPressed: () async {
                                    final ok = await sheetRef
                                        .read(
                                          ownershipClaimControllerProvider
                                              .notifier,
                                        )
                                        .approveAndHandover(claim);
                                    if (!sheetContext.mounted) return;
                                    if (ok) Navigator.pop(sheetContext);
                                  },
                                  child: Text(
                                    isAr ? 'تأكيد التسليم ✅' : 'Approve ✅',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                IconButton(
                                  icon: const Icon(
                                    Icons.cancel_rounded,
                                    color: Colors.red,
                                  ),
                                  onPressed: () async {
                                    await sheetRef
                                        .read(
                                          ownershipClaimControllerProvider
                                              .notifier,
                                        )
                                        .rejectClaim(claim.id);
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPrivateChatFab(ReportPost post, bool isAr, AppColorTokens t) {
    return SafeArea(
      top: false,
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Material(
            color: t.brandPrimary,
            elevation: 6,
            shadowColor: t.brandPrimary.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(28),
            child: InkWell(
              onTap: () => _openPrivateChat(post, isAr),
              borderRadius: BorderRadius.circular(28),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 16, 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PostAuthorAvatar(
                      photoUrl: post.authorPhotoUrl,
                      tokens: t,
                      radius: 20,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      isAr ? 'مراسلة الناشر' : 'Message author',
                      style: GoogleFonts.tajawal(
                        color: t.textOnBrand,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.chat_bubble_outline_rounded,
                      color: t.textOnBrand,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openPrivateChat(ReportPost post, bool isAr) async {
    HapticFeedback.lightImpact();
    final myUid = ref.read(supabaseUserStreamProvider).value?.id;
    if (myUid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'يرجى تسجيل الدخول أولاً للمراسلة الخاصة.'
                : 'Please sign in to send a private message.',
          ),
        ),
      );
      return;
    }
    final conv = await ref
        .read(chatControllerProvider.notifier)
        .openOrCreateConversation(postId: post.id, ownerUid: post.ownerUid);
    if (!mounted || conv == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PrivateChatPage(conversation: conv)),
    );
  }

  // ignore: unused_element
  Widget _buildPrivateChatCard(ReportPost post, bool isAr, AppColorTokens t) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: t.brandPrimary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: t.brandPrimary.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lock_person_outlined, color: t.brandPrimary, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isAr
                      ? 'التحقق عبر الرسائل الخاصة'
                      : 'Private Verification Chat',
                  style: GoogleFonts.tajawal(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: t.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            isAr
                ? 'تراسل بشكل آمن وخاص مع صاحب البلاغ للتحقق من تفاصيل أو ملكية الغرض بعيداً عن التعليقات العامة.'
                : 'Message the post author privately to verify details away from public comments.',
            style: TextStyle(fontSize: 12, color: t.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              HapticFeedback.lightImpact();
              final myUid = ref.read(supabaseUserStreamProvider).value?.id;
              if (myUid == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isAr
                          ? 'يرجى تسجيل الدخول أولاً للمراسلة الخاصة.'
                          : 'Please sign in to send a private message.',
                    ),
                  ),
                );
                return;
              }
              final conv = await ref
                  .read(chatControllerProvider.notifier)
                  .openOrCreateConversation(
                    postId: post.id,
                    ownerUid: post.ownerUid,
                  );
              if (!mounted || conv == null) return;
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PrivateChatPage(conversation: conv),
                ),
              );
            },
            icon: const Icon(Icons.chat_outlined, size: 16),
            label: Text(
              isAr ? 'مراسلة الناشر خاص' : 'Private Message Author',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(42),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactSection(
    ReportPost post,
    bool isAr,
    AppColorTokens t,
    bool isOwner,
  ) {
    if (isOwner) {
      final requestsAsync = ref.watch(postContactRequestsProvider(post.id));
      final pendingCount =
          requestsAsync.value?.where((r) => r.status.isPending).length ?? 0;

      return Column(
        children: [
          _buildContactCard(post, isAr, t),
          if (pendingCount > 0) ...[
            const SizedBox(height: 10),
            InkWell(
              onTap: () => _showOwnerContactRequestsSheet(post, isAr, t),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: t.brandPrimary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: t.brandPrimary.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.phone_locked_rounded,
                      color: t.brandPrimary,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isAr
                            ? 'طلبات الكشف عن رقم الهاتف المعلقة ($pendingCount)'
                            : 'Pending contact requests ($pendingCount)',
                        style: GoogleFonts.tajawal(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: t.brandPrimary,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: t.brandPrimary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      );
    }

    final statusAsync = ref.watch(contactRequestStatusProvider(post.id));
    final status = statusAsync.value ?? ContactRequestStatus.none;

    switch (status) {
      case ContactRequestStatus.approved:
        return _buildContactCard(post, isAr, t);

      case ContactRequestStatus.pending:
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: t.statusWarningContainer,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: t.statusWarning.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Icon(
                Icons.hourglass_top_rounded,
                color: t.statusWarning,
                size: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr
                          ? 'طلب التواصل قيد الانتظار'
                          : 'Contact request pending',
                      style: GoogleFonts.tajawal(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: t.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isAr
                          ? 'تم إرسال طلبك بنجاح، وسيتم كشف الرقم فور موافقة الناشر.'
                          : 'Your request was sent. Number will be unlocked once approved.',
                      style: TextStyle(fontSize: 12, color: t.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

      case ContactRequestStatus.rejected:
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: t.surfaceElevated,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: t.borderSubtle),
          ),
          child: Row(
            children: [
              Icon(Icons.block_rounded, color: t.textMuted, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isAr
                      ? 'اعتذر صاحب البلاغ عن قبول طلب التواصل.'
                      : 'The post author declined the contact request.',
                  style: TextStyle(fontSize: 12.5, color: t.textSecondary),
                ),
              ),
            ],
          ),
        );

      case ContactRequestStatus.none:
        final isSending = ref.watch(contactRequestControllerProvider).isLoading;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: t.surfaceCard,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: t.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: t.brandPrimary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.phone_locked_rounded,
                      color: t.brandPrimary,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr ? 'رقم الهاتف محمي' : 'Protected Phone Number',
                          style: GoogleFonts.tajawal(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: t.textPrimary,
                          ),
                        ),
                        Text(
                          isAr
                              ? 'يتطلب موافقة الناشر أولاً لكشف رقم الهاتف.'
                              : 'Requires author approval to unlock phone number.',
                          style: TextStyle(fontSize: 11.5, color: t.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: isSending
                    ? null
                    : () async {
                        HapticFeedback.mediumImpact();
                        final myUid = ref
                            .read(supabaseUserStreamProvider)
                            .value
                            ?.id;
                        if (myUid == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isAr
                                    ? 'يرجى تسجيل الدخول أولاً لإرسال طلب تواصل.'
                                    : 'Please sign in to send a contact request.',
                              ),
                            ),
                          );
                          return;
                        }
                        final ok = await ref
                            .read(contactRequestControllerProvider.notifier)
                            .sendRequest(
                              postId: post.id,
                              ownerUid: post.ownerUid,
                            );
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? (isAr
                                        ? 'تم إرسال طلب التواصل بنجاح!'
                                        : 'Contact request sent successfully!')
                                  : (isAr
                                        ? 'تعذر إرسال طلب التواصل.'
                                        : 'Failed to send contact request.'),
                            ),
                            backgroundColor: ok ? t.success : t.danger,
                          ),
                        );
                      },
                icon: isSending
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: t.brandOnPrimary,
                        ),
                      )
                    : const Icon(Icons.send_rounded, size: 16),
                label: Text(
                  isAr ? 'طلب إظهار رقم الهاتف' : 'Request Contact Phone',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        );
    }
  }

  void _showOwnerContactRequestsSheet(
    ReportPost post,
    bool isAr,
    AppColorTokens t,
  ) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Consumer(
          builder: (context, sheetRef, _) {
            final requestsAsync = sheetRef.watch(
              postContactRequestsProvider(post.id),
            );
            final requests = requestsAsync.value ?? const [];
            final pendingRequests = requests
                .where((r) => r.status.isPending)
                .toList();

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr
                          ? 'طلبات التواصل لكشف رقم الهاتف'
                          : 'Contact Requests',
                      style: GoogleFonts.tajawal(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: t.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (pendingRequests.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Center(
                          child: Text(
                            isAr
                                ? 'لا توجد طلبات معلقة حالياً'
                                : 'No pending requests',
                            style: TextStyle(color: t.textMuted),
                          ),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        itemCount: pendingRequests.length,
                        separatorBuilder: (_, _) =>
                            Divider(color: t.borderSubtle),
                        itemBuilder: (context, index) {
                          final req = pendingRequests[index];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              isAr ? 'طلب إظهار رقم الهاتف' : 'Contact Request',
                              style: GoogleFonts.tajawal(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              timeAgoLabel(req.createdAt, isArabic: isAr),
                              style: TextStyle(
                                fontSize: 11,
                                color: t.textMuted,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.check_circle_rounded,
                                    color: Colors.green,
                                  ),
                                  onPressed: () async {
                                    await sheetRef
                                        .read(
                                          contactRequestControllerProvider
                                              .notifier,
                                        )
                                        .updateStatus(
                                          requestId: req.id,
                                          status: ContactRequestStatus.approved,
                                        );
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.cancel_rounded,
                                    color: Colors.red,
                                  ),
                                  onPressed: () async {
                                    await sheetRef
                                        .read(
                                          contactRequestControllerProvider
                                              .notifier,
                                        )
                                        .updateStatus(
                                          requestId: req.id,
                                          status: ContactRequestStatus.rejected,
                                        );
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildContactCard(ReportPost post, bool isAr, AppColorTokens t) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: t.surfaceCard,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: t.success.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.phone_outlined, color: t.success, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'رقم الهاتف' : 'Phone',
                  style: TextStyle(fontSize: 11, color: t.textMuted),
                ),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    post.phone,
                    style: GoogleFonts.tajawal(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: t.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: isAr ? 'نسخ الرقم' : 'Copy number',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: post.phone));
              HapticFeedback.lightImpact();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isAr ? 'تم نسخ رقم الهاتف.' : 'Phone number copied.',
                  ),
                ),
              );
            },
            icon: Icon(Icons.copy_rounded, size: 18, color: t.brandPrimary),
          ),
          IconButton(
            tooltip: isAr ? 'تواصل عبر واتساب' : 'Message on WhatsApp',
            onPressed: () async {
              HapticFeedback.lightImpact();
              final digits = _formatWhatsAppDigits(post.phone);
              if (digits.isEmpty) return;
              final uri = Uri.https('wa.me', '/$digits');
              try {
                final launched = await launchUrl(
                  uri,
                  mode: LaunchMode.externalApplication,
                );
                if (!launched && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isAr ? 'تعذر فتح واتساب' : 'Could not open WhatsApp',
                      ),
                      backgroundColor: t.danger,
                    ),
                  );
                }
              } catch (_) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isAr ? 'تعذر فتح واتساب' : 'Could not open WhatsApp',
                      ),
                      backgroundColor: t.danger,
                    ),
                  );
                }
              }
            },
            icon: Icon(Icons.chat_rounded, size: 19, color: t.success),
          ),
          IconButton(
            tooltip: isAr ? 'اتصال مباشر' : 'Call now',
            onPressed: () async {
              HapticFeedback.lightImpact();
              final normalized = _normalizePhoneDigits(post.phone);
              final clean = normalized.replaceAll(RegExp(r'[^0-9+]'), '');
              if (clean.replaceAll('+', '').isEmpty) return;
              final uri = Uri.parse('tel:$clean');
              try {
                final launched = await launchUrl(uri);
                if (!launched && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isAr ? 'تعذر إجراء الاتصال' : 'Could not place call',
                      ),
                      backgroundColor: t.danger,
                    ),
                  );
                }
              } catch (_) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isAr ? 'تعذر إجراء الاتصال' : 'Could not place call',
                      ),
                      backgroundColor: t.danger,
                    ),
                  );
                }
              }
            },
            icon: Icon(Icons.call_rounded, size: 20, color: t.success),
          ),
        ],
      ),
    );
  }

  /// The app's core value proposition made visible: opposite-status
  /// posts sharing keywords with this one — a "found" report
  /// surfacing candidate "missing" reports, and vice versa, computed
  /// server-side via `possibleMatchesProvider`.
  Widget _buildPossibleMatches(ReportPost post, bool isAr, AppColorTokens t) {
    final matchesAsync = ref.watch(possibleMatchesProvider(post.id));
    final blockedIds =
        ref.watch(blockedUserIdsProvider).value ?? const <String>{};

    return matchesAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (e, _) => const SizedBox.shrink(),
      data: (rawMatches) {
        final matches = rawMatches
            .where((m) => !blockedIds.contains(m.ownerUid))
            .toList();
        if (matches.isEmpty) return const SizedBox.shrink();
        final isMissing = post.status == PostStatus.missing;

        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: t.statusFoundContainer,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: t.success.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 18,
                      color: t.success,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isMissing
                            ? (isAr
                                  ? 'ربما وجدها أحدهم! تطابقات محتملة'
                                  : 'Someone may have found it! Possible matches')
                            : (isAr
                                  ? 'قد يبحث عنها أحدهم! تطابقات محتملة'
                                  : 'Someone may be looking for it! Possible matches'),
                        style: GoogleFonts.tajawal(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: t.success,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...matches.map(
                  (match) => InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PostDetailPage(postId: match.id),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(
                              width: 44,
                              height: 44,
                              child: match.imageUrl.isEmpty
                                  ? ColoredBox(
                                      color: match.accentContainer(t),
                                      child: Icon(
                                        match.category.icon,
                                        size: 20,
                                        color: match.accent(t),
                                      ),
                                    )
                                  : Image.network(
                                      match.imageUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => ColoredBox(
                                        color: match.accentContainer(t),
                                        child: Icon(
                                          match.category.icon,
                                          size: 20,
                                          color: match.accent(t),
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  match.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.notoNaskhArabic(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: t.textPrimary,
                                  ),
                                ),
                                Text(
                                  match.location.isEmpty
                                      ? match.status.label(isAr)
                                      : match.location,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: t.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            isAr
                                ? Icons.chevron_left_rounded
                                : Icons.chevron_right_rounded,
                            color: t.success,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCommentsSection(
    bool isAr,
    AppColorTokens t,
    ReportPost post, {
    required bool isOwner,
  }) {
    final commentsAsync = ref.watch(commentsStreamProvider(post.id));
    final blockedIds =
        ref.watch(blockedUserIdsProvider).value ?? const <String>{};

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: t.surfaceCard,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.mode_comment_outlined,
                color: t.brandPrimary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                isAr ? 'التعليقات' : 'Comments',
                style: GoogleFonts.tajawal(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: t.textPrimary,
                ),
              ),
              const Spacer(),
              if (!post.resolution.isClosed && !isOwner)
                InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _asClue = true);
                    _commentFocus.requestFocus();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: t.statusUrgentContainer,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(
                        color: t.statusUrgent.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.lightbulb_rounded,
                          size: 14,
                          color: t.statusUrgent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isAr ? 'لدي معلومة' : 'I have a lead',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: t.statusUrgent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          commentsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text(
              isAr ? 'تعذر تحميل التعليقات.' : 'Couldn\'t load comments.',
              style: TextStyle(color: t.textMuted, fontSize: 12),
            ),
            data: (rawComments) {
              final comments = rawComments
                  .where((c) => !blockedIds.contains(c.authorUid))
                  .toList();
              if (comments.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      isAr ? 'لا توجد تعليقات بعد' : 'No comments yet',
                      style: TextStyle(fontSize: 12, color: t.textMuted),
                    ),
                  ),
                );
              }
              final sortedComments = [...comments]
                ..sort((a, b) {
                  if (a.isPinned && !b.isPinned) return -1;
                  if (!a.isPinned && b.isPinned) return 1;
                  if (a.isClue && !b.isClue) return -1;
                  if (!a.isClue && b.isClue) return 1;
                  return b.createdAt.compareTo(a.createdAt);
                });
              return Column(
                children: sortedComments
                    .map(
                      (c) => _buildCommentTile(
                        c,
                        t,
                        c.authorUid == post.ownerUid,
                        isAr,
                        post: post,
                        isPostOwner: isOwner,
                      ),
                    )
                    .toList(),
              );
            },
          ),
          const SizedBox(height: 8),
          _buildCommentInput(isAr, t, canComment: !post.resolution.isClosed),
        ],
      ),
    );
  }

  Widget _buildCommentTile(
    PostComment comment,
    AppColorTokens t,
    bool isAuthor,
    bool isAr, {
    required ReportPost post,
    required bool isPostOwner,
  }) {
    final initial = comment.authorName.isNotEmpty ? comment.authorName[0] : '?';
    final isClue = comment.isClue;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: (isClue || comment.isPinned)
          ? const EdgeInsets.all(10)
          : const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: comment.isPinned
            ? t.brandPrimary.withValues(alpha: 0.07)
            : (isClue ? t.statusUrgentContainer.withValues(alpha: 0.35) : null),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: comment.isPinned
            ? Border.all(
                color: t.brandPrimary.withValues(alpha: 0.4),
                width: 1.2,
              )
            : (isClue
                  ? Border.all(color: t.statusUrgent.withValues(alpha: 0.25))
                  : null),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: comment.isPinned
                ? t.brandPrimary.withValues(alpha: 0.2)
                : (isClue
                      ? t.statusUrgent.withValues(alpha: 0.2)
                      : t.brandPrimary.withValues(alpha: 0.15)),
            child: Text(
              initial,
              style: TextStyle(
                color: isClue ? t.statusUrgent : t.brandPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Text(
                            comment.authorName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.tajawal(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: t.textPrimary,
                            ),
                          ),
                          if (isAuthor)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: t.brandPrimary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                isAr ? 'صاحب البلاغ' : 'Author',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: t.brandPrimary,
                                ),
                              ),
                            ),
                          if (isClue)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: t.statusUrgent,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                isAr ? '💡 معلومة هامة' : '💡 Lead',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: t.brandOnPrimary,
                                ),
                              ),
                            ),
                          if (comment.isPinned)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: t.brandPrimary,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.push_pin_rounded,
                                    size: 9,
                                    color: t.brandOnPrimary,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    isAr ? 'مثبت' : 'Pinned',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      color: t.brandOnPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      timeAgoLabel(comment.createdAt, isArabic: isAr),
                      style: TextStyle(fontSize: 10.5, color: t.textMuted),
                    ),
                    if (isPostOwner) ...[
                      const SizedBox(width: 4),
                      InkWell(
                        onTap: () async {
                          HapticFeedback.lightImpact();
                          final ok = await ref
                              .read(addCommentControllerProvider.notifier)
                              .togglePin(
                                postId: post.id,
                                commentId: comment.id,
                                isPinned: !comment.isPinned,
                              );
                          if (!mounted) return;
                          if (!ok) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isAr
                                      ? 'تعذر تحديث تثبيت التعليق.'
                                      : 'Failed to update pin state.',
                                ),
                              ),
                            );
                          }
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: Icon(
                            comment.isPinned
                                ? Icons.push_pin_rounded
                                : Icons.push_pin_outlined,
                            size: 15,
                            color: comment.isPinned
                                ? t.brandPrimary
                                : t.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  comment.text,
                  style: TextStyle(
                    fontSize: 13,
                    color: t.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentInput(
    bool isAr,
    AppColorTokens t, {
    required bool canComment,
  }) {
    final isSending = ref.watch(addCommentControllerProvider).isLoading;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_asClue)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            color: t.statusUrgentContainer,
            child: Row(
              children: [
                Icon(Icons.lightbulb_rounded, size: 16, color: t.statusUrgent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isAr
                        ? 'أنت تكتب معلومة / طرف خيط مهم لهذا البلاغ'
                        : 'Writing an important lead for this report',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: t.statusUrgent,
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => setState(() => _asClue = false),
                  child: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: t.statusUrgent,
                  ),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _commentController,
                  focusNode: _commentFocus,
                  enabled: canComment,
                  onSubmitted: canComment
                      ? (_) {
                          if (isSending) return;
                          _addComment(isAr);
                        }
                      : null,
                  decoration: InputDecoration(
                    hintText: canComment
                        ? (_asClue
                              ? (isAr
                                    ? 'اكتب المعلومة أو المكان بالتفصيل...'
                                    : 'Type details of the clue/lead...')
                              : (isAr ? 'أضف تعليقًا...' : 'Add a comment...'))
                        : (isAr
                              ? 'التعليقات مغلقة لأن البلاغ مكتمل.'
                              : 'Comments are closed for this report.'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: isSending || !canComment
                    ? null
                    : () {
                        HapticFeedback.lightImpact();
                        _addComment(isAr);
                      },
                icon: isSending
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: t.brandPrimary,
                        ),
                      )
                    : Icon(Icons.send_rounded, color: t.brandPrimary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Inline swipeable preview shown in the hero banner — page dots when
/// there's more than one photo, tap any photo to open the full-screen
/// pinch-to-zoom gallery via [FullscreenImageViewer].
class _ImageGallery extends StatefulWidget {
  const _ImageGallery({
    required this.imageUrls,
    required this.fallbackColor,
    required this.fallbackIcon,
    required this.accent,
  });

  final List<String> imageUrls;
  final Color fallbackColor;
  final IconData fallbackIcon;
  final Color accent;

  @override
  State<_ImageGallery> createState() => _ImageGalleryState();
}

class _ImageGalleryState extends State<_ImageGallery> {
  int _index = 0;

  @override
  void didUpdateWidget(covariant _ImageGallery oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.imageUrls.isEmpty) {
      _index = 0;
    } else if (_index >= widget.imageUrls.length) {
      _index = widget.imageUrls.length - 1;
    }
  }

  void _openFullscreen(int startIndex) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FullscreenImageViewer(
          imageUrls: widget.imageUrls,
          initialIndex: startIndex,
        ),
        fullscreenDialog: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final safeIndex = widget.imageUrls.isEmpty
        ? 0
        : _index.clamp(0, widget.imageUrls.length - 1);
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        PageView.builder(
          itemCount: widget.imageUrls.length,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (context, index) {
            return GestureDetector(
              onTap: () => _openFullscreen(index),
              child: Image.network(
                widget.imageUrls[index],
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                errorBuilder: (_, _, _) => ColoredBox(
                  color: widget.fallbackColor,
                  child: Icon(
                    widget.fallbackIcon,
                    size: 56,
                    color: widget.accent,
                  ),
                ),
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return ColoredBox(
                    color: widget.fallbackColor,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: widget.accent,
                        strokeWidth: 2.5,
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
        if (widget.imageUrls.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                widget.imageUrls.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: safeIndex == i ? 16 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: safeIndex == i
                        ? context.tokens.brandOnPrimary
                        : context.tokens.brandOnPrimary.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
          ),
        if (widget.imageUrls.length > 1)
          PositionedDirectional(
            bottom: 12,
            end: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: context.tokens.scrim,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.photo_library_outlined,
                    size: 13,
                    color: context.tokens.textOnBrand,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    context.l10n.imageIndexCompact(
                      safeIndex + 1,
                      widget.imageUrls.length,
                    ),
                    style: TextStyle(
                      color: context.tokens.textOnBrand,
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
}
