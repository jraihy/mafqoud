import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/models/chat_conversation.dart';
import 'package:mafqud/core/presentation/widgets/app_wave_background.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/core/utils/text_direction_utils.dart';
import 'package:mafqud/core/utils/time_ago.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/chat/application/chat_providers.dart';
import 'package:mafqud/features/chat/presentation/pages/private_chat_page.dart';
import 'package:mafqud/features/profile/application/profile_providers.dart';

class ConversationsListPage extends ConsumerStatefulWidget {
  const ConversationsListPage({super.key});

  @override
  ConsumerState<ConversationsListPage> createState() =>
      _ConversationsListPageState();
}

class _ConversationsListPageState extends ConsumerState<ConversationsListPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _filterIndex = 0; // 0 = All, 1 = With messages

  static const List<Color> _avatarPalette = [
    Color(0xFF2563EB),
    Color(0xFF0D9488),
    Color(0xFF7C3AED),
    Color(0xFFDB2777),
    Color(0xFFEA580C),
    Color(0xFF0284C7),
    Color(0xFF059669),
    Color(0xFF4F46E5),
  ];

  Color _avatarAccentFor(String uid) {
    if (uid.isEmpty) return _avatarPalette.first;
    final hash = uid.codeUnits.fold<int>(0, (acc, code) => acc * 31 + code);
    return _avatarPalette[hash.abs() % _avatarPalette.length];
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final t = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final myUid = ref.watch(supabaseUserStreamProvider).value?.id ?? '';
    final conversationsAsync = ref.watch(userConversationsProvider);

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: AppWaveBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            toolbarHeight: 64,
            backgroundColor: Colors.transparent,
            foregroundColor: t.textPrimary,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: true,
            leading: Padding(
              padding: const EdgeInsetsDirectional.only(start: 8),
              child: IconButton(
                tooltip: isAr ? 'العودة إلى الصفحة الرئيسية' : 'Back to home',
                onPressed: () => Navigator.of(context).maybePop(),
                style: IconButton.styleFrom(
                  backgroundColor: isDark
                      ? const Color(0xFF0F1D3A).withValues(alpha: 0.72)
                      : Colors.white.withValues(alpha: 0.82),
                ),
                icon: Icon(
                  isAr ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
                  color: t.textPrimary,
                  size: 20,
                ),
              ),
            ),
            title: Text(
              isAr ? 'الرسائل الخاصة' : 'Private Messages',
              style: GoogleFonts.tajawal(
                fontWeight: FontWeight.w800,
                fontSize: 20,
                color: t.textPrimary,
              ),
            ),
          ),
          body: Padding(
            padding: EdgeInsets.only(
              top: MediaQuery.paddingOf(context).top + 68,
            ),
            child: conversationsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.cloud_off_rounded,
                        size: 44,
                        color: t.danger.withValues(alpha: 0.85),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        isAr
                            ? 'تعذر تحميل المحادثات.'
                            : "Couldn't load conversations.",
                        textAlign: TextAlign.center,
                        style: GoogleFonts.tajawal(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: t.danger,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: () =>
                            ref.invalidate(userConversationsProvider),
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text(
                          isAr ? 'إعادة المحاولة' : 'Try again',
                          style: GoogleFonts.tajawal(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              data: (conversations) {
                if (conversations.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: t.brandPrimary.withValues(alpha: 0.12),
                            ),
                            child: Icon(
                              Icons.forum_outlined,
                              size: 34,
                              color: t.brandPrimary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            isAr
                                ? 'لا توجد محادثات خاصة بعد'
                                : 'No private messages yet',
                            style: GoogleFonts.tajawal(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: t.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isAr
                                ? 'عند مراسلة ناشر بلاغ، ستظهر المحادثات الخاصة هنا.'
                                : 'When you message a post author, conversations will appear here.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.tajawal(
                              fontSize: 13.5,
                              color: t.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final withMessagesCount = conversations
                    .where((c) => c.lastMessageText.trim().isNotEmpty)
                    .length;

                final query = _searchQuery.trim().toLowerCase();
                final filtered = conversations.where((conv) {
                  if (_filterIndex == 1 &&
                      conv.lastMessageText.trim().isEmpty) {
                    return false;
                  }
                  if (query.isEmpty) return true;
                  final otherUid = conv.getOtherUid(myUid);
                  final otherProfile = ref
                      .read(userProfileByUidProvider(otherUid))
                      .value;
                  final name = (otherProfile?.fullName ?? '').toLowerCase();
                  final lastMsg = conv.lastMessageText.toLowerCase();
                  final postTitle = (conv.postTitle ?? '').toLowerCase();
                  return name.contains(query) ||
                      lastMsg.contains(query) ||
                      postTitle.contains(query);
                }).toList();

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF0F1D3A).withValues(alpha: 0.78)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : const Color(0xFFDCE7FF),
                          ),
                          boxShadow: isDark
                              ? null
                              : [
                                  BoxShadow(
                                    color: const Color(0xFF1E3A8A)
                                        .withValues(alpha: 0.06),
                                    blurRadius: 14,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (v) => setState(() => _searchQuery = v),
                          style: GoogleFonts.tajawal(
                            fontSize: 14.5,
                            color: t.textPrimary,
                          ),
                          decoration: InputDecoration(
                            hintText: isAr
                                ? 'ابحث في المحادثات...'
                                : 'Search conversations...',
                            hintStyle: GoogleFonts.tajawal(
                              fontSize: 14,
                              color: t.textMuted,
                            ),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              size: 20,
                              color: t.textMuted,
                            ),
                            suffixIcon: _searchQuery.isEmpty
                                ? null
                                : IconButton(
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _searchQuery = '');
                                    },
                                    icon: Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                      color: t.textMuted,
                                    ),
                                  ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          _FilterPill(
                            label: isAr
                                ? 'الكل (${conversations.length})'
                                : 'All (${conversations.length})',
                            selected: _filterIndex == 0,
                            onTap: () => setState(() => _filterIndex = 0),
                          ),
                          const SizedBox(width: 8),
                          _FilterPill(
                            label: isAr
                                ? 'بها رسائل ($withMessagesCount)'
                                : 'With messages ($withMessagesCount)',
                            selected: _filterIndex == 1,
                            onTap: () => setState(() => _filterIndex = 1),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: filtered.isEmpty
                          ? Center(
                              child: Text(
                                isAr
                                    ? 'لا توجد نتائج مطابقة.'
                                    : 'No matching conversations.',
                                style: GoogleFonts.tajawal(
                                  fontSize: 14,
                                  color: t.textMuted,
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(
                                14,
                                2,
                                14,
                                24,
                              ),
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                final conv = filtered[index];
                                return _ConversationTile(
                                  conv: conv,
                                  myUid: myUid,
                                  isAr: isAr,
                                  isDark: isDark,
                                  accent: _avatarAccentFor(
                                    conv.getOtherUid(myUid),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: selected
          ? t.brandPrimary
          : (isDark
                ? const Color(0xFF0F1D3A).withValues(alpha: 0.72)
                : Colors.white.withValues(alpha: 0.9)),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? Colors.transparent
                  : (isDark
                        ? Colors.white.withValues(alpha: 0.1)
                        : const Color(0xFFDCE7FF)),
            ),
          ),
          child: Text(
            label,
            style: GoogleFonts.tajawal(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : t.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _ConversationTile extends ConsumerWidget {
  const _ConversationTile({
    required this.conv,
    required this.myUid,
    required this.isAr,
    required this.isDark,
    required this.accent,
  });

  final ChatConversation conv;
  final String myUid;
  final bool isAr;
  final bool isDark;
  final Color accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final otherUid = conv.getOtherUid(myUid);
    final otherProfile = ref.watch(userProfileByUidProvider(otherUid)).value;
    final rawName = otherProfile?.fullName.trim() ?? '';
    final displayName = rawName.isNotEmpty
        ? rawName
        : (isAr ? 'عضو في التطبيق' : 'Member');
    final photoUrl = otherProfile?.photoUrl?.trim() ?? '';
    final hasMessage = conv.lastMessageText.trim().isNotEmpty;
    final preview = hasMessage
        ? conv.lastMessageText.trim()
        : (isAr ? 'بدأت محادثة جديدة' : 'Started conversation...');
    final initial = rawName.isNotEmpty
        ? rawName.characters.first.toUpperCase()
        : '';

    return Material(
      color: isDark
          ? const Color(0xFF0E1B33).withValues(alpha: 0.84)
          : Colors.white.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => PrivateChatPage(conversation: conv),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.06)
                  : const Color(0xFFE3ECFF),
            ),
            boxShadow: isDark
                ? null
                : [
                    BoxShadow(
                      color: const Color(0xFF1E3A8A).withValues(alpha: 0.045),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 25,
                backgroundColor: accent.withValues(alpha: isDark ? 0.24 : 0.14),
                backgroundImage: photoUrl.isNotEmpty
                    ? NetworkImage(photoUrl)
                    : null,
                child: photoUrl.isNotEmpty
                    ? null
                    : (initial.isNotEmpty
                          ? Text(
                              initial,
                              style: GoogleFonts.tajawal(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: accent,
                              ),
                            )
                          : Icon(
                              Icons.person_rounded,
                              size: 24,
                              color: accent,
                            )),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textDirection: detectTextDirection(
                              displayName,
                              fallbackIsArabic: isAr,
                            ),
                            style: GoogleFonts.tajawal(
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                              color: t.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          timeAgoLabel(conv.lastMessageTime, isArabic: isAr),
                          style: GoogleFonts.tajawal(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: hasMessage ? t.brandPrimary : t.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (hasMessage) ...[
                          Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 13.5,
                            color: t.textMuted.withValues(alpha: 0.8),
                          ),
                          const SizedBox(width: 5),
                        ],
                        Expanded(
                          child: Text(
                            preview,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textDirection: detectTextDirection(
                              preview,
                              fallbackIsArabic: isAr,
                            ),
                            textAlign: TextAlign.start,
                            style: GoogleFonts.tajawal(
                              fontSize: 13.5,
                              fontWeight: hasMessage
                                  ? FontWeight.w500
                                  : FontWeight.w400,
                              fontStyle: hasMessage
                                  ? FontStyle.normal
                                  : FontStyle.italic,
                              color: t.textMuted,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          isAr
                              ? Icons.chevron_left_rounded
                              : Icons.chevron_right_rounded,
                          size: 18,
                          color: t.textMuted.withValues(alpha: 0.55),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
