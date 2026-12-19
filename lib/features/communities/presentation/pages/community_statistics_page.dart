import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/models/post_status.dart';
import 'package:mafqud/core/models/report_post.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/core/utils/arabic_plural.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/communities/application/communities_providers.dart';
import 'package:mafqud/features/communities/domain/community.dart';
import 'package:mafqud/features/posts/application/posts_providers.dart';
import 'package:mafqud/features/posts/data/posts_repository.dart';

class CommunitiesStatisticsPage extends ConsumerWidget {
  const CommunitiesStatisticsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(isArabicProvider);
    final communitiesAsync = ref.watch(allCommunitiesStreamProvider);
    final theme = Theme.of(context);

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            isAr ? 'إحصائيات المجتمعات' : 'Community Statistics',
            style: GoogleFonts.tajawal(fontWeight: FontWeight.w800),
          ),
        ),
        body: communitiesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isAr
                        ? 'تعذر تحميل إحصائيات المجتمعات.'
                        : 'Couldn’t load community statistics.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () =>
                        ref.invalidate(allCommunitiesStreamProvider),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (communities) {
            final totalMembers = communities.fold<int>(
              0,
              (total, community) => total + community.memberCount,
            );
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _StatsList(
                  items: [
                    _StatItem(
                      label: isAr ? 'المجتمعات' : 'Communities',
                      value: communities.length.toString(),
                      icon: Icons.groups_outlined,
                    ),
                    _StatItem(
                      label: isAr ? 'إجمالي الأعضاء' : 'Total members',
                      value: totalMembers.toString(),
                      icon: Icons.group_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  isAr ? 'إحصائيات كل مجتمع' : 'Statistics by community',
                  style: GoogleFonts.tajawal(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                if (communities.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        isAr ? 'لا توجد مجتمعات بعد.' : 'No communities yet.',
                        style: TextStyle(color: context.tokens.textMuted),
                      ),
                    ),
                  )
                else
                  ...communities.map(
                    (community) =>
                        _CommunityStatsTile(community: community, isAr: isAr),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class CommunityStatisticsPage extends ConsumerWidget {
  const CommunityStatisticsPage({required this.communityId, super.key});

  final String communityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(isArabicProvider);
    final communityAsync = ref.watch(communityByIdProvider(communityId));
    final userId = ref.watch(supabaseUserStreamProvider).value?.id;
    final joinedAsync = ref.watch(joinedCommunityIdsProvider);
    final joinedIds = joinedAsync.value ?? const <String>{};
    final community = communityAsync.value;
    final canViewReports =
        community != null &&
        (joinedIds.contains(community.id) || community.isAdmin(userId));
    final statsAsync = canViewReports
        ? ref.watch(communityReportStatsProvider(communityId))
        : const AsyncData<ReportStats?>(null);
    final serverStats = statsAsync.value;
    final postsAsync = canViewReports
        ? ref.watch(postsForCommunityProvider(communityId))
        : const AsyncData<List<ReportPost>>(<ReportPost>[]);
    final theme = Theme.of(context);

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            isAr ? 'إحصائيات المجتمع' : 'Community Statistics',
            style: GoogleFonts.tajawal(fontWeight: FontWeight.w800),
          ),
        ),
        body: communityAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isAr
                        ? 'تعذر تحميل إحصائيات المجتمع.'
                        : 'Couldn’t load community statistics.',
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

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  community.name,
                  style: GoogleFonts.tajawal(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                _StatsList(
                  items: [
                    _StatItem(
                      label: isAr ? 'الأعضاء' : 'Members',
                      value: community.memberCount.toString(),
                      icon: Icons.group_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  isAr ? 'إحصائيات البلاغات' : 'Report statistics',
                  style: GoogleFonts.tajawal(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                if (!canViewReports &&
                    joinedAsync.isLoading &&
                    !joinedAsync.hasValue)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (!canViewReports && joinedAsync.hasError)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _InfoMessage(
                        message: isAr
                            ? 'تعذر التحقق من عضويتك في المجتمع.'
                            : 'Couldn’t verify your community membership.',
                      ),
                      OutlinedButton.icon(
                        onPressed: () =>
                            ref.invalidate(joinedCommunityIdsProvider),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
                      ),
                    ],
                  )
                else if (!canViewReports)
                  _InfoMessage(
                    message: isAr
                        ? 'انضم إلى المجتمع لعرض إحصائيات بلاغاته.'
                        : 'Join this community to view its report statistics.',
                  )
                else if (serverStats != null)
                  _StatsList(
                    items: [
                      _StatItem(
                        label: isAr ? 'إجمالي البلاغات' : 'Total reports',
                        value: serverStats.total.toString(),
                        icon: Icons.campaign_outlined,
                      ),
                      _StatItem(
                        label: isAr ? 'مفقود' : 'Missing',
                        value: serverStats.activeMissing.toString(),
                        icon: Icons.search_rounded,
                      ),
                      _StatItem(
                        label: isAr ? 'موجود' : 'Found',
                        value: serverStats.activeFound.toString(),
                        icon: Icons.check_circle_outline_rounded,
                      ),
                      _StatItem(
                        label: isAr ? 'تم الحل' : 'Resolved',
                        value: serverStats.resolved.toString(),
                        icon: Icons.task_alt_rounded,
                      ),
                    ],
                  )
                else
                  postsAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (_, _) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _InfoMessage(
                          message: isAr
                              ? 'تعذر تحميل إحصائيات البلاغات.'
                              : 'Couldn’t load report statistics.',
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            ref.invalidate(
                              postsForCommunityProvider(communityId),
                            );
                            ref.invalidate(
                              communityReportStatsProvider(communityId),
                            );
                          },
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
                        ),
                      ],
                    ),
                    data: (posts) {
                      final missing = posts
                          .where(
                            (post) =>
                                post.status == PostStatus.missing &&
                                !post.resolution.isClosed,
                          )
                          .length;
                      final found = posts
                          .where(
                            (post) =>
                                post.status == PostStatus.found &&
                                !post.resolution.isClosed,
                          )
                          .length;
                      final resolved = posts
                          .where((post) => post.resolution.isClosed)
                          .length;
                      return _StatsList(
                        items: [
                          _StatItem(
                            label: isAr ? 'إجمالي البلاغات' : 'Total reports',
                            value: posts.length.toString(),
                            icon: Icons.campaign_outlined,
                          ),
                          _StatItem(
                            label: isAr ? 'مفقود' : 'Missing',
                            value: missing.toString(),
                            icon: Icons.search_rounded,
                          ),
                          _StatItem(
                            label: isAr ? 'موجود' : 'Found',
                            value: found.toString(),
                            icon: Icons.check_circle_outline_rounded,
                          ),
                          _StatItem(
                            label: isAr ? 'تم الحل' : 'Resolved',
                            value: resolved.toString(),
                            icon: Icons.task_alt_rounded,
                          ),
                        ],
                      );
                    },
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CommunityStatsTile extends StatelessWidget {
  const _CommunityStatsTile({required this.community, required this.isAr});

  final Community community;
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => CommunityStatisticsPage(communityId: community.id),
          ),
        ),
        leading: Icon(Icons.groups_outlined, color: t.brandPrimary),
        title: Text(
          community.name,
          style: GoogleFonts.tajawal(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(formatMemberCount(community.memberCount, isArabic: isAr)),
        trailing: Icon(
          isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
        ),
      ),
    );
  }
}

class _StatsList extends StatelessWidget {
  const _StatsList({required this.items});

  final List<_StatItem> items;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final total = int.tryParse(items.isNotEmpty ? items.first.value : '0') ?? 0;
    final resolved =
        int.tryParse(items.length >= 4 ? items[3].value : '0') ?? 0;
    final ratio = total > 0 ? (resolved / total).clamp(0.0, 1.0) : 0.0;
    final percent = (ratio * 100).round();
    final isAr = Directionality.of(context) == TextDirection.rtl;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.45,
          ),
          itemBuilder: (context, index) {
            final item = items[index];
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: t.surfaceCard,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: t.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(item.icon, color: t.brandPrimary, size: 22),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.value,
                        style: GoogleFonts.tajawal(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: t.textPrimary,
                          height: 1.05,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.tajawal(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: t.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: t.surfaceCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: t.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isAr ? 'نسبة حل البلاغات' : 'Resolution rate',
                    style: GoogleFonts.tajawal(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: t.textPrimary,
                    ),
                  ),
                  Text(
                    '$percent%',
                    style: GoogleFonts.tajawal(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: t.success,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 8,
                  backgroundColor: t.borderSubtle,
                  valueColor: AlwaysStoppedAnimation<Color>(t.success),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoMessage extends StatelessWidget {
  const _InfoMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(message, style: TextStyle(color: context.tokens.textMuted)),
    );
  }
}

class _StatItem {
  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;
}
