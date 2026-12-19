import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/core/utils/time_ago.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/chat/application/chat_providers.dart';
import 'package:mafqud/features/chat/presentation/pages/private_chat_page.dart';
import 'package:mafqud/features/posts/presentation/widgets/post_author_avatar.dart';
import 'package:mafqud/features/profile/application/profile_providers.dart';

class ConversationsListPage extends ConsumerWidget {
  const ConversationsListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(isArabicProvider);
    final t = context.tokens;
    final myUid = ref.watch(supabaseUserStreamProvider).value?.id ?? '';
    final conversationsAsync = ref.watch(userConversationsProvider);

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 68,
          backgroundColor: t.brandPrimary,
          foregroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          leading: IconButton(
            tooltip: isAr ? 'العودة إلى الصفحة الرئيسية' : 'Back to home',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: Icon(
              isAr ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
              color: Colors.white,
            ),
          ),
          title: Text(
            isAr ? 'الرسائل الخاصة' : 'Private Messages',
            style: GoogleFonts.tajawal(
              fontWeight: FontWeight.w900,
              fontSize: 20,
              color: Colors.white,
            ),
          ),
        ),
        body: conversationsAsync.when(
          loading: () =>
              const Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
          error: (e, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isAr ? 'تعذر تحميل المحادثات.' : "Couldn't load conversations.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: t.danger),
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: () => ref.invalidate(userConversationsProvider),
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(isAr ? 'إعادة المحاولة' : 'Try again'),
                ),
              ],
            ),
          ),
          data: (conversations) {
            if (conversations.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.forum_outlined, size: 48, color: t.textMuted),
                      const SizedBox(height: 12),
                      Text(
                        isAr
                            ? 'لا توجد محادثات خاصة بعد'
                            : 'No private messages yet',
                        style: GoogleFonts.cairo(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: t.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isAr
                            ? 'عند مراسلة ناشر بلاغ، ستظهر المحادثات الخاصة هنا.'
                            : 'When you message a post author, conversations will appear here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12.5, color: t.textMuted),
                      ),
                    ],
                  ),
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              itemCount: conversations.length,
              separatorBuilder: (_, _) => Divider(color: t.borderSubtle),
              itemBuilder: (context, index) {
                final conv = conversations[index];
                final otherUid = conv.getOtherUid(myUid);
                final otherProfile =
                    ref.watch(userProfileByUidProvider(otherUid)).value;
                final displayName = (otherProfile?.fullName != null &&
                        otherProfile!.fullName.trim().isNotEmpty)
                    ? otherProfile.fullName
                    : (isAr ? 'عضو في التطبيق' : 'Member');

                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: PostAuthorAvatar(
                    photoUrl: otherProfile?.photoUrl,
                    ownerUid: otherUid,
                    tokens: t,
                    radius: 20,
                  ),
                  title: Text(
                    displayName,
                    style: GoogleFonts.tajawal(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    conv.lastMessageText.isNotEmpty
                        ? conv.lastMessageText
                        : (isAr
                              ? 'بدء المحادثة...'
                              : 'Started conversation...'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: t.textMuted),
                  ),
                  trailing: Text(
                    timeAgoLabel(conv.lastMessageTime, isArabic: isAr),
                    style: TextStyle(fontSize: 10, color: t.textMuted),
                  ),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PrivateChatPage(conversation: conv),
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}
