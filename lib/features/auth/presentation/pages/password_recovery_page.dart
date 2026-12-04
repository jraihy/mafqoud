import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/services/auth_session.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/auth/domain/auth_failure.dart';

class PasswordRecoveryPage extends ConsumerStatefulWidget {
  const PasswordRecoveryPage({super.key});

  @override
  ConsumerState<PasswordRecoveryPage> createState() =>
      _PasswordRecoveryPageState();
}

class _PasswordRecoveryPageState extends ConsumerState<PasswordRecoveryPage> {
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _isSaving = false;
  bool _isCancelling = false;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit(bool isArabic) async {
    if (_isSaving || _isCancelling) return;
    final password = _passwordController.text;
    if (password.length < 6 || password != _confirmController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تأكد من تطابق كلمتي المرور وأن تكون 6 أحرف على الأقل.'
                : 'Passwords must match and contain at least 6 characters.',
          ),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ref.read(authRepositoryProvider).completePasswordRecovery(password);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).popUntil((route) => route.isFirst);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            isArabic ? 'تم تغيير كلمة المرور.' : 'Password updated.',
          ),
        ),
      );
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failure.message(isArabic))));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(const AuthFailure('unknown').message(isArabic)),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _cancel() async {
    if (_isSaving || _isCancelling) return;
    setState(() => _isCancelling = true);
    try {
      await AuthSession.instance.logout();
    } catch (_) {
      // Best-effort sign-out before closing recovery flow.
    }
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = ref.watch(isArabicProvider);
    final isBusy = _isSaving || _isCancelling;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: PopScope(
        canPop: false,
        child: Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            title: Text(
              isArabic ? 'تعيين كلمة مرور جديدة' : 'Set a new password',
            ),
            actions: [
              TextButton(
                onPressed: isBusy ? null : _cancel,
                child: Text(isArabic ? 'إلغاء' : 'Cancel'),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              TextField(
                controller: _passwordController,
                enabled: !isBusy,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: isArabic ? 'كلمة المرور الجديدة' : 'New password',
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _confirmController,
                enabled: !isBusy,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: isArabic ? 'تأكيد كلمة المرور' : 'Confirm password',
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: isBusy ? null : () => _submit(isArabic),
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(isArabic ? 'حفظ كلمة المرور' : 'Save password'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
