import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/services/auth_session.dart';
import 'package:mafqud/core/theme/app_dimens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/auth/domain/auth_failure.dart';
import 'package:mafqud/shared/widgets/animated_blob_backdrop.dart';
import 'package:mafqud/shared/widgets/app_button.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show OtpType;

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
  bool _isResending = false;
  int _resendCooldown = 0;
  Timer? _cooldownTimer;
  String _currentEmail = '';
  bool _emailWasEdited = false;

  @override
  void initState() {
    super.initState();
    _currentEmail = widget.email?.trim() ?? '';
    AuthSession.instance.addListener(_onAuthSessionChanged);
  }

  @override
  void dispose() {
    AuthSession.instance.removeListener(_onAuthSessionChanged);
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _onAuthSessionChanged() {
    if (!mounted) return;
    final auth = AuthSession.instance;
    if (auth.isLoggedIn && auth.emailVerified) {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
      return;
    }
    setState(() {});
  }

  Future<void> _checkNow(bool isAr) async {
    if (_isChecking) return;
    HapticFeedback.selectionClick();
    setState(() => _isChecking = true);
    try {
      final verified = await AuthSession.instance.refreshEmailVerified();
      if (!mounted) return;
      if (verified) {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'لسه ماتحققتش من بريدك. افتح الرابط في الإيميل الأول.'
                : 'Not verified yet — open the link in the email first.',
          ),
        ),
      );
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failure.message(isAr))));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            const AuthFailure('network-request-failed').message(isAr),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isChecking = false);
      }
    }
  }

  Future<void> _resend(bool isAr) async {
    if (_resendCooldown > 0 || _isResending) return;
    HapticFeedback.mediumImpact();
    setState(() => _isResending = true);
    try {
      final success = await ref
          .read(emailVerificationControllerProvider.notifier)
          .resend(
            email: _currentEmail.isNotEmpty ? _currentEmail : null,
            type: _emailWasEdited ? OtpType.emailChange : OtpType.signup,
          );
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
        _cooldownTimer?.cancel();
        setState(() => _resendCooldown = 30);
        _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
          if (!mounted) {
            timer.cancel();
            return;
          }
          if (_resendCooldown <= 1) {
            timer.cancel();
            setState(() => _resendCooldown = 0);
          } else {
            setState(() => _resendCooldown -= 1);
          }
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isResending = false);
      }
    }
  }

  Future<void> _editEmail(bool isAr) async {
    final updatedEmail = await showDialog<String>(
      context: context,
      builder: (_) =>
          _EditEmailDialog(initialEmail: _currentEmail, isAr: isAr),
    );

    if (updatedEmail != null && updatedEmail.isNotEmpty && mounted) {
      setState(() {
        _currentEmail = updatedEmail;
        _emailWasEdited = true;
      });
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
    try {
      await AuthSession.instance.logout();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(const AuthFailure('unknown').message(isAr)),
        ),
      );
      return;
    }
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final t = context.tokens;
    final hasSession = AuthSession.instance.currentUid != null;
    final email = _currentEmail.isNotEmpty
        ? _currentEmail
        : (hasSession
              ? (ref.watch(currentUserProfileProvider).value?.email ?? '')
              : '');

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        body: Stack(
          children: [
            const Positioned.fill(child: AnimatedBlobBackdrop()),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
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
                        textAlign: TextAlign.center,
                        style: GoogleFonts.tajawal(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: t.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        hasSession
                            ? (isAr
                                  ? 'أرسلنا رابط تأكيد إلى${email.isNotEmpty ? ' $email' : ' بريدك الإلكتروني'}. افتحه ثم ارجع هنا واضغط "تحققت".'
                                  : 'We sent a confirmation link to${email.isNotEmpty ? ' $email' : ' your email'}. Open it, then come back and tap "I\'ve verified".')
                            : (isAr
                                  ? 'أرسلنا رابط تأكيد إلى${email.isNotEmpty ? ' $email' : ' بريدك الإلكتروني'}. افتحه لتفعيل حسابك، ثم ارجع لتسجيل الدخول.'
                                  : 'We sent a confirmation link to${email.isNotEmpty ? ' $email' : ' your email'}. Open it to activate your account, then return to sign in.'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.6,
                          color: t.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxxl),
                      if (hasSession)
                        AppButton(
                          label: isAr
                              ? 'تحققت من البريد ✓'
                              : 'I\'ve verified ✓',
                          icon: Icons.check_circle_outline_rounded,
                          isLoading: _isChecking,
                          onPressed: () => _checkNow(isAr),
                        )
                      else
                        AppButton(
                          label: isAr
                              ? 'العودة لتسجيل الدخول'
                              : 'Back to sign in',
                          icon: Icons.login_rounded,
                          onPressed: () => Navigator.of(
                            context,
                          ).popUntil((route) => route.isFirst),
                        ),
                      const SizedBox(height: AppSpacing.lg),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          if (hasSession)
                            TextButton.icon(
                              onPressed: () => _editEmail(isAr),
                              icon: const Icon(Icons.edit_outlined, size: 16),
                              label: Text(isAr ? 'تعديل البريد' : 'Edit email'),
                            ),
                          TextButton(
                            onPressed: (_resendCooldown > 0 || _isResending)
                                ? null
                                : () => _resend(isAr),
                            child: Text(
                              _resendCooldown > 0
                                  ? (isAr
                                        ? 'إعادة الإرسال بعد $_resendCooldown ث'
                                        : 'Resend in ${_resendCooldown}s')
                                  : (isAr
                                        ? 'إعادة إرسال الرابط'
                                        : 'Resend link'),
                            ),
                          ),
                        ],
                      ),
                      if (hasSession)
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
            ),
          ],
        ),
      ),
    );
  }
}

class _EditEmailDialog extends ConsumerStatefulWidget {
  const _EditEmailDialog({required this.initialEmail, required this.isAr});

  final String initialEmail;
  final bool isAr;

  @override
  ConsumerState<_EditEmailDialog> createState() => _EditEmailDialogState();
}

class _EditEmailDialogState extends ConsumerState<_EditEmailDialog> {
  late final TextEditingController _emailController;
  String? _errorText;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final newEmail = _emailController.text.trim();
    if (newEmail.isEmpty ||
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(newEmail)) {
      setState(
        () => _errorText = widget.isAr
            ? 'أدخل بريداً إلكترونياً صالحاً'
            : 'Enter a valid email address',
      );
      return;
    }
    setState(() {
      _errorText = null;
      _isSaving = true;
    });
    try {
      await ref.read(authRepositoryProvider).updateEmail(newEmail);
      if (!mounted) return;
      Navigator.pop(context, newEmail);
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorText = failure.message(widget.isAr);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorText = widget.isAr
            ? 'تعذر تعديل البريد. تأكد من صحته.'
            : 'Failed to update email.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.isAr;
    final t = context.tokens;

    return PopScope(
      canPop: !_isSaving,
      child: AlertDialog(
        title: Text(isAr ? 'تعديل البريد الإلكتروني' : 'Edit Email Address'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isAr
                  ? 'أدخل بريدك الإلكتروني الصحيح لتصلك رسالة التأكيد عليه.'
                  : 'Enter your correct email address to receive the verification link.',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _emailController,
              enabled: !_isSaving,
              textDirection: TextDirection.ltr,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
              decoration: InputDecoration(
                labelText: isAr ? 'البريد الإلكتروني الجديد' : 'New Email',
                prefixIcon: const Icon(Icons.email_outlined),
              ),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorText!,
                style: TextStyle(fontSize: 12, color: t.danger),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : () => Navigator.pop(context),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: _isSaving ? null : _save,
            child: _isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(isAr ? 'حفظ وإرسال' : 'Save & Send'),
          ),
        ],
      ),
    );
  }
}
