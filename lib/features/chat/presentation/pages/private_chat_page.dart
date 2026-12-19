import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/models/chat_conversation.dart';
import 'package:mafqud/core/models/chat_message.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/core/utils/time_ago.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/chat/application/chat_providers.dart';

class PrivateChatPage extends ConsumerStatefulWidget {
  const PrivateChatPage({
    super.key,
    required this.conversation,
  });

  final ChatConversation conversation;

  @override
  ConsumerState<PrivateChatPage> createState() => _PrivateChatPageState();
}

class _PrivateChatPageState extends ConsumerState<PrivateChatPage> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    _messageController.clear();
    HapticFeedback.lightImpact();

    await ref.read(chatControllerProvider.notifier).sendMessage(
          conversationId: widget.conversation.id,
          text: text,
        );

    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 80,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final t = context.tokens;
    final myUid = ref.watch(supabaseUserStreamProvider).value?.id ?? '';
    final messagesAsync = ref.watch(conversationMessagesProvider(widget.conversation.id));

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
          automaticallyImplyLeading: false,
          leading: IconButton(
            tooltip: isAr ? 'رجوع' : 'Back',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: Icon(
              isAr ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
              color: Colors.white,
            ),
          ),
          title: Text(
            isAr ? 'الرسائل الخاصة' : 'Private Messages',
            style: GoogleFonts.tajawal(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ),        body: Column(
          children: [
            Expanded(
              child: messagesAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
                error: (e, _) => Center(
                  child: Text(
                    isAr ? 'تعذر تحميل الرسائل.' : 'Couldn\'t load messages.',
                    style: TextStyle(color: t.danger),
                  ),
                ),
                data: (messages) {
                  if (messages.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: t.brandPrimary.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.lock_outline_rounded,
                                color: t.brandPrimary,
                                size: 28,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              isAr ? 'محادثة آمنة وخاصة' : 'Encrypted Private Chat',
                              style: GoogleFonts.cairo(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: t.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              isAr
                                  ? 'ابتدئ المحادثة للتحقق من ملكية الغرض أو استيضاح التفاصيل بشكل خاص.'
                                  : 'Start the chat to privately verify item ownership or ask details.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12.5, color: t.textMuted),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      final isMe = msg.isSentByMe(myUid);
                      return _ChatBubble(
                        message: msg,
                        isMe: isMe,
                        isAr: isAr,
                        t: t,
                      );
                    },
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              decoration: BoxDecoration(
                color: t.surfaceCard,
                border: Border(top: BorderSide(color: t.borderSubtle)),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(),
                        style: GoogleFonts.tajawal(fontSize: 14),
                        decoration: InputDecoration(
                          hintText: isAr ? 'اكتب رسالة خاصة...' : 'Type a private message...',
                          filled: true,
                          fillColor: t.surfaceElevated,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _sendMessage,
                      icon: const Icon(Icons.send_rounded, size: 18),
                      style: IconButton.styleFrom(
                        backgroundColor: t.brandPrimary,
                        foregroundColor: t.brandOnPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({
    required this.message,
    required this.isMe,
    required this.isAr,
    required this.t,
  });

  final ChatMessage message;
  final bool isMe;
  final bool isAr;
  final AppColorTokens t;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.75,
        ),
        decoration: BoxDecoration(
          color: isMe ? t.brandPrimary : t.surfaceElevated,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isMe ? 16 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 16),
          ),
        ),
        child: Column(
          crossAxisAlignment:
              isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              message.text,
              style: GoogleFonts.tajawal(
                fontSize: 13.5,
                color: isMe ? t.brandOnPrimary : t.textPrimary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              timeAgoLabel(message.createdAt, isArabic: isAr),
              style: TextStyle(
                fontSize: 9.5,
                color: isMe
                    ? t.brandOnPrimary.withValues(alpha: 0.7)
                    : t.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
