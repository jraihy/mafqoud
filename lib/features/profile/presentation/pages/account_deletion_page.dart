import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/services/auth_session.dart';
import 'package:mafqud/core/theme/app_dimens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';

class AccountDeletionPage extends ConsumerStatefulWidget {
  const AccountDeletionPage({super.key});

  @override
  ConsumerState<AccountDeletionPage> createState() =>
      _AccountDeletionPageState();
}

class _AccountDeletionPageState extends ConsumerState<AccountDeletionPage> {
  bool _isDeletingAccount = false;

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

    if (confirmed != true || !mounted) {
      passwordController.dispose();
      return;
    }

    setState(() => _isDeletingAccount = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .deleteAccount(password: passwordController.text.trim());
      await AuthSession.instance.logout();
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (_) {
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
      passwordController.dispose();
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
          title: Text(isAr ? 'حذف الحساب' : 'Delete Account'),
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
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
