import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/core/utils/time_ago.dart';
import 'package:mafqud/features/chat/application/chat_providers.dart';
import 'package:mafqud/features/chat/presentation/pages/private_chat_page.dart';

class ConversationsListPage extends ConsumerWidget {
  const ConversationsListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(isArabicProvider);
    final t = context.tokens;
    final conversationsAsync = ref.watch(userConversationsProvider);

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            isAr ? 'الرسائل الخاصة' : 'Private Messages',
            style: GoogleFonts.cairo(fontWeight: FontWeight.w800),
          ),
        ),
        body: conversationsAsync.when(
          loading: () =>
              const Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
          error: (e, _) => Center(
            child: Text(
              isAr ? 'تعذر تحميل المحادثات.' : 'Couldn\'t load conversations.',
              style: TextStyle(color: t.danger),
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
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: t.brandPrimary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.chat_bubble_outline_rounded,
                      color: t.brandPrimary,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    isAr ? 'محادثة خاصة حول بلاغ' : 'Private Post Message',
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
