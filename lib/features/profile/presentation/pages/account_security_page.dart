import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/theme/app_dimens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/auth/domain/auth_failure.dart';
import 'package:mafqud/shared/widgets/app_button.dart';
import 'package:mafqud/shared/widgets/app_text_field.dart';

class AccountSecurityPage extends ConsumerStatefulWidget {
  const AccountSecurityPage({super.key});

  @override
  ConsumerState<AccountSecurityPage> createState() =>
      _AccountSecurityPageState();
}

class _AccountSecurityPageState extends ConsumerState<AccountSecurityPage> {
  final _passwordFormKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isChangingPassword = false;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleChangePassword(
    bool isAr, {
    required bool hasPasswordLinked,
  }) async {
    if (_isChangingPassword) return;
    FocusScope.of(context).unfocus();
    if (!(_passwordFormKey.currentState?.validate() ?? false)) return;

    setState(() => _isChangingPassword = true);
    try {
      final authRepo = ref.read(authRepositoryProvider);
      if (hasPasswordLinked) {
        await authRepo.changePassword(
          currentPassword: _currentPasswordController.text,
          newPassword: _newPasswordController.text,
        );
      } else {
        await authRepo.completePasswordRecovery(_newPasswordController.text);
      }
      if (!mounted) return;
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hasPasswordLinked
                ? (isAr
                      ? 'تم تغيير كلمة المرور بنجاح.'
                      : 'Password changed successfully.')
                : (isAr
                      ? 'تم تعيين كلمة المرور بنجاح.'
                      : 'Password set successfully.'),
          ),
          backgroundColor: context.tokens.success,
        ),
      );
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      final message =
          hasPasswordLinked && failure.code == 'invalid-credential'
          ? (isAr
                ? 'كلمة المرور الحالية غير صحيحة.'
                : 'Current password is incorrect.')
          : failure.message(isAr);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: context.tokens.danger,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تعذر تحديث كلمة المرور. حاول مرة أخرى.'
                : 'Couldn\'t update your password. Please try again.',
          ),
          backgroundColor: context.tokens.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _isChangingPassword = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final t = context.tokens;
    ref.watch(supabaseUserStreamProvider);
    final hasPasswordLinked = ref.watch(authRepositoryProvider).hasPasswordLinked;

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            isAr ? 'الأمان وتغيير كلمة المرور' : 'Security & Password',
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Change or set password card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: t.surfaceCard,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: t.borderSubtle),
              ),
              child: Form(
                key: _passwordFormKey,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.password_rounded,
                            color: t.brandPrimary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              hasPasswordLinked
                                  ? (isAr
                                        ? 'تغيير كلمة المرور'
                                        : 'Change Password')
                                  : (isAr
                                        ? 'تعيين كلمة مرور'
                                        : 'Set a Password'),
                              style: GoogleFonts.tajawal(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: t.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (!hasPasswordLinked) ...[
                        const SizedBox(height: 8),
                        Text(
                          isAr
                              ? 'حسابك مرتبط بتسجيل الدخول عبر Google فقط حاليًا. يمكنك تعيين كلمة مرور هنا لتتمكن من تسجيل الدخول بالبريد الإلكتروني أيضًا.'
                              : 'Your account currently uses Google sign-in only. You can set a password below to also sign in with email and password.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: t.textSecondary,
                            height: 1.5,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      if (hasPasswordLinked) ...[
                        AppTextField(
                          label: isAr
                              ? 'كلمة المرور الحالية'
                              : 'Current Password',
                          controller: _currentPasswordController,
                          prefixIcon: Icons.lock_outline,
                          obscureText: true,
                          enabled: !_isChangingPassword,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.password],
                          validator: (v) => (v == null || v.isEmpty)
                              ? (isAr
                                    ? 'أدخل كلمة المرور الحالية'
                                    : 'Enter current password')
                              : null,
                        ),
                        const SizedBox(height: 12),
                      ],
                      AppTextField(
                        label: isAr ? 'كلمة المرور الجديدة' : 'New Password',
                        controller: _newPasswordController,
                        prefixIcon: Icons.lock_reset_rounded,
                        obscureText: true,
                        enabled: !_isChangingPassword,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.newPassword],
                        validator: (v) {
                          if (v == null || v.length < 6) {
                            return isAr
                                ? 'يجب ألا تقل عن ٦ أحرف'
                                : 'Must be at least 6 characters';
                          }
                          if (hasPasswordLinked &&
                              v == _currentPasswordController.text) {
                            return isAr
                                ? 'يجب أن تختلف كلمة المرور الجديدة عن الحالية'
                                : 'New password must differ from current password';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: isAr
                            ? 'تأكيد كلمة المرور الجديدة'
                            : 'Confirm New Password',
                        controller: _confirmPasswordController,
                        prefixIcon: Icons.lock_person_outlined,
                        obscureText: true,
                        enabled: !_isChangingPassword,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.newPassword],
                        onFieldSubmitted: (_) => _handleChangePassword(
                          isAr,
                          hasPasswordLinked: hasPasswordLinked,
                        ),
                        validator: (v) {
                          if (v != _newPasswordController.text) {
                            return isAr
                                ? 'كلمتا المرور غير متطابقتين'
                                : 'Passwords do not match';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      AppButton(
                        label: hasPasswordLinked
                            ? (isAr
                                  ? 'حفظ كلمة المرور الجديدة'
                                  : 'Save New Password')
                            : (isAr ? 'تعيين كلمة المرور' : 'Set Password'),
                        icon: Icons.check_circle_outline_rounded,
                        isLoading: _isChangingPassword,
                        onPressed: () => _handleChangePassword(
                          isAr,
                          hasPasswordLinked: hasPasswordLinked,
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
