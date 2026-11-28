import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';
import 'package:mafqud/core/theme/app_dimens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/communities/application/communities_providers.dart';
import 'package:mafqud/features/communities/domain/community.dart';
import 'package:mafqud/features/communities/presentation/pages/community_detail_page.dart';
import 'package:mafqud/shared/widgets/app_button.dart';
import 'package:mafqud/shared/widgets/app_text_field.dart';

class MafqudCommunitiesPage extends ConsumerStatefulWidget {
  const MafqudCommunitiesPage({super.key});

  @override
  ConsumerState<MafqudCommunitiesPage> createState() =>
      _MafqudCommunitiesPageState();
}

class _MafqudCommunitiesPageState extends ConsumerState<MafqudCommunitiesPage> {
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openCreateSheet(bool isAr) async {
    HapticFeedback.mediumImpact();
    final nameController = TextEditingController();
    final descController = TextEditingController();
    File? coverImage;
    final picker = ImagePicker();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setInnerState) {
            final isSubmitting = ref
                .watch(createCommunityControllerProvider)
                .isLoading;
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isAr ? 'إنشاء مجتمع جديد' : 'Create New Community',
                    style: GoogleFonts.tajawal(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isAr
                        ? 'أنشئ مجتمعك المحلي وادعُ الآخرين للمشاركة.'
                        : 'Create your local community and invite others.',
                    style: TextStyle(
                      fontSize: 13,
                      color: context.tokens.textMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  GestureDetector(
                    onTap: () async {
                      final picked = await picker.pickImage(
                        source: ImageSource.gallery,
                        maxWidth: 1600,
                        imageQuality: 85,
                      );
                      if (picked != null) {
                        setInnerState(() => coverImage = File(picked.path));
                      }
                    },
                    child: Container(
                      height: 140,
                      decoration: BoxDecoration(
                        color: context.tokens.surfaceElevated,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        border: Border.all(color: context.tokens.borderSubtle),
                      ),
                      child: coverImage == null
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.add_a_photo_outlined,
                                    color: context.tokens.textMuted,
                                    size: 28,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    isAr
                                        ? 'اضغط لإضافة صورة للمجتمع'
                                        : 'Tap to add a community image',
                                    style: TextStyle(
                                      color: context.tokens.textMuted,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(AppRadius.lg),
                              child: Image.file(
                                coverImage!,
                                width: double.infinity,
                                height: 140,
                                fit: BoxFit.cover,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: isAr ? 'اسم المجتمع' : 'Community name',
                    controller: nameController,
                    prefixIcon: Icons.group_outlined,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: isAr ? 'وصف مختصر' : 'Short description',
                    controller: descController,
                    prefixIcon: Icons.description_outlined,
                    maxLines: 2,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppButton(
                    label: isAr ? 'إنشاء المجتمع' : 'Create Community',
                    icon: Icons.groups_rounded,
                    isLoading: isSubmitting,
                    onPressed: () async {
                      final name = nameController.text.trim();
                      if (name.isEmpty) return;
                      final success = await ref
                          .read(createCommunityControllerProvider.notifier)
                          .submit(
                            name: name,
                            description: descController.text.trim(),
                            coverImage: coverImage,
                          );
                      if (sheetContext.mounted) Navigator.pop(sheetContext);
                      if (!success && mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              isAr
                                  ? 'تعذر إنشاء المجتمع.'
                                  : 'Couldn\'t create the community.',
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final theme = Theme.of(context);
    final t = context.tokens;
    final communitiesAsync = ref.watch(allCommunitiesStreamProvider);
    final myUid = ref.watch(firebaseUserStreamProvider).value?.uid;
    final joinedIds =
        ref.watch(joinedCommunityIdsProvider).value ?? const <String>{};

    return communitiesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Text(
          isAr ? 'تعذر تحميل المجتمعات.' : 'Couldn\'t load communities.',
        ),
      ),
      data: (all) {
        final query = _searchQuery.trim().toLowerCase();
        final filtered = query.isEmpty
            ? all
            : all.where((c) => c.name.toLowerCase().contains(query)).toList();
        final joined = all
            .where(
              (c) =>
                  joinedIds.contains(c.id) ||
                  (myUid != null && c.isAdmin(myUid)),
            )
            .toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAr ? 'المجتمعات' : 'Communities',
                        style: GoogleFonts.tajawal(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        isAr
                            ? 'انضم إلى مجتمعات وشارك في البلاغات.'
                            : 'Join communities and engage in reports.',
                        style: TextStyle(fontSize: 12, color: t.textMuted),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => _openCreateSheet(isAr),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      gradient: t.brandGradient,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add, color: t.brandOnPrimary, size: 18),
                        const SizedBox(width: 6),
                        Text(
                          isAr ? 'إنشاء' : 'Create',
                          style: GoogleFonts.tajawal(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: t.brandOnPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                color: t.surfaceCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: t.borderSubtle),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _searchQuery = v),
                decoration: InputDecoration(
                  hintText: isAr ? 'ابحث عن مجتمع...' : 'Search communities...',
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  prefixIcon: Icon(Icons.search_rounded, color: t.textMuted),
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (joined.isNotEmpty && _searchQuery.isEmpty) ...[
              _sectionHeader(
                isAr ? 'منضم إليها' : 'Joined',
                '${joined.length}',
                t,
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 80,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: joined.length,
                  itemBuilder: (context, index) =>
                      _joinedChip(joined[index], isAr, t),
                ),
              ),
              const SizedBox(height: 20),
              _sectionHeader(
                isAr ? 'جميع المجتمعات' : 'All Communities',
                '${all.length}',
                t,
              ),
              const SizedBox(height: 10),
            ],
            if (filtered.isEmpty)
              _emptyState(all.isEmpty, isAr, t)
            else
              ...filtered.map(
                (c) => _CommunityCard(
                  community: c,
                  joined:
                      joinedIds.contains(c.id) ||
                      (myUid != null && c.isAdmin(myUid)),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _sectionHeader(String title, String count, AppColorTokens t) {
    return Row(
      children: [
        Text(
          title,
          style: GoogleFonts.tajawal(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: t.textPrimary,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: t.brandPrimary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            count,
            style: GoogleFonts.tajawal(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: t.brandPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _joinedChip(Community c, bool isAr, AppColorTokens t) {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CommunityDetailPage(communityId: c.id),
        ),
      ),
      child: Container(
        width: 160,
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: t.brandGradient,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(Icons.groups_rounded, color: t.textOnBrand, size: 16),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: t.brandOnPrimary.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    isAr ? 'منضم' : 'Joined',
                    style: GoogleFonts.tajawal(
                      fontSize: 9,
                      color: t.brandOnPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              c.name,
              style: GoogleFonts.tajawal(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: t.textOnBrand,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState(bool noneAtAll, bool isAr, AppColorTokens t) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
      decoration: BoxDecoration(
        color: t.surfaceCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: t.brandPrimary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.group_off_outlined,
              size: 36,
              color: t.brandPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            noneAtAll
                ? (isAr ? 'لا توجد مجتمعات بعد' : 'No communities yet')
                : (isAr ? 'لا توجد مجتمعات مطابقة' : 'No matching communities'),
            style: GoogleFonts.tajawal(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: t.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            noneAtAll
                ? (isAr
                      ? 'أنشئ مجتمعك المحلي وادعُ الآخرين للمشاركة.'
                      : 'Create your local community and invite others.')
                : (isAr
                      ? 'جرّب البحث بكلمة أخرى أو أنشئ مجتمعك الخاص.'
                      : 'Try another search or create your own.'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: t.textMuted, height: 1.6),
          ),
        ],
      ),
    );
  }
}

class _CommunityCard extends ConsumerStatefulWidget {
  const _CommunityCard({required this.community, required this.joined});

  final Community community;
  final bool joined;

  @override
  ConsumerState<_CommunityCard> createState() => _CommunityCardState();
}

class _CommunityCardState extends ConsumerState<_CommunityCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.community;
    final t = context.tokens;
    final isAr = ref.watch(isArabicProvider);
    final membersAsync = ref.watch(communityMembersProvider(c.id));

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: t.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: t.brandGradient,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: c.hasImage
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.network(
                              c.imageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Icon(
                                Icons.groups_rounded,
                                color: t.brandOnPrimary,
                              ),
                            ),
                          )
                        : Icon(
                            Icons.groups_rounded,
                            color: t.brandOnPrimary,
                            size: 24,
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.name,
                          style: GoogleFonts.tajawal(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: t.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.group_outlined,
                              size: 12,
                              color: t.textMuted,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              context.l10n.membersCount(c.memberCount),
                              style: TextStyle(
                                fontSize: 11,
                                color: t.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    children: [
                      _actionButton(c, isAr, t),
                      const SizedBox(height: 4),
                      Icon(
                        _expanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: t.textMuted,
                        size: 18,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            child: _expanded
                ? Container(
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: t.borderSubtle)),
                    ),
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.description.isEmpty
                              ? (isAr ? 'لا يوجد وصف' : 'No description')
                              : c.description,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: t.textSecondary,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 10),
                        membersAsync.when(
                          loading: () => const SizedBox.shrink(),
                          error: (e, _) => const SizedBox.shrink(),
                          data: (members) {
                            final admins = members
                                .where((m) => c.isAdmin(m.uid))
                                .toList();
                            if (admins.isEmpty) return const SizedBox.shrink();
                            return Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: admins
                                  .map(
                                    (a) => Chip(
                                      label: Text(
                                        a.displayName,
                                        style: GoogleFonts.tajawal(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            );
                          },
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _actionButton(Community c, bool isAr, AppColorTokens t) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        if (widget.joined) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => CommunityDetailPage(communityId: c.id),
            ),
          );
        } else {
          ref
              .read(joinLeaveControllerProvider.notifier)
              .toggle(communityId: c.id, currentlyJoined: false);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: widget.joined ? t.statusFoundContainer : t.brandPrimary,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: widget.joined ? t.success : t.brandPrimary),
        ),
        child: Text(
          widget.joined
              ? (isAr ? 'دخول' : 'Enter')
              : (isAr ? 'انضمام' : 'Join'),
          style: GoogleFonts.tajawal(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: widget.joined ? t.success : t.textOnBrand,
          ),
        ),
      ),
    );
  }
}
