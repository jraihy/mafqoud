import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' as intl;
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/auth/domain/app_user.dart';
import 'package:mafqud/features/auth/domain/auth_failure.dart';
import 'package:share_plus/share_plus.dart';

class BannedAccountPage extends ConsumerStatefulWidget {
  const BannedAccountPage({super.key, required this.profile});

  final AppUser profile;

  @override
  ConsumerState<BannedAccountPage> createState() => _BannedAccountPageState();
}

class _BannedAccountPageState extends ConsumerState<BannedAccountPage> {
  bool _isExporting = false;
  bool _isSigningOut = false;

  Future<void> _handleExportData(bool isAr) async {
    if (_isExporting || _isSigningOut) return;
    setState(() => _isExporting = true);
    try {
      final exportedJson = await ref
          .read(authRepositoryProvider)
          .exportAccountData();
      if (!mounted) return;

      await Clipboard.setData(ClipboardData(text: exportedJson));
      if (!mounted) return;

      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(
        ShareParams(
          text: exportedJson,
          subject: isAr
              ? 'نسخة بيانات حساب مفقود'
              : 'Mafqud Account Data Export',
          sharePositionOrigin: box != null
              ? (box.localToGlobal(Offset.zero) & box.size)
              : null,
        ),
      );
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              isAr
                  ? 'تم تجهيز بياناتك ونسخها للحافظة ومشاركتها بنجاح.'
                  : 'Your account data was exported, copied, and ready to save.',
            ),
          ),
        );
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(failure.message(isAr))));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              isAr
                  ? 'تعذر تصدير بيانات الحساب حاليًا. حاول مرة أخرى.'
                  : 'Could not export your account data right now. Please try again.',
            ),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  Future<void> _handleSignOut(bool isAr) async {
    if (_isSigningOut || _isExporting) return;
    setState(() => _isSigningOut = true);
    try {
      await ref.read(authFormControllerProvider.notifier).signOut();
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(failure.message(isAr))));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              isAr
                  ? 'تعذر تسجيل الخروج. حاول مرة أخرى.'
                  : 'Could not sign out. Please try again.',
            ),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isSigningOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final t = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;
    final profile = widget.profile;
    final daysLeft = profile.daysUntilDeletion;
    final scheduledDate = profile.deletionScheduledAt?.toLocal();
    final formattedDate = scheduledDate == null
        ? null
        : intl.DateFormat.yMMMd(isAr ? 'ar' : 'en').format(scheduledDate);
    final banReason = profile.banReason.trim();

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: colorScheme.errorContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.gpp_bad_outlined,
                          size: 42,
                          color: colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      isAr ? 'تم تعليق حسابك' : 'Account Suspended',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.tajawal(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      isAr
                          ? 'تم إيقاف هذا الحساب لمخالفة شروط الاستخدام. أمامك فترة سماح مدتها 14 يومًا لتحميل بياناتك وملفاتك قبل الحذف النهائي.'
                          : 'This account has been suspended for violating our Terms of Service. You have a 14-day grace period to download your data and files before permanent deletion.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.tajawal(
                        fontSize: 14,
                        height: 1.6,
                        color: t.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (banReason.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: t.surfaceCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: t.borderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isAr ? 'سبب التعليق' : 'Suspension Reason',
                              style: GoogleFonts.tajawal(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: colorScheme.error,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              banReason,
                              style: GoogleFonts.tajawal(
                                fontSize: 14,
                                height: 1.5,
                                color: t.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: t.surfaceCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: t.borderSubtle),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                size: 20,
                                color: t.brandPrimary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  isAr
                                      ? 'المتبقي قبل الحذف النهائي: $daysLeft من 14 يومًا'
                                      : 'Time remaining before permanent deletion: $daysLeft of 14 days',
                                  style: GoogleFonts.tajawal(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: (daysLeft / 14).clamp(0.0, 1.0),
                              minHeight: 8,
                            ),
                          ),
                          if (formattedDate != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              isAr
                                  ? 'موعد الحذف المجدول: $formattedDate'
                                  : 'Scheduled deletion date: $formattedDate',
                              style: GoogleFonts.tajawal(
                                fontSize: 13,
                                color: t.textMuted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: (_isExporting || _isSigningOut)
                          ? null
                          : () => _handleExportData(isAr),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: _isExporting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.download_rounded),
                      label: Text(
                        isAr
                            ? 'تحميل بياناتي وملفاتي'
                            : 'Download My Data & Files',
                        style: GoogleFonts.tajawal(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: (_isSigningOut || _isExporting)
                          ? null
                          : () => _handleSignOut(isAr),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: _isSigningOut
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.logout_rounded),
                      label: Text(
                        isAr ? 'تسجيل الخروج' : 'Sign Out',
                        style: GoogleFonts.tajawal(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
