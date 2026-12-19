import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/models/post_category.dart';
import 'package:mafqud/core/models/post_status.dart';
import 'package:mafqud/core/models/report_post.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';
import 'package:mafqud/core/theme/app_dimens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/communities/application/communities_providers.dart';
import 'package:mafqud/features/communities/domain/community.dart';
import 'package:mafqud/features/communities/domain/community_member.dart';
import 'package:mafqud/features/communities/presentation/pages/community_statistics_page.dart';
import 'package:mafqud/features/posts/application/posts_providers.dart';
import 'package:mafqud/features/posts/presentation/pages/create_post_page.dart';
import 'package:mafqud/features/posts/presentation/widgets/post_card.dart';

class CommunityDetailPage extends ConsumerWidget {
  const CommunityDetailPage({required this.communityId, super.key});

  final String communityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(isArabicProvider);
    final theme = Theme.of(context);
    final communityAsync = ref.watch(communityByIdProvider(communityId));
    final community = communityAsync.value;
    final myUid = ref.watch(supabaseUserStreamProvider).value?.id;
    final isSuper =
        ref.watch(currentUserProfileProvider).value?.isSuperUser ?? false;
    final isDeleting = ref.watch(deleteCommunityControllerProvider).isLoading;
    final canDelete =
        community != null &&
        myUid != null &&
        (community.creatorUid == myUid || isSuper);

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            community?.name ?? '',
            style: GoogleFonts.notoNaskhArabic(fontWeight: FontWeight.w800),
          ),
          backgroundColor: theme.cardTheme.color ?? theme.colorScheme.surface,
          foregroundColor: theme.colorScheme.onSurface,
          elevation: 0,
          surfaceTintColor: theme.cardTheme.color ?? theme.colorScheme.surface,
          actions: [
            IconButton(
              tooltip: isAr ? 'إحصائيات المجتمع' : 'Community statistics',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      CommunityStatisticsPage(communityId: communityId),
                ),
              ),
              icon: const Icon(Icons.bar_chart_rounded),
            ),
            if (canDelete)
              PopupMenuButton<String>(
                enabled: !isDeleting,
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: theme.colorScheme.onSurface,
                ),
                onSelected: (value) {
                  if (value == 'delete' && !isDeleting) {
                    confirmDeleteCommunity(
                      context: context,
                      ref: ref,
                      community: community,
                      isAr: isAr,
                    );
                  }
                },
                itemBuilder: (context) {
                  final t = context.tokens;
                  return [
                    PopupMenuItem(
                      value: 'delete',
                      enabled: !isDeleting,
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline_rounded,
                            color: t.danger,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isAr ? 'حذف المجتمع' : 'Delete Community',
                            style: GoogleFonts.notoNaskhArabic(
                              color: t.danger,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ];
                },
              ),
          ],
        ),
        body: communityAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isAr
                        ? 'تعذر تحميل المجتمع.'
                        : "Couldn't load this community.",
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () =>
                        ref.invalidate(communityByIdProvider(communityId)),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (community) {
            if (community == null) {
              return Center(
                child: Text(
                  isAr
                      ? 'هذا المجتمع لم يعد متاحًا.'
                      : 'This community is no longer available.',
                ),
              );
            }
            return _Body(community: community, isAr: isAr);
          },
        ),
      ),
    );
  }

  static void confirmDeleteCommunity({
    required BuildContext context,
    required WidgetRef ref,
    required Community community,
    required bool isAr,
  }) {
    if (ref.read(deleteCommunityControllerProvider).isLoading) return;
    final t = context.tokens;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
        child: Consumer(
          builder: (dialogContext, dialogRef, _) {
            final isDeleting = dialogRef
                .watch(deleteCommunityControllerProvider)
                .isLoading;
            return AlertDialog(
              backgroundColor: t.surfaceCard,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: t.danger, size: 24),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      isAr ? 'حذف المجتمع' : 'Delete Community',
                      style: GoogleFonts.notoNaskhArabic(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: t.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              content: Text(
                isAr
                    ? 'هل أنت متأكد من حذف مجتمع "${community.name}" نهائياً؟ سيتم إلغاء المجتمع ولن يتمكن الأعضاء من الوصول إليه.'
                    : 'Are you sure you want to permanently delete "${community.name}"? This action cannot be undone.',
                style: GoogleFonts.notoNaskhArabic(
                  fontSize: 13.5,
                  color: t.textSecondary,
                  height: 1.5,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isDeleting
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: Text(
                    isAr ? 'إلغاء' : 'Cancel',
                    style: GoogleFonts.notoNaskhArabic(
                      color: t.textMuted,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: t.danger,
                    foregroundColor: t.textOnBrand,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: isDeleting
                      ? null
                      : () async {
                          Navigator.of(dialogContext).pop();
                          final scaffoldMessenger = ScaffoldMessenger.of(
                            context,
                          );
                          final navigator = Navigator.of(context);

                          HapticFeedback.mediumImpact();
                          final success = await ref
                              .read(deleteCommunityControllerProvider.notifier)
                              .deleteCommunity(
                                communityId: community.id,
                                imageUrl: community.imageUrl,
                              );

                          if (success) {
                            if (context.mounted && navigator.canPop()) {
                              navigator.pop();
                            }
                            scaffoldMessenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  isAr
                                      ? 'تم حذف المجتمع بنجاح'
                                      : 'Community deleted successfully',
                                ),
                                backgroundColor: t.success,
                              ),
                            );
                          } else {
                            scaffoldMessenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  isAr
                                      ? 'تعذر حذف المجتمع. تأكد من صلاحياتك.'
                                      : 'Failed to delete community.',
                                ),
                                backgroundColor: t.danger,
                              ),
                            );
                          }
                        },
                  child: Text(
                    isAr ? 'تأكيد الحذف' : 'Delete',
                    style: GoogleFonts.notoNaskhArabic(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Body extends ConsumerStatefulWidget {
  const _Body({required this.community, required this.isAr});

  final Community community;
  final bool isAr;

  @override
  ConsumerState<_Body> createState() => _BodyState();
}

class _BodyState extends ConsumerState<_Body>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final isAr = widget.isAr;
    final community = widget.community;
    final myUid = ref.watch(supabaseUserStreamProvider).value?.id;
    final isSuper =
        ref.watch(currentUserProfileProvider).value?.isSuperUser ?? false;
    final isCreator = myUid != null && community.creatorUid == myUid;
    final canDelete = myUid != null && (isCreator || isSuper);
    final isDeleting = ref.watch(deleteCommunityControllerProvider).isLoading;
    final isJoinLeaveLoading = ref.watch(joinLeaveControllerProvider).isLoading;
    final isAdminActionLoading = ref.watch(adminControllerProvider).isLoading;
    final joinedAsync = ref.watch(joinedCommunityIdsProvider);
    final joinedIds = joinedAsync.value ?? const <String>{};
    final isAdmin = community.isAdmin(myUid);
    final joined = joinedIds.contains(community.id) || isAdmin;
    final membersAsync = ref.watch(communityMembersProvider(community.id));
    final postsAsync = joined
        ? ref.watch(postsForCommunityProvider(community.id))
        : const AsyncData<List<ReportPost>>(<ReportPost>[]);
    final posts = postsAsync.value ?? const [];

    return NestedScrollView(
      headerSliverBuilder: (context, innerBoxIsScrolled) => [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (community.hasImage) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    child: Image.network(
                      community.imageUrl!,
                      width: double.infinity,
                      height: 180,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                _buildInfoCard(t),
                const SizedBox(height: AppSpacing.md),
                if (joined) ...[
                  ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => CreatePostPage(
                          postStatus: PostStatus.missing,
                          category: PostCategory.people,
                          communityId: community.id,
                        ),
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(
                      Icons.add_circle_outline_rounded,
                      size: 20,
                    ),
                    label: Text(
                      isAr ? 'انشر داخل المجتمع' : 'Post in Community',
                      style: GoogleFonts.notoNaskhArabic(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                if (!(joined && isCreator))
                  AppOutlinedActionButton(
                    label: joined
                        ? (isAr ? 'مغادرة المجتمع' : 'Leave Community')
                        : (isAr ? 'انضمام للمجتمع' : 'Join Community'),
                    icon: joined
                        ? Icons.logout_rounded
                        : Icons.group_add_rounded,
                    danger: joined,
                    isLoading: isJoinLeaveLoading,
                    onTap: isJoinLeaveLoading
                        ? null
                        : () async {
                            final messenger = ScaffoldMessenger.of(context);
                            if (joined) {
                              final confirmed = await showDialog<bool>(
                                context: context,
                                builder: (dialogContext) => AlertDialog(
                                  title: Text(
                                    isAr ? 'مغادرة المجتمع' : 'Leave Community',
                                    style: GoogleFonts.notoNaskhArabic(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  content: Text(
                                    isAr
                                        ? 'هل أنت متأكد من مغادرة هذا المجتمع؟ لن تتمكن من رؤية بلاغاته الخاصة بعد المغادرة.'
                                        : 'Are you sure you want to leave this community? Its private reports will be hidden until you rejoin.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(dialogContext, false),
                                      child: Text(isAr ? 'إلغاء' : 'Cancel'),
                                    ),
                                    ElevatedButton(
                                      onPressed: () =>
                                          Navigator.pop(dialogContext, true),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: t.danger,
                                      ),
                                      child: Text(
                                        isAr ? 'مغادرة' : 'Leave',
                                        style: TextStyle(color: t.textOnBrand),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                              if (confirmed != true || !context.mounted) return;
                            }
                            final success = await ref
                                .read(joinLeaveControllerProvider.notifier)
                                .toggle(
                                  communityId: community.id,
                                  currentlyJoined: joined,
                                );
                            if (!context.mounted) return;
                            if (!success) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    joined
                                        ? (isAr
                                              ? 'تعذر مغادرة المجتمع. حاول مرة أخرى.'
                                              : "Couldn't leave the community. Please try again.")
                                        : (isAr
                                              ? 'تعذر الانضمام إلى المجتمع. حاول مرة أخرى.'
                                              : "Couldn't join the community. Please try again."),
                                  ),
                                ),
                              );
                            } else {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    joined
                                        ? (isAr
                                              ? 'تمت مغادرة المجتمع.'
                                              : 'Left the community.')
                                        : (isAr
                                              ? 'تم الانضمام إلى المجتمع.'
                                              : 'Joined the community.'),
                                  ),
                                ),
                              );
                            }
                          },
                  ),
                const SizedBox(height: AppSpacing.md),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Divider(height: 1, thickness: 1, color: t.borderSubtle),
        ),
        SliverPersistentHeader(
          pinned: true,
          delegate: _SliverTabBarDelegate(
            TabBar(
              controller: _tabController,
              labelColor: t.brandPrimary,
              unselectedLabelColor: t.textMuted,
              indicatorColor: t.brandPrimary,
              indicatorWeight: 3,
              labelStyle: GoogleFonts.tajawal(
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
              unselectedLabelStyle: GoogleFonts.tajawal(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              tabs: [
                Tab(
                  icon: const Icon(Icons.campaign_outlined, size: 20),
                  text: '${isAr ? 'البلاغات' : 'Reports'} (${posts.length})',
                ),
                Tab(
                  icon: const Icon(Icons.group_outlined, size: 20),
                  text:
                      '${isAr ? 'الأعضاء' : 'Members'} (${community.memberCount})',
                ),
                Tab(
                  icon: const Icon(Icons.info_outline_rounded, size: 20),
                  text: isAr ? 'عن المجتمع' : 'About',
                ),
              ],
            ),
            color: Theme.of(context).scaffoldBackgroundColor,
            postsCount: posts.length,
            memberCount: community.memberCount,
            isAr: isAr,
          ),
        ),
      ],
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Reports
          _buildReportsTab(t, joined, joinedAsync, postsAsync, posts, isAr),
          // Tab 2: Members & Admins
          _buildMembersTab(
            t,
            membersAsync,
            isAdmin,
            myUid,
            isAr,
            isAdminActionLoading,
          ),
          // Tab 3: About & Rules
          _buildAboutTab(t, community, isAdmin, canDelete, isDeleting, isAr),
        ],
      ),
    );
  }

  Widget _buildInfoCard(AppColorTokens t) {
    final community = widget.community;
    final isAr = widget.isAr;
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
          Text(
            community.name,
            style: GoogleFonts.notoNaskhArabic(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              color: t.textPrimary,
            ),
          ),
          if (community.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              community.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.notoNaskhArabic(
                fontSize: 13,
                color: t.textSecondary,
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              _stat(
                Icons.group_rounded,
                isAr ? 'أعضاء' : 'Members',
                '${community.memberCount}',
                t,
              ),
              const SizedBox(width: 8),
              _stat(
                Icons.calendar_today_outlined,
                isAr ? 'أُنشئ' : 'Created',
                _formatDate(community.createdAt),
                t,
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.year}/${date.month.toString().padLeft(2, '0')}';

  Widget _stat(IconData icon, String label, String value, AppColorTokens t) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: t.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: t.brandPrimary),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.notoNaskhArabic(
                  fontSize: 10,
                  color: t.textMuted,
                ),
              ),
              Text(
                value,
                style: GoogleFonts.notoNaskhArabic(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: t.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReportsTab(
    AppColorTokens t,
    bool joined,
    AsyncValue<Set<String>> joinedAsync,
    AsyncValue<List<ReportPost>> postsAsync,
    List<ReportPost> posts,
    bool isAr,
  ) {
    if (!joined) {
      if (joinedAsync.isLoading && !joinedAsync.hasValue) {
        return const Center(child: CircularProgressIndicator());
      }
      if (joinedAsync.hasError) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isAr
                      ? 'تعذر التحقق من عضويتك في المجتمع.'
                      : "Couldn't verify your community membership.",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: t.textMuted),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => ref.invalidate(joinedCommunityIdsProvider),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
                ),
              ],
            ),
          ),
        );
      }
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [_joinToSeePostsState(t, isAr)],
      );
    }
    if (postsAsync.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (postsAsync.hasError) {
      return Center(child: _errorPostsState(t, isAr));
    }
    if (posts.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [_emptyPostsState(t, isAr)],
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: posts.length,
      itemBuilder: (_, index) => PostCard(
        post: posts[index],
        heroTagPrefix: 'community-${widget.community.id}',
      ),
    );
  }

  Widget _buildMembersTab(
    AppColorTokens t,
    AsyncValue<List<CommunityMember>> membersAsync,
    bool isAdmin,
    String? myUid,
    bool isAr,
    bool isAdminActionLoading,
  ) {
    return membersAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isAr ? 'تعذر تحميل الأعضاء.' : "Couldn't load members.",
                textAlign: TextAlign.center,
                style: TextStyle(color: t.textMuted),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => ref.invalidate(
                  communityMembersProvider(widget.community.id),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (members) {
        if (members.isEmpty) {
          return Center(
            child: Text(
              isAr ? 'لا يوجد أعضاء بعد.' : 'No members yet.',
              style: TextStyle(color: t.textMuted),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: members.length,
          separatorBuilder: (context, index) =>
              Divider(height: 1, color: t.borderSubtle),
          itemBuilder: (context, i) => _memberTile(
            context,
            t,
            members[i],
            isAdmin,
            myUid,
            isAr,
            isAdminActionLoading,
          ),
        );
      },
    );
  }

  Widget _memberTile(
    BuildContext context,
    AppColorTokens t,
    CommunityMember member,
    bool viewerIsAdmin,
    String? myUid,
    bool isAr,
    bool isAdminActionLoading,
  ) {
    final community = widget.community;
    final memberIsAdmin = community.isAdmin(member.uid);
    final canManage =
        viewerIsAdmin &&
        member.uid != community.creatorUid &&
        member.uid != myUid;
    final hasPhoto =
        member.photoUrl != null && member.photoUrl!.trim().isNotEmpty;
    final trimmedName = member.displayName.trim();
    final initial = trimmedName.isNotEmpty ? trimmedName.characters.first : '?';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: t.brandPrimary.withValues(alpha: 0.15),
            backgroundImage: hasPhoto
                ? NetworkImage(member.photoUrl!.trim())
                : null,
            onBackgroundImageError: hasPhoto ? (_, _) {} : null,
            child: !hasPhoto
                ? Text(
                    initial,
                    style: TextStyle(
                      color: t.brandPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        member.displayName,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.tajawal(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: t.textPrimary,
                        ),
                      ),
                    ),
                    if (memberIsAdmin) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: t.brandPrimary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isAr ? 'مشرف' : 'Admin',
                          style: GoogleFonts.tajawal(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: t.brandPrimary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  isAr
                      ? 'انضم: ${_formatDate(member.joinedAt)}'
                      : 'Joined: ${_formatDate(member.joinedAt)}',
                  style: TextStyle(fontSize: 11, color: t.textMuted),
                ),
              ],
            ),
          ),
          if (canManage)
            PopupMenuButton<String>(
              enabled: !isAdminActionLoading,
              icon: Icon(Icons.more_vert_rounded, color: t.textMuted, size: 20),
              onSelected: (action) async {
                if (ref.read(adminControllerProvider).isLoading) return;
                HapticFeedback.selectionClick();
                final messenger = ScaffoldMessenger.of(context);
                final adminNotifier = ref.read(
                  adminControllerProvider.notifier,
                );
                bool? success;
                if (action == 'promote') {
                  success = await adminNotifier.promote(
                    community.id,
                    member.uid,
                  );
                } else if (action == 'demote') {
                  success = await adminNotifier.demote(
                    community.id,
                    member.uid,
                  );
                } else if (action == 'remove') {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => Directionality(
                      textDirection: isAr
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                      child: AlertDialog(
                        title: Text(isAr ? 'إزالة العضو' : 'Remove Member'),
                        content: Text(
                          isAr
                              ? 'هل أنت متأكد من رغبتك في إزالة ${member.displayName} من المجتمع؟'
                              : 'Are you sure you want to remove ${member.displayName}?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: Text(isAr ? 'إلغاء' : 'Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: Text(
                              isAr ? 'إزالة' : 'Remove',
                              style: TextStyle(color: t.danger),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                  if (confirm == true) {
                    success = await adminNotifier.removeMember(
                      community.id,
                      member.uid,
                    );
                  }
                }
                if (success == false && mounted) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        isAr
                            ? 'تعذر تنفيذ الإجراء. تحقق من صلاحياتك وحاول مرة أخرى.'
                            : "Couldn't complete this action. Please check your permissions and try again.",
                      ),
                    ),
                  );
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: memberIsAdmin ? 'demote' : 'promote',
                  child: Text(
                    memberIsAdmin
                        ? (isAr ? 'إلغاء صفة المشرف' : 'Remove Admin')
                        : (isAr ? 'ترقية لمشرف' : 'Make Admin'),
                  ),
                ),
                PopupMenuItem(
                  value: 'remove',
                  child: Text(
                    isAr ? 'إزالة من المجتمع' : 'Remove Member',
                    style: TextStyle(color: t.danger),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildAboutTab(
    AppColorTokens t,
    Community community,
    bool isAdmin,
    bool canDelete,
    bool isDeleting,
    bool isAr,
  ) {
    final rules = community.rules.isNotEmpty
        ? community.rules
        : Community.defaultRules(isAr);

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Container(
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
                    Icons.info_outline_rounded,
                    color: t.brandPrimary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isAr ? 'عن هذا المجتمع' : 'About this community',
                    style: GoogleFonts.notoNaskhArabic(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: t.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                community.description.isEmpty
                    ? (isAr
                          ? 'لا يوجد وصف مضاف لهذا المجتمع.'
                          : 'No description provided for this community.')
                    : community.description,
                style: GoogleFonts.notoNaskhArabic(
                  fontSize: 13.5,
                  color: t.textSecondary,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Container(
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
                  Icon(Icons.gavel_rounded, color: t.statusWarning, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isAr
                          ? 'قواعد المجتمع وإرشاداته'
                          : 'Community Rules & Guidelines',
                      style: GoogleFonts.notoNaskhArabic(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: t.textPrimary,
                      ),
                    ),
                  ),
                  if (isAdmin)
                    TextButton.icon(
                      onPressed: () =>
                          _openEditRulesSheet(context, community, rules, isAr),
                      icon: Icon(
                        Icons.edit_note_rounded,
                        size: 18,
                        color: t.brandPrimary,
                      ),
                      label: Text(
                        isAr ? 'تعديل' : 'Edit',
                        style: GoogleFonts.notoNaskhArabic(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: t.brandPrimary,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              ...rules.asMap().entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        margin: const EdgeInsets.only(top: 2),
                        decoration: BoxDecoration(
                          color: t.brandPrimary.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            (entry.key + 1).toString(),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: t.brandPrimary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          entry.value,
                          style: TextStyle(
                            fontSize: 13,
                            color: t.textSecondary,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (canDelete) ...[
          const SizedBox(height: AppSpacing.lg),
          AppOutlinedActionButton(
            label: isAr ? 'حذف هذا المجتمع' : 'Delete This Community',
            icon: Icons.delete_outline_rounded,
            danger: true,
            isLoading: isDeleting,
            onTap: isDeleting
                ? null
                : () => CommunityDetailPage.confirmDeleteCommunity(
                    context: context,
                    ref: ref,
                    community: community,
                    isAr: isAr,
                  ),
          ),
        ],
      ],
    );
  }

  void _openEditRulesSheet(
    BuildContext context,
    Community community,
    List<String> currentRules,
    bool isAr,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _EditRulesSheet(
        community: community,
        initialRules: currentRules,
        isAr: isAr,
      ),
    );
  }

  Widget _emptyPostsState(AppColorTokens t, bool isAr) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 18),
      decoration: BoxDecoration(
        color: t.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Column(
        children: [
          Icon(Icons.group_outlined, size: 34, color: t.brandPrimary),
          const SizedBox(height: 10),
          Text(
            isAr
                ? 'لا توجد بلاغات داخل هذا المجتمع بعد'
                : 'No reports yet in this community',
            style: GoogleFonts.notoNaskhArabic(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: t.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isAr
                ? 'أضف أول بلاغ وسيظهر هنا للجميع داخل المجتمع.'
                : 'Add the first report and it will appear here for everyone.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: t.textMuted, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _joinToSeePostsState(AppColorTokens t, bool isAr) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 18),
      decoration: BoxDecoration(
        color: t.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Row(
        children: [
          Icon(Icons.lock_outline_rounded, color: t.brandPrimary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              isAr
                  ? 'انضم للمجتمع لرؤية البلاغات والمشاركة فيها.'
                  : 'Join the community to view and participate in its reports.',
              style: TextStyle(
                fontSize: 13,
                color: t.textSecondary,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorPostsState(AppColorTokens t, bool isAr) {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: t.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isAr
                ? 'تعذر تحميل بلاغات المجتمع. حاول مرة أخرى.'
                : 'Couldn’t load community reports. Please try again.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: t.textMuted),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () =>
                ref.invalidate(postsForCommunityProvider(widget.community.id)),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
          ),
        ],
      ),
    );
  }
}

class _SliverTabBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverTabBarDelegate(
    this._tabBar, {
    required this.color,
    required this.postsCount,
    required this.memberCount,
    required this.isAr,
  });

  final TabBar _tabBar;
  final Color color;
  final int postsCount;
  final int memberCount;
  final bool isAr;

  @override
  double get minExtent => _tabBar.preferredSize.height;
  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(color: color, child: _tabBar);
  }

  @override
  bool shouldRebuild(_SliverTabBarDelegate oldDelegate) {
    return postsCount != oldDelegate.postsCount ||
        memberCount != oldDelegate.memberCount ||
        isAr != oldDelegate.isAr ||
        color != oldDelegate.color;
  }
}

class AppOutlinedActionButton extends StatelessWidget {
  const AppOutlinedActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.danger = false,
    this.isLoading = false,
    super.key,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool danger;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final color = danger ? t.danger : t.brandPrimary;
    final disabled = onTap == null || isLoading;
    return GestureDetector(
      onTap: disabled ? null : onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: disabled ? 0.6 : 1.0,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: color, width: 1.4),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading)
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: color,
                  ),
                )
              else
                Icon(icon, color: color, size: 18),
              const SizedBox(width: 8),
              Text(
                label,
                style: GoogleFonts.tajawal(
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditRulesSheet extends ConsumerStatefulWidget {
  const _EditRulesSheet({
    required this.community,
    required this.initialRules,
    required this.isAr,
  });

  final Community community;
  final List<String> initialRules;
  final bool isAr;

  @override
  ConsumerState<_EditRulesSheet> createState() => _EditRulesSheetState();
}

class _EditRulesSheetState extends ConsumerState<_EditRulesSheet> {
  late final List<TextEditingController> _controllers;
  final _newRuleController = TextEditingController();
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controllers = widget.initialRules
        .map((r) => TextEditingController(text: r))
        .toList();
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    _newRuleController.dispose();
    super.dispose();
  }

  void _addRule() {
    final text = _newRuleController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _controllers.add(TextEditingController(text: text));
      _newRuleController.clear();
      _errorMessage = null;
    });
    HapticFeedback.selectionClick();
  }

  void _removeRule(int index) {
    final removed = _controllers[index];
    setState(() {
      _controllers.removeAt(index);
      _errorMessage = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      removed.dispose();
    });
    HapticFeedback.selectionClick();
  }

  Future<void> _saveRules() async {
    if (_isSaving) return;
    final pendingRule = _newRuleController.text.trim();
    final rules = <String>[
      ..._controllers.map((c) => c.text.trim()).where((s) => s.isNotEmpty),
      if (pendingRule.isNotEmpty) pendingRule,
    ];
    if (rules.isEmpty) {
      setState(() {
        _errorMessage = widget.isAr
            ? 'يجب أن يحتوي المجتمع على قاعدة واحدة على الأقل.'
            : 'A community must have at least one rule.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    bool success = false;
    try {
      success = await ref
          .read(communityRulesControllerProvider.notifier)
          .updateRules(widget.community.id, rules);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
    if (!mounted) return;

    if (success) {
      HapticFeedback.mediumImpact();
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            widget.isAr
                ? 'تم تحديث قواعد المجتمع بنجاح'
                : 'Community rules updated successfully',
          ),
        ),
      );
    } else {
      setState(() {
        _errorMessage = widget.isAr
            ? 'تعذر حفظ القواعد. تحقق من صلاحياتك.'
            : 'Failed to save rules. Check your permissions.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final isAr = widget.isAr;

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Material(
        color: t.surfaceCard,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: t.borderSubtle,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(Icons.gavel_rounded, color: t.statusWarning, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isAr ? 'تعديل قواعد المجتمع' : 'Edit Community Rules',
                        style: GoogleFonts.notoNaskhArabic(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: t.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  isAr
                      ? 'يمكنك إضافة قواعد جديدة أو حذف وتعديل القواعد الحالية لتوجيه الأعضاء.'
                      : 'Add, edit, or remove rules to guide community members.',
                  style: GoogleFonts.notoNaskhArabic(
                    fontSize: 12.5,
                    color: t.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.38,
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _controllers.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      return Row(
                        key: ObjectKey(_controllers[index]),
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: t.brandPrimary.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                '${index + 1}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: t.brandPrimary,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _controllers[index],
                              maxLines: null,
                              style: GoogleFonts.notoNaskhArabic(
                                fontSize: 13,
                                color: t.textPrimary,
                              ),
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: t.surfaceElevated,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide(color: t.borderSubtle),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide(color: t.borderSubtle),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide(
                                    color: t.brandPrimary,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              color: t.danger,
                              size: 22,
                            ),
                            onPressed: _isSaving
                                ? null
                                : () => _removeRule(index),
                            tooltip: isAr ? 'حذف القاعدة' : 'Remove rule',
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _newRuleController,
                        style: GoogleFonts.notoNaskhArabic(
                          fontSize: 13,
                          color: t.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: isAr
                              ? 'اكتب نص قاعدة جديدة...'
                              : 'Enter new rule text...',
                          hintStyle: GoogleFonts.notoNaskhArabic(
                            fontSize: 13,
                            color: t.textMuted,
                          ),
                          filled: true,
                          fillColor: t.surfaceElevated,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: t.borderSubtle),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: t.borderSubtle),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: t.brandPrimary,
                              width: 1.5,
                            ),
                          ),
                        ),
                        onSubmitted: (_) => _addRule(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _isSaving ? null : _addRule,
                      icon: const Icon(Icons.add_rounded, size: 20),
                      style: IconButton.styleFrom(
                        backgroundColor: t.brandPrimary,
                        foregroundColor: t.textOnBrand,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _errorMessage!,
                    style: GoogleFonts.notoNaskhArabic(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: t.danger,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _isSaving ? null : _saveRules,
                  style: FilledButton.styleFrom(
                    backgroundColor: t.brandPrimary,
                    foregroundColor: t.textOnBrand,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isSaving
                      ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: t.textOnBrand,
                          ),
                        )
                      : Text(
                          isAr ? 'حفظ القواعد' : 'Save Rules',
                          style: GoogleFonts.notoNaskhArabic(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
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
