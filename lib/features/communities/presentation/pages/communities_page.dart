import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/communities/application/communities_providers.dart';
import 'package:mafqud/features/communities/domain/community.dart';
import 'package:mafqud/features/communities/presentation/pages/community_detail_page.dart';
import 'package:mafqud/core/models/report_post.dart';
import 'package:mafqud/features/posts/application/posts_providers.dart';
import 'package:mafqud/features/posts/presentation/widgets/post_card.dart';
import 'package:mafqud/shared/widgets/app_button.dart';
import 'package:mafqud/shared/widgets/app_text_field.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Design constants
// ─────────────────────────────────────────────────────────────────────────────
const double _kPad = 20;
const double _kRadius = 22;
const double _kCardRadius = 20;

class MafqudCommunitiesPage extends ConsumerStatefulWidget {
  const MafqudCommunitiesPage({super.key});

  @override
  ConsumerState<MafqudCommunitiesPage> createState() =>
      _MafqudCommunitiesPageState();
}

class _MafqudCommunitiesPageState extends ConsumerState<MafqudCommunitiesPage> {
  String _searchQuery = '';
  bool _showMyCommunitiesOnly = false;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ── Create-community bottom sheet ─────────────────────────────────────────
  Future<void> _openCreateSheet(bool isAr) async {
    HapticFeedback.mediumImpact();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CreateCommunitySheet(isAr: isAr),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final theme = Theme.of(context);
    final t = context.tokens;
    final softFill = theme.colorScheme.onSurface.withValues(alpha: 0.045);
    final communitiesAsync = ref.watch(allCommunitiesStreamProvider);
    final myUid = ref.watch(supabaseUserStreamProvider).value?.id;
    final joinedIds =
        ref.watch(joinedCommunityIdsProvider).value ?? const <String>{};
    final communityFeedAsync = ref.watch(publicFeedProvider);

    return communitiesAsync.when(
      loading: () => Center(
        child: CircularProgressIndicator(
          color: t.brandPrimary,
          strokeWidth: 2.5,
        ),
      ),
      error: (e, _) => _ErrorState(
        isAr: isAr,
        onRetry: () {
          ref.invalidate(allCommunitiesStreamProvider);
          ref.invalidate(joinedCommunityIdsProvider);
        },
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
        final visibleCommunities = _showMyCommunitiesOnly ? joined : filtered;

        return ListView(
          padding: const EdgeInsets.fromLTRB(_kPad, 20, _kPad, 100),
          physics: const BouncingScrollPhysics(),
          children: [
            // ── Header row ──────────────────────────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAr ? 'المجتمعات' : 'Communities',
                        style: GoogleFonts.tajawal(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: t.textPrimary,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isAr
                            ? 'انضم إلى مجتمعات وشارك في البلاغات'
                            : 'Join communities and engage in reports',
                        style: GoogleFonts.cairo(
                          fontSize: 12.5,
                          color: t.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                _CreateButton(isAr: isAr, onTap: () => _openCreateSheet(isAr)),
              ],
            ),
            const SizedBox(height: 18),

            // ── Soft search bar ─────────────────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
              decoration: BoxDecoration(
                color: softFill,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.search,
                    color: _searchQuery.isNotEmpty
                        ? t.brandPrimary
                        : t.textMuted,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (v) => setState(() => _searchQuery = v),
                      style: GoogleFonts.cairo(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: t.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: isAr
                            ? 'ابحث عن مجتمع...'
                            : 'Search communities...',
                        hintStyle: GoogleFonts.cairo(
                          fontSize: 13,
                          color: t.textMuted.withValues(alpha: 0.8),
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 13,
                        ),
                      ),
                    ),
                  ),
                  if (_searchQuery.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                      child: Icon(
                        Icons.close_rounded,
                        color: t.textMuted,
                        size: 18,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: GestureDetector(
                onTap: (joined.isEmpty && !_showMyCommunitiesOnly)
                    ? null
                    : () => setState(
                        () => _showMyCommunitiesOnly = !_showMyCommunitiesOnly,
                      ),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: _showMyCommunitiesOnly
                        ? t.brandPrimary
                        : t.brandPrimary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.groups_rounded,
                        size: 17,
                        color: _showMyCommunitiesOnly
                            ? t.textOnBrand
                            : t.brandPrimary,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        isAr ? 'مجتمعاتي' : 'My Communities',
                        style: GoogleFonts.tajawal(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: _showMyCommunitiesOnly
                              ? t.textOnBrand
                              : t.brandPrimary,
                        ),
                      ),
                      if (joined.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Text(
                          '${joined.length}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: _showMyCommunitiesOnly
                                ? t.textOnBrand
                                : t.brandPrimary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ── Joined strip ────────────────────────────────────────────
            if (!_showMyCommunitiesOnly &&
                joined.isNotEmpty &&
                query.isEmpty) ...[
              _SectionHeader(
                title: isAr ? 'مجتمعاتي' : 'My Communities',
                count: joined.length,
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 96,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: joined.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, i) =>
                      _JoinedChip(community: joined[i], isAr: isAr),
                ),
              ),
              const SizedBox(height: 22),
              _SectionHeader(
                title: isAr ? 'جميع المجتمعات' : 'All Communities',
                count: all.length,
              ),
              const SizedBox(height: 10),
            ],

            // ── Communities list / empty state ──────────────────────────
            if (visibleCommunities.isEmpty)
              _EmptyState(noneAtAll: all.isEmpty, isAr: isAr)
            else
              ...visibleCommunities.map(
                (c) => _CommunityCard(
                  key: ValueKey(c.id),
                  community: c,
                  joined:
                      joinedIds.contains(c.id) ||
                      (myUid != null && c.isAdmin(myUid)),
                ),
              ),
            const SizedBox(height: 20),
            Divider(height: 1, thickness: 1, color: t.borderSubtle),
            const SizedBox(height: 18),
            _SectionHeader(
              title: isAr ? 'بلاغات المجتمعات' : 'Community Reports',
              count: communityFeedAsync.value
                      ?.where((post) => post.audience == PostAudience.community)
                      .length ??
                  0,
            ),
            const SizedBox(height: 10),
            communityFeedAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(strokeWidth: 2.2),
                ),
              ),
              error: (_, _) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isAr
                          ? 'تعذر تحميل بلاغات المجتمعات.'
                          : 'Couldn\'t load community reports.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: t.textMuted),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => ref.invalidate(publicFeedProvider),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
                    ),
                  ],
                ),
              ),
              data: (posts) {
                final communityPosts = posts
                    .where((post) => post.audience == PostAudience.community)
                    .toList();
                if (communityPosts.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Text(
                      isAr
                          ? 'لا توجد بلاغات منشورة في مجتمعاتك حاليًا.'
                          : 'No community reports have been posted yet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: t.textMuted),
                    ),
                  );
                }
                return Column(
                  children: communityPosts
                      .map(
                        (post) => PostCard(
                          post: post,
                          heroTagPrefix: 'communities-feed',
                        ),
                      )
                      .toList(),
                );
              },
            ),
          ],
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

class _CreateButton extends StatelessWidget {
  const _CreateButton({required this.isAr, required this.onTap});

  final bool isAr;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: t.brandGradient,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, color: t.brandOnPrimary, size: 18),
            const SizedBox(width: 5),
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
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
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
            color: t.brandPrimary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '$count',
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
}

class _JoinedChip extends StatelessWidget {
  const _JoinedChip({required this.community, required this.isAr});

  final Community community;
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => CommunityDetailPage(communityId: community.id),
          ),
        );
      },
      child: Container(
        width: 148,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: t.brandGradient,
          borderRadius: BorderRadius.circular(16),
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
            Flexible(
              child: Text(
                community.name,
                style: GoogleFonts.tajawal(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: t.textOnBrand,
                  height: 1.25,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.noneAtAll, required this.isAr});

  final bool noneAtAll;
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final softFill = Theme.of(
      context,
    ).colorScheme.onSurface.withValues(alpha: 0.045);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
      decoration: BoxDecoration(
        color: softFill,
        borderRadius: BorderRadius.circular(_kCardRadius),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: t.brandPrimary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              noneAtAll ? Icons.groups_outlined : Icons.search_off_rounded,
              size: 36,
              color: t.brandPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            noneAtAll
                ? (isAr ? 'لا توجد مجتمعات بعد' : 'No communities yet')
                : (isAr ? 'لا توجد نتائج' : 'No results found'),
            style: GoogleFonts.tajawal(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: t.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            noneAtAll
                ? (isAr
                      ? 'أنشئ أول مجتمع وادعُ الآخرين.'
                      : 'Create the first community and invite others.')
                : (isAr
                      ? 'جرّب كلمة أخرى أو أنشئ مجتمعك.'
                      : 'Try a different keyword or create one.'),
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(
              fontSize: 13,
              color: t.textMuted,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.isAr, required this.onRetry});

  final bool isAr;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 48, color: t.textMuted),
            const SizedBox(height: 12),
            Text(
              isAr ? 'تعذر تحميل المجتمعات.' : "Couldn't load communities.",
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(fontSize: 15, color: t.textMuted),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateCommunitySheet extends ConsumerStatefulWidget {
  const _CreateCommunitySheet({required this.isAr});

  final bool isAr;

  @override
  ConsumerState<_CreateCommunitySheet> createState() =>
      _CreateCommunitySheetState();
}

class _CreateCommunitySheetState extends ConsumerState<_CreateCommunitySheet> {
  static const int _maxNameLength = 80;
  static const int _maxDescLength = 1000;

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _picker = ImagePicker();
  File? _coverImage;
  String? _errorText;

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickCoverImage() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (!mounted) return;
      if (picked != null) {
        setState(() {
          _coverImage = File(picked.path);
          _errorText = null;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorText = widget.isAr
            ? 'تعذر اختيار الصورة. حاول مرة أخرى.'
            : "Couldn't select the image. Please try again.";
      });
    }
  }

  Future<void> _submit() async {
    if (ref.read(createCommunityControllerProvider).isLoading) return;
    setState(() => _errorText = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final name = _nameController.text.trim();
    final desc = _descController.text.trim();
    final success = await ref
        .read(createCommunityControllerProvider.notifier)
        .submit(name: name, description: desc, coverImage: _coverImage);

    if (!mounted) return;
    if (success) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _errorText = widget.isAr
            ? 'تعذر إنشاء المجتمع. حاول مرة أخرى.'
            : "Couldn't create the community. Please try again.";
      });
    }
  }

  @override
  Widget build(BuildContext sheetCtx) {
    final isAr = widget.isAr;
    final t = sheetCtx.tokens;
    final isSubmitting = ref.watch(createCommunityControllerProvider).isLoading;

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Container(
        decoration: BoxDecoration(
          color: t.surfaceBase,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
          left: _kPad,
          right: _kPad,
          top: 20,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Handle bar
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: t.borderSubtle,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),

                Text(
                  isAr ? 'إنشاء مجتمع جديد' : 'Create New Community',
                  style: GoogleFonts.tajawal(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: t.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isAr
                      ? 'أنشئ مجتمعك المحلي وادعُ الآخرين للمشاركة.'
                      : 'Create your local community and invite others.',
                  style: GoogleFonts.cairo(fontSize: 13, color: t.textMuted),
                ),
                const SizedBox(height: 20),

                // Cover image picker
                GestureDetector(
                  onTap: isSubmitting ? null : _pickCoverImage,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 130,
                    decoration: BoxDecoration(
                      color: Theme.of(
                        sheetCtx,
                      ).colorScheme.onSurface.withValues(alpha: 0.045),
                      borderRadius: BorderRadius.circular(_kRadius),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _coverImage == null
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                CupertinoIcons.photo_camera,
                                color: t.brandPrimary,
                                size: 30,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                isAr
                                    ? 'اضغط لإضافة صورة'
                                    : 'Tap to add an image',
                                style: GoogleFonts.cairo(
                                  color: t.textMuted,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          )
                        : Image.file(
                            _coverImage!,
                            width: double.infinity,
                            height: 130,
                            fit: BoxFit.cover,
                          ),
                  ),
                ),
                const SizedBox(height: 16),

                AppTextField(
                  label: isAr ? 'اسم المجتمع' : 'Community name',
                  controller: _nameController,
                  prefixIcon: Icons.group_outlined,
                  enabled: !isSubmitting,
                  helperText:
                      '${_nameController.text.trim().length}/$_maxNameLength',
                  onChanged: (_) => setState(() {}),
                  validator: (value) {
                    final clean = value?.trim() ?? '';
                    if (clean.isEmpty) {
                      return isAr
                          ? 'يرجى إدخال اسم المجتمع.'
                          : 'Please enter a community name.';
                    }
                    if (clean.length > _maxNameLength) {
                      return isAr
                          ? 'الحد الأقصى لاسم المجتمع $_maxNameLength حرفًا.'
                          : 'Community name must be at most $_maxNameLength characters.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: isAr ? 'وصف مختصر' : 'Short description',
                  controller: _descController,
                  prefixIcon: Icons.description_outlined,
                  maxLines: 2,
                  enabled: !isSubmitting,
                  helperText:
                      '${_descController.text.trim().length}/$_maxDescLength',
                  onChanged: (_) => setState(() {}),
                  validator: (value) {
                    final clean = value?.trim() ?? '';
                    if (clean.length > _maxDescLength) {
                      return isAr
                          ? 'الحد الأقصى للوصف $_maxDescLength حرفًا.'
                          : 'Description must be at most $_maxDescLength characters.';
                    }
                    return null;
                  },
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _errorText!,
                    style: GoogleFonts.cairo(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: t.danger,
                    ),
                  ),
                ],
                const SizedBox(height: 20),

                AppButton(
                  label: isAr ? 'إنشاء المجتمع' : 'Create Community',
                  icon: Icons.groups_rounded,
                  isLoading: isSubmitting,
                  onPressed: isSubmitting ? null : _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Community card
// ─────────────────────────────────────────────────────────────────────────────

class _CommunityCard extends ConsumerStatefulWidget {
  const _CommunityCard({
    required this.community,
    required this.joined,
    super.key,
  });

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
    final theme = Theme.of(context);
    final softFill = theme.colorScheme.onSurface.withValues(alpha: 0.045);
    final isAr = ref.watch(isArabicProvider);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: t.surfaceCard,
        borderRadius: BorderRadius.circular(_kCardRadius),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // ── Card header ──────────────────────────────────────────────
          InkWell(
            borderRadius: BorderRadius.vertical(
              top: const Radius.circular(_kCardRadius),
              bottom: _expanded
                  ? Radius.zero
                  : const Radius.circular(_kCardRadius),
            ),
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _expanded = !_expanded);
            },
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  // Avatar
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: t.brandGradient,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: c.hasImage
                        ? Image.network(
                            c.imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Icon(
                              Icons.groups_rounded,
                              color: t.brandOnPrimary,
                            ),
                          )
                        : Icon(
                            Icons.groups_rounded,
                            color: t.brandOnPrimary,
                            size: 24,
                          ),
                  ),
                  const SizedBox(width: 12),

                  // Name + member count
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.name,
                          style: GoogleFonts.tajawal(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: t.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              CupertinoIcons.person_2_fill,
                              size: 12,
                              color: t.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              context.l10n.membersCount(c.memberCount),
                              style: GoogleFonts.cairo(
                                fontSize: 11.5,
                                color: t.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 10),

                  // Action button + expand icon
                  Column(
                    children: [
                      _ActionButton(community: c, joined: widget.joined),
                      const SizedBox(height: 6),
                      Icon(
                        _expanded
                            ? CupertinoIcons.chevron_up
                            : CupertinoIcons.chevron_down,
                        color: t.textMuted,
                        size: 14,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── Expanded detail ──────────────────────────────────────────
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            child: _expanded
                ? Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: softFill,
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(_kCardRadius),
                      ),
                    ),
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.description.isEmpty
                              ? (isAr ? 'لا يوجد وصف' : 'No description')
                              : c.description,
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            color: t.textSecondary,
                            height: 1.55,
                          ),
                        ),
                        _ExpandedAdminBadges(community: c),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _ExpandedAdminBadges extends ConsumerWidget {
  const _ExpandedAdminBadges({required this.community});

  final Community community;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final membersAsync = ref.watch(communityMembersProvider(community.id));
    return membersAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (members) {
        final admins = members.where((m) => community.isAdmin(m.uid)).toList();
        if (admins.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: admins.map((a) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: t.brandPrimary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      size: 11,
                      color: t.brandPrimary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      a.displayName,
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: t.brandPrimary,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Action button (Join / Enter)
// ─────────────────────────────────────────────────────────────────────────────

class _ActionButton extends ConsumerWidget {
  const _ActionButton({required this.community, required this.joined});

  final Community community;
  final bool joined;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final isAr = ref.watch(isArabicProvider);
    final isBusy = ref.watch(joinLeaveControllerProvider).isLoading;
    final isThisJoining =
        !joined &&
        isBusy &&
        ref.read(joinLeaveControllerProvider.notifier).isPending(community.id);
    final disabled = !joined && isBusy;

    return GestureDetector(
      onTap: disabled
          ? null
          : () async {
              HapticFeedback.selectionClick();
              if (joined) {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        CommunityDetailPage(communityId: community.id),
                  ),
                );
              } else {
                final messenger = ScaffoldMessenger.of(context);
                final success = await ref
                    .read(joinLeaveControllerProvider.notifier)
                    .toggle(communityId: community.id, currentlyJoined: false);
                if (!success && context.mounted) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        isAr
                            ? 'تعذر الانضمام إلى المجتمع. حاول مرة أخرى.'
                            : "Couldn't join the community. Please try again.",
                      ),
                    ),
                  );
                }
              }
            },
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: disabled && !isThisJoining ? 0.55 : 1.0,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: joined
                ? t.brandPrimary.withValues(alpha: 0.1)
                : t.brandPrimary,
            borderRadius: BorderRadius.circular(20),
          ),
          child: isThisJoining
              ? SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: t.textOnBrand,
                  ),
                )
              : Text(
                  joined
                      ? (isAr ? 'دخول' : 'Enter')
                      : (isAr ? 'انضمام' : 'Join'),
                  style: GoogleFonts.tajawal(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: joined ? t.brandPrimary : t.textOnBrand,
                  ),
                ),
        ),
      ),
    );
  }
}
