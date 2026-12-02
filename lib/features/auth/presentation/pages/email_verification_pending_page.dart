import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/services/auth_session.dart';
import 'package:mafqud/core/theme/app_dimens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/shared/widgets/animated_blob_backdrop.dart';
import 'package:mafqud/shared/widgets/app_button.dart';

class EmailVerificationPendingPage extends ConsumerStatefulWidget {
  const EmailVerificationPendingPage({this.email, super.key});

  final String? email;

  @override
  ConsumerState<EmailVerificationPendingPage> createState() =>
      _EmailVerificationPendingPageState();
}

class _EmailVerificationPendingPageState
    extends ConsumerState<EmailVerificationPendingPage> {
  bool _isChecking = false;
  int _resendCooldown = 0;
  String _currentEmail = '';

  @override
  void initState() {
    super.initState();
    _currentEmail = widget.email?.trim() ?? '';
  }

  Future<void> _checkNow(bool isAr) async {
    HapticFeedback.selectionClick();
    setState(() => _isChecking = true);
    final verified = await AuthSession.instance.refreshEmailVerified();
    if (!mounted) return;
    setState(() => _isChecking = false);
    if (!verified) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'لسه ماتحققتش من بريدك. افتح الرابط في الإيميل الأول.'
                : 'Not verified yet — open the link in the email first.',
          ),
        ),
      );
    }
    // If verified, AuthSession.notifyListeners() already fired and
    // main.dart's routing swaps to Home automatically.
  }

  Future<void> _resend(bool isAr) async {
    if (_resendCooldown > 0) return;
    HapticFeedback.mediumImpact();
    final success = await ref
        .read(emailVerificationControllerProvider.notifier)
        .resend(email: widget.email);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? (isAr ? 'تم إرسال رابط جديد.' : 'A new link has been sent.')
              : (isAr
                    ? 'تعذر الإرسال، حاول لاحقًا.'
                    : 'Couldn\'t send it — try again shortly.'),
        ),
      ),
    );
    if (success) {
      setState(() => _resendCooldown = 30);
      Future.doWhile(() async {
        await Future.delayed(const Duration(seconds: 1));
        if (!mounted) return false;
        setState(() => _resendCooldown -= 1);
        return _resendCooldown > 0;
      });
    }
  }

  Future<void> _editEmail(bool isAr) async {
    final emailController = TextEditingController();
    final updated = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(isAr ? 'تعديل البريد الإلكتروني' : 'Edit Email Address'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isAr
                    ? 'أدخل بريدك الإلكتروني الصحيح لتصلك رسالة التأكيد عليه.'
                    : 'Enter your correct email address to receive the verification link.',
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: isAr ? 'البريد الإلكتروني الجديد' : 'New Email',
                  prefixIcon: const Icon(Icons.email_outlined),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(isAr ? 'إلغاء' : 'Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final newEmail = emailController.text.trim();
                if (newEmail.isEmpty || !newEmail.contains('@')) return;
                try {
                  await ref.read(authRepositoryProvider).updateEmail(newEmail);
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (_) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(
                        content: Text(
                          isAr
                              ? 'تعذر تعديل البريد. تأكد من صحته.'
                              : 'Failed to update email.',
                        ),
                      ),
                    );
                  }
                }
              },
              child: Text(isAr ? 'حفظ وإرسال' : 'Save & Send'),
            ),
          ],
        );
      },
    );

    if (updated == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تم تعديل البريد وإرسال رابط التأكيد الجديد.'
                : 'Email updated and new verification link sent.',
          ),
          backgroundColor: context.tokens.success,
        ),
      );
      setState(() {});
    }
  }

  Future<void> _confirmLogout(bool isAr) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAr ? 'تسجيل الخروج' : 'Log out'),
        content: Text(
          isAr
              ? 'هل أنت متأكد أنك تريد تسجيل الخروج والعودة لشاشة الدخول؟'
              : 'Are you sure you want to log out and return to sign in?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isAr ? 'تسجيل الخروج' : 'Log out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await AuthSession.instance.logout();
    if (!mounted) return;
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final t = context.tokens;
    final email = _currentEmail.isNotEmpty
        ? _currentEmail
        : (AuthSession.instance.currentUid != null
              ? (ref.watch(currentUserProfileProvider).value?.email ?? '')
              : '');

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        body: Stack(
          children: [
            const Positioned.fill(child: AnimatedBlobBackdrop()),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        gradient: t.brandGradient,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: t.brandPrimary.withValues(alpha: 0.3),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.mark_email_unread_rounded,
                        color: t.brandOnPrimary,
                        size: 44,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    Text(
                      isAr ? 'تحقق من بريدك الإلكتروني' : 'Verify your email',
                      style: GoogleFonts.tajawal(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: t.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      isAr
                          ? 'أرسلنا رابط تأكيد إلى${email.isNotEmpty ? ' $email' : ' بريدك الإلكتروني'}. افتحه ثم ارجع هنا واضغط "تحققت".'
                          : 'We sent a confirmation link to${email.isNotEmpty ? ' $email' : ' your email'}. Open it, then come back and tap "I\'ve verified".',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.6,
                        color: t.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxxl),
                    AppButton(
                      label: isAr ? 'تحققت من البريد ✓' : 'I\'ve verified ✓',
                      icon: Icons.check_circle_outline_rounded,
                      isLoading: _isChecking,
                      onPressed: () => _checkNow(isAr),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (AuthSession.instance.currentUid != null)
                          TextButton.icon(
                            onPressed: () => _editEmail(isAr),
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            label: Text(isAr ? 'تعديل البريد' : 'Edit email'),
                          ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: _resendCooldown > 0
                              ? null
                              : () => _resend(isAr),
                          child: Text(
                            _resendCooldown > 0
                                ? (isAr
                                      ? 'إعادة الإرسال بعد $_resendCooldown ث'
                                      : 'Resend in ${_resendCooldown}s')
                                : (isAr ? 'إعادة إرسال الرابط' : 'Resend link'),
                          ),
                        ),
                      ],
                    ),
                    TextButton(
                      onPressed: () => _confirmLogout(isAr),
                      child: Text(
                        isAr ? 'تسجيل الخروج' : 'Log out',
                        style: TextStyle(color: t.textMuted),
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
