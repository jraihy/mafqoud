import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/services/auth_session.dart';
import 'package:mafqud/core/theme/app_dimens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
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
  bool _isDeletingAccount = false;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleChangePassword(bool isAr) async {
    FocusScope.of(context).unfocus();
    if (!(_passwordFormKey.currentState?.validate() ?? false)) return;

    setState(() => _isChangingPassword = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .changePassword(
            currentPassword: _currentPasswordController.text,
            newPassword: _newPasswordController.text,
          );
      if (!mounted) return;
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تم تغيير كلمة المرور بنجاح.'
                : 'Password changed successfully.',
          ),
          backgroundColor: context.tokens.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'فشل تغيير كلمة المرور. تحقق من كلمة المرور الحالية.'
                : 'Failed to change password. Check current password.',
          ),
          backgroundColor: context.tokens.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _isChangingPassword = false);
    }
  }

  Future<void> _handleDeleteAccount(bool isAr) async {
    final t = context.tokens;
    final passwordController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isAr
              ? 'تأكيد حذف الحساب نهائيًا'
              : 'Confirm Permanent Account Deletion',
          style: GoogleFonts.tajawal(
            fontWeight: FontWeight.w800,
            color: t.danger,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isAr
                  ? 'هذا الإجراء نهائي ولا يمكن التراجع عنه. سيتم حذف جميع بياناتك وبلاغاتك المسجلة.'
                  : 'This action is permanent and cannot be undone. All your data and registered reports will be deleted.',
              style: TextStyle(fontSize: 13, color: t.textSecondary),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: isAr
                    ? 'كلمة المرور لتأكيد الحذف'
                    : 'Password to confirm',
                prefixIcon: const Icon(Icons.lock_outline),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: t.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              isAr ? 'نعم، احذف حسابي' : 'Yes, delete my account',
              style: TextStyle(color: t.brandOnPrimary),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isDeletingAccount = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .deleteAccount(password: passwordController.text.trim());
      await AuthSession.instance.logout();
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تعذر حذف الحساب. تأكد من كلمة المرور.'
                : 'Failed to delete account. Check your password.',
          ),
          backgroundColor: context.tokens.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _isDeletingAccount = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final t = context.tokens;

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            isAr ? 'الأمان وحذف الحساب' : 'Security & Account Deletion',
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Change password card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: t.surfaceCard,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: t.borderSubtle),
              ),
              child: Form(
                key: _passwordFormKey,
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
                        Text(
                          isAr ? 'تغيير كلمة المرور' : 'Change Password',
                          style: GoogleFonts.tajawal(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: t.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      label: isAr ? 'كلمة المرور الحالية' : 'Current Password',
                      controller: _currentPasswordController,
                      prefixIcon: Icons.lock_outline,
                      obscureText: true,
                      validator: (v) => (v == null || v.isEmpty)
                          ? (isAr
                                ? 'أدخل كلمة المرور الحالية'
                                : 'Enter current password')
                          : null,
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      label: isAr ? 'كلمة المرور الجديدة' : 'New Password',
                      controller: _newPasswordController,
                      prefixIcon: Icons.lock_reset_rounded,
                      obscureText: true,
                      validator: (v) {
                        if (v == null || v.length < 6) {
                          return isAr
                              ? 'يجب ألا تقل عن ٦ أحرف'
                              : 'Must be at least 6 characters';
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
                      label: isAr
                          ? 'حفظ كلمة المرور الجديدة'
                          : 'Save New Password',
                      icon: Icons.check_circle_outline_rounded,
                      isLoading: _isChangingPassword,
                      onPressed: () => _handleChangePassword(isAr),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            // Delete account card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: t.danger.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: t.danger.withValues(alpha: 0.25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: t.danger,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isAr
                            ? 'منطقة الخطر: حذف الحساب'
                            : 'Danger Zone: Delete Account',
                        style: GoogleFonts.tajawal(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: t.danger,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isAr
                        ? 'إذا قمت بحذف حسابك، سيتم مسح ملفك الشخصي وبلاغاتك المسجلة بشكل نهائي دون إمكانية استرجاعها.'
                        : 'Deleting your account permanently erases your profile and submitted reports with no recovery option.',
                    style: TextStyle(
                      fontSize: 13,
                      color: t.textSecondary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: t.danger,
                      foregroundColor: t.brandOnPrimary,
                      minimumSize: const Size(double.infinity, 46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                    onPressed: _isDeletingAccount
                        ? null
                        : () => _handleDeleteAccount(isAr),
                    icon: const Icon(Icons.delete_forever_rounded, size: 20),
                    label: Text(
                      isAr
                          ? 'حذف حسابي نهائيًا'
                          : 'Permanently Delete My Account',
                      style: GoogleFonts.tajawal(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
