import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/models/geo_point.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/providers/theme_mode_controller.dart';
import 'package:mafqud/core/services/app_feedback.dart';
import 'package:mafqud/core/services/app_settings_store.dart';
import 'package:mafqud/core/services/push_notifications_service.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/admin/presentation/pages/admin_dashboard_page.dart';
import 'package:mafqud/features/profile/presentation/pages/account_deletion_page.dart';
import 'package:mafqud/features/profile/presentation/pages/account_security_page.dart';
import 'package:mafqud/features/profile/presentation/widgets/profile_settings_card.dart';
import 'package:mafqud/features/settings/presentation/pages/help_center_page.dart';
import 'package:mafqud/features/settings/presentation/pages/privacy_policy_page.dart';
import 'package:mafqud/features/settings/presentation/pages/terms_of_service_page.dart';

// ─── Shared helpers ────────────────────────────────────────────────────────────

Widget _sectionHeader({
  required BuildContext context,
  required IconData icon,
  required String title,
}) {
  final theme = Theme.of(context);
  final t = context.tokens;
  return Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
    child: Row(
      children: [
        Icon(icon, color: t.brandPrimary, size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: GoogleFonts.notoNaskhArabic(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: theme.colorScheme.onSurface,
          ),
        ),
      ],
    ),
  );
}

Widget _iconBox(BuildContext context, IconData icon, {Color? color}) {
  final t = context.tokens;
  final c = color ?? t.brandPrimary;
  return Container(
    width: 38,
    height: 38,
    decoration: BoxDecoration(
      color: c.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(icon, color: c, size: 19),
  );
}

// ─── Super Admin Section ───────────────────────────────────────────────────────

class ProfileSuperAdminSection extends StatelessWidget {
  const ProfileSuperAdminSection({super.key, required this.isAr});

  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = context.tokens;

    return ProfileSettingsCard(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Row(
            children: [
              Icon(
                Icons.admin_panel_settings_rounded,
                color: t.statusWarning,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                isAr ? 'لوحة تحكم المشرف العام' : 'Super Admin Panel',
                style: GoogleFonts.notoNaskhArabic(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: theme.dividerColor),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: t.statusWarning.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: t.statusWarning.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.shield_rounded, color: t.statusWarning, size: 26),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAr
                            ? 'حساب بصلاحيات سوبر يوزر (Super Admin)'
                            : 'Super Admin Account Active',
                        style: GoogleFonts.notoNaskhArabic(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isAr
                            ? 'يمتلك هذا الحساب الصلاحية الكاملة لاستعراض ومعالجة كافة البلاغات، حظر المخالفين، وحذف أي منشورات مخالفة مباشرة على مستوى السيرفر.'
                            : 'This account has full privileges to review and resolve reports, ban bad actors, and delete violating posts across the platform.',
                        style: GoogleFonts.notoNaskhArabic(
                          fontSize: 11.5,
                          height: 1.5,
                          color: t.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Divider(height: 1, color: theme.dividerColor),
        ListTile(
          leading: _iconBox(context, Icons.dashboard_customize_rounded),
          title: Text(
            isAr ? 'فتح لوحة الإدارة' : 'Open admin dashboard',
            style: GoogleFonts.notoNaskhArabic(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: theme.colorScheme.onSurface,
            ),
          ),
          trailing: Icon(
            isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
            color: t.textMuted,
          ),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AdminDashboardPage()),
          ),
        ),
      ],
    );
  }
}

// ─── Appearance & Language ─────────────────────────────────────────────────────

class ProfileAppearanceSection extends ConsumerWidget {
  const ProfileAppearanceSection({
    super.key,
    required this.isAr,
    required this.onShowSnack,
  });

  final bool isAr;
  final void Function(String message, {Color? color}) onShowSnack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final t = context.tokens;
    final themeMode = ref.watch(themeModeControllerProvider);
    final locale = ref.watch(localeControllerProvider);
    final isDark = themeMode == ThemeMode.dark;

    return ProfileSettingsCard(
      children: [
        _sectionHeader(
          context: context,
          icon: Icons.palette_outlined,
          title: isAr ? 'المظهر واللغة' : 'Appearance & Language',
        ),
        Divider(height: 1, color: theme.dividerColor),
        SwitchListTile(
          value: isDark,
          onChanged: (val) {
            AppFeedback.selection();
            ref.read(themeModeControllerProvider.notifier).setDarkMode(val);
            onShowSnack(
              val
                  ? (isAr ? 'تم تفعيل الوضع الداكن' : 'Dark mode enabled')
                  : (isAr ? 'تم تفعيل الوضع الفاتح' : 'Light mode enabled'),
            );
          },
          title: Text(
            isAr ? 'الوضع الداكن' : 'Dark Mode',
            style: GoogleFonts.notoNaskhArabic(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          subtitle: Text(
            isAr
                ? 'تغيير سمة التطبيق بين الفاتح والداكن'
                : 'Toggle between light and dark theme',
            style: TextStyle(fontSize: 11, color: t.textMuted),
          ),
          secondary: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: t.brandPrimary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
              color: t.brandPrimary,
              size: 19,
            ),
          ),
        ),
        Divider(height: 1, indent: 64, color: theme.dividerColor),
        ListTile(
          leading: _iconBox(context, Icons.language_rounded),
          title: Text(
            isAr ? 'لغة التطبيق' : 'App Language',
            style: GoogleFonts.notoNaskhArabic(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          subtitle: Text(
            locale.languageCode == 'ar' ? 'العربية' : 'English',
            style: TextStyle(fontSize: 11, color: t.textMuted),
          ),
          trailing: PopupMenuButton<String>(
            onSelected: (lang) {
              AppFeedback.selection();
              ref.read(localeControllerProvider.notifier).setLocale(lang);
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'ar',
                child: Row(
                  children: [
                    Text(context.l10n.flagArabic),
                    const SizedBox(width: 8),
                    Text(
                      context.l10n.arabicLang,
                      style: GoogleFonts.notoNaskhArabic(),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'en',
                child: Row(
                  children: [
                    Text(context.l10n.flagEnglish),
                    const SizedBox(width: 8),
                    Text(
                      context.l10n.englishLang,
                      style: GoogleFonts.notoNaskhArabic(),
                    ),
                  ],
                ),
              ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: t.brandPrimary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: t.brandPrimary.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    locale.languageCode == 'ar' ? 'العربية' : 'English',
                    style: GoogleFonts.notoNaskhArabic(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: t.brandPrimary,
                    ),
                  ),
                  Icon(
                    Icons.arrow_drop_down_rounded,
                    color: t.brandPrimary,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Notifications & Sound ─────────────────────────────────────────────────────

class ProfileNotificationsSection extends ConsumerWidget {
  const ProfileNotificationsSection({
    super.key,
    required this.isAr,
    required this.settings,
  });

  final bool isAr;
  final AppSettingsStore settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final t = context.tokens;

    return ProfileSettingsCard(
      children: [
        _sectionHeader(
          context: context,
          icon: Icons.notifications_active_outlined,
          title: isAr ? 'الإشعارات والأصوات' : 'Notifications & Sound',
        ),
        Divider(height: 1, color: theme.dividerColor),
        SwitchListTile(
          value: settings.notificationsEnabled,
          onChanged: (val) async {
            AppFeedback.selection();
            final effective = await PushNotificationsService.instance
                .setEnabled(val);
            await settings.setNotifications(effective);
            if (val && !effective && context.mounted) {
              final ar = settings.isArabic;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    ar
                        ? 'لم يتم تفعيل الإشعارات. اسمح بها من إعدادات النظام ثم حاول مرة أخرى.'
                        : 'Notifications were not enabled. Allow them in system settings and try again.',
                  ),
                ),
              );
            }
          },
          title: Text(
            isAr ? 'إشعارات البلاغات والتحديثات' : 'Report Notifications',
            style: GoogleFonts.notoNaskhArabic(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          subtitle: Text(
            isAr
                ? 'تنبيهات عند إضافة بلاغات أو تعليقات'
                : 'Alerts for reports & comments',
            style: TextStyle(fontSize: 11, color: t.textMuted),
          ),
          secondary: _iconBox(context, Icons.notifications_outlined),
        ),
        if (kIsWeb)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: 64,
              end: 16,
              bottom: 8,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () async {
                  final enabled = await PushNotificationsService.instance
                      .setEnabled(true);
                  await settings.setNotifications(enabled);
                  if (!enabled && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          isAr
                              ? 'اسمح بإشعارات الموقع من إعدادات المتصفح ثم حاول مرة أخرى.'
                              : 'Allow site notifications in your browser settings, then try again.',
                        ),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.notifications_active_outlined),
                label: Text(
                  isAr
                      ? 'تفعيل إشعارات المتصفح'
                      : 'Enable browser notifications',
                ),
              ),
            ),
          ),
        Divider(height: 1, indent: 64, color: theme.dividerColor),
        SwitchListTile(
          value: settings.soundVibrationEnabled,
          onChanged: (val) async {
            await settings.setSoundVibration(val);
            if (val) AppFeedback.medium();
          },
          title: Text(
            isAr ? 'الصوت والاهتزاز' : 'Sound & Vibration',
            style: GoogleFonts.notoNaskhArabic(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          subtitle: Text(
            isAr
                ? 'تأثيرات صوتية واهتزاز تفاعلي'
                : 'Haptic feedback and sound effects',
            style: TextStyle(fontSize: 11, color: t.textMuted),
          ),
          secondary: _iconBox(context, Icons.volume_up_outlined),
        ),
        Divider(height: 1, indent: 64, color: theme.dividerColor),
        SwitchListTile(
          value: settings.emailDigestEnabled,
          onChanged: (val) async {
            AppFeedback.selection();
            await settings.setEmailDigest(val);
            final uid =
                ref.read(supabaseUserStreamProvider).value?.id ??
                ref.read(authRepositoryProvider).currentUser?.id;
            if (uid != null) {
              try {
                await ref
                    .read(authRepositoryProvider)
                    .updatePrivacySettings(uid: uid, emailDigestEnabled: val);
                ref.invalidate(currentUserProfileProvider);
              } catch (e) {
                debugPrint('Failed to sync email_digest_enabled: $e');
                await settings.setEmailDigest(!val);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isAr
                            ? 'تعذر حفظ إعداد الملخص الأسبوعي. حاول مرة أخرى.'
                            : 'Couldn\'t save weekly digest preference. Please try again.',
                      ),
                    ),
                  );
                }
              }
            }
          },
          title: Text(
            isAr ? 'ملخص البريد الأسبوعي' : 'Weekly Email Digest',
            style: GoogleFonts.notoNaskhArabic(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          subtitle: Text(
            isAr
                ? 'استلام ملخص بالإحصائيات والبلاغات'
                : 'Receive weekly digest of reports',
            style: TextStyle(fontSize: 11, color: t.textMuted),
          ),
          secondary: _iconBox(context, Icons.mark_email_unread_outlined),
        ),
      ],
    );
  }
}

// ─── Security & Location ───────────────────────────────────────────────────────

class ProfileSecuritySection extends ConsumerWidget {
  const ProfileSecuritySection({
    super.key,
    required this.isAr,
    required this.settings,
    required this.onToggleLocation,
  });

  final bool isAr;
  final AppSettingsStore settings;
  final Future<void> Function(bool value, bool isAr) onToggleLocation;

  Future<bool> _syncPrivacy(
    BuildContext context,
    WidgetRef ref, {
    bool? hidePhone,
    bool? hideEmail,
  }) async {
    final uid =
        ref.read(supabaseUserStreamProvider).value?.id ??
        ref.read(authRepositoryProvider).currentUser?.id;
    if (uid == null) return false;
    try {
      await ref
          .read(authRepositoryProvider)
          .updatePrivacySettings(
            uid: uid,
            hidePhone: hidePhone,
            hideEmail: hideEmail,
          );
      ref.invalidate(currentUserProfileProvider);
      return true;
    } catch (e) {
      debugPrint('Failed to sync profile privacy settings: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isAr
                  ? 'تعذر حفظ إعدادات الخصوصية. حاول مرة أخرى.'
                  : 'Couldn\'t save privacy settings. Please try again.',
            ),
            backgroundColor: context.tokens.danger,
          ),
        );
      }
      return false;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final t = context.tokens;

    return ProfileSettingsCard(
      children: [
        _sectionHeader(
          context: context,
          icon: Icons.security_outlined,
          title: isAr ? 'الأمان والموقع الجغرافي' : 'Security & Location',
        ),
        Divider(height: 1, color: theme.dividerColor),
        SwitchListTile(
          value: settings.locationEnabled,
          onChanged: (val) => onToggleLocation(val, isAr),
          title: Text(
            isAr ? 'خدمة تحديد الموقع GPS' : 'GPS Location Access',
            style: GoogleFonts.notoNaskhArabic(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          subtitle: Text(
            isAr
                ? 'يتحكم في تحديد الموقع على الجهاز فقط (تنبيهات القرب تستخدم آخر موقع محفوظ)'
                : 'Controls live device GPS only (nearby alerts use your saved location)',
            style: TextStyle(fontSize: 11, color: t.textMuted),
          ),
          secondary: _iconBox(context, Icons.my_location_rounded),
        ),
        Divider(height: 1, indent: 64, color: theme.dividerColor),
        SwitchListTile(
          value: settings.hidePhone,
          onChanged: (val) async {
            AppFeedback.selection();
            await settings.setHidePhone(val);
            final ok = await _syncPrivacy(context, ref, hidePhone: val);
            if (!ok) await settings.setHidePhone(!val);
          },
          title: Text(
            isAr ? 'إخفاء رقم الهاتف' : 'Hide Phone Number',
            style: GoogleFonts.notoNaskhArabic(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          subtitle: Text(
            isAr
                ? 'إخفاء رقم هاتفك عن العرض العام في الملف الشخصي'
                : 'Hide your phone number from public profile display',
            style: TextStyle(fontSize: 11, color: t.textMuted),
          ),
          secondary: _iconBox(context, Icons.phone_locked_outlined),
        ),
        Divider(height: 1, indent: 64, color: theme.dividerColor),
        SwitchListTile(
          value: settings.hideEmail,
          onChanged: (val) async {
            AppFeedback.selection();
            await settings.setHideEmail(val);
            final ok = await _syncPrivacy(context, ref, hideEmail: val);
            if (!ok) await settings.setHideEmail(!val);
          },
          title: Text(
            isAr ? 'إخفاء البريد الإلكتروني' : 'Hide Email Address',
            style: GoogleFonts.notoNaskhArabic(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          subtitle: Text(
            isAr
                ? 'إخفاء بريدك الإلكتروني عن العرض العام في الملف الشخصي'
                : 'Hide your email address from public profile display',
            style: TextStyle(fontSize: 11, color: t.textMuted),
          ),
          secondary: _iconBox(context, Icons.visibility_off_outlined),
        ),
      ],
    );
  }
}

class ProfileAccountSecuritySection extends StatelessWidget {
  const ProfileAccountSecuritySection({super.key, required this.isAr});

  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ProfileSettingsCard(
      children: [
        _sectionHeader(
          context: context,
          icon: Icons.security_outlined,
          title: isAr ? 'أمان الحساب' : 'Account Security',
        ),
        Divider(height: 1, color: theme.dividerColor),
        ListTile(
          onTap: () {
            AppFeedback.selection();
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AccountSecurityPage()),
            );
          },
          leading: _iconBox(context, Icons.password_rounded),
          title: Text(
            isAr ? 'تغيير كلمة المرور' : 'Change Password',
            style: GoogleFonts.notoNaskhArabic(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          trailing: Icon(
            isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
            color: context.tokens.textMuted,
            size: 20,
          ),
        ),
        Divider(height: 1, indent: 64, color: theme.dividerColor),
        ListTile(
          onTap: () {
            AppFeedback.selection();
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AccountDeletionPage()),
            );
          },
          leading: _iconBox(context, Icons.delete_forever_rounded),
          title: Text(
            isAr ? 'حذف حسابي' : 'Delete My Account',
            style: GoogleFonts.notoNaskhArabic(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: context.tokens.danger,
            ),
          ),
          trailing: Icon(
            isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
            color: context.tokens.textMuted,
            size: 20,
          ),
        ),
      ],
    );
  }
}

// ─── Linked Accounts ───────────────────────────────────────────────────────────

class ProfileLinkedAccountsSection extends ConsumerWidget {
  const ProfileLinkedAccountsSection({
    super.key,
    required this.isAr,
    required this.onShowSnack,
  });

  final bool isAr;
  final void Function(String message, {Color? color}) onShowSnack;

  Future<void> _linkGoogle(WidgetRef ref, BuildContext context) async {
    AppFeedback.selection();
    final failure = await ref
        .read(linkedAccountsControllerProvider.notifier)
        .linkGoogle();
    if (!context.mounted) return;
    if (failure == null) {
      onShowSnack(
        isAr
            ? 'تم ربط حساب Google بنجاح.'
            : 'Google account linked successfully.',
      );
    } else if (failure.code != 'cancelled') {
      onShowSnack(failure.message(isAr), color: context.tokens.danger);
    }
  }

  Future<void> _unlinkGoogle(WidgetRef ref, BuildContext context) async {
    AppFeedback.selection();
    final t = context.tokens;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          isAr ? 'إلغاء ربط حساب Google' : 'Unlink Google Account',
          style: GoogleFonts.notoNaskhArabic(fontWeight: FontWeight.w800),
        ),
        content: Text(
          isAr
              ? 'لن تتمكن من تسجيل الدخول باستخدام Google بعد إلغاء الربط.'
              : 'You won\'t be able to sign in with Google after unlinking it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(backgroundColor: t.danger),
            child: Text(
              isAr ? 'إلغاء الربط' : 'Unlink',
              style: TextStyle(color: t.textOnBrand),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final failure = await ref
        .read(linkedAccountsControllerProvider.notifier)
        .unlinkGoogle();
    if (!context.mounted) return;
    if (failure == null) {
      onShowSnack(
        isAr ? 'تم إلغاء ربط حساب Google.' : 'Google account unlinked.',
      );
    } else if (failure.code != 'cancelled') {
      onShowSnack(failure.message(isAr), color: context.tokens.danger);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final t = context.tokens;
    ref.watch(supabaseUserStreamProvider);
    final authRepo = ref.watch(authRepositoryProvider);
    final googleLinked = authRepo.hasGoogleLinked;
    final isBusy = ref.watch(linkedAccountsControllerProvider).isLoading;

    return ProfileSettingsCard(
      children: [
        _sectionHeader(
          context: context,
          icon: Icons.link_rounded,
          title: isAr ? 'الحسابات المرتبطة' : 'Linked Accounts',
        ),
        Divider(height: 1, color: theme.dividerColor),
        ListTile(
          leading: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: t.brandPrimary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.g_mobiledata_rounded, size: 22),
          ),
          title: Text(
            context.l10n.google,
            style: GoogleFonts.notoNaskhArabic(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          subtitle: Text(
            googleLinked
                ? (isAr
                      ? 'يمكنك تسجيل الدخول بحساب Google'
                      : 'You can sign in with Google')
                : (isAr ? 'غير مرتبط' : 'Not linked'),
            style: TextStyle(fontSize: 11, color: t.textMuted),
          ),
          trailing: isBusy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : TextButton(
                  onPressed: () => googleLinked
                      ? _unlinkGoogle(ref, context)
                      : _linkGoogle(ref, context),
                  child: Text(
                    googleLinked
                        ? (isAr ? 'إلغاء الربط' : 'Unlink')
                        : (isAr ? 'ربط' : 'Link'),
                    style: TextStyle(
                      color: googleLinked ? t.danger : t.brandPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

// ─── Nearby Alerts ─────────────────────────────────────────────────────────────

class ProfileNearbyAlertsSection extends ConsumerStatefulWidget {
  const ProfileNearbyAlertsSection({
    super.key,
    required this.isAr,
    required this.onShowSnack,
  });

  final bool isAr;
  final void Function(String message, {Color? color}) onShowSnack;

  @override
  ConsumerState<ProfileNearbyAlertsSection> createState() =>
      _ProfileNearbyAlertsSectionState();
}

class _ProfileNearbyAlertsSectionState
    extends ConsumerState<ProfileNearbyAlertsSection> {
  bool _isCapturingLocation = false;
  bool _isSavingPrefs = false;

  Future<bool> _updatePrefs({
    required bool enabled,
    required int radius,
    bool? newEnabled,
    int? newRadius,
    GeoPoint? newGeoPoint,
  }) async {
    if (_isSavingPrefs) return false;
    final uid =
        ref.read(supabaseUserStreamProvider).value?.id ??
        ref.read(authRepositoryProvider).currentUser?.id;
    if (uid == null) return false;
    setState(() => _isSavingPrefs = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .updateNearbyAlertPrefs(
            uid,
            enabled: newEnabled ?? enabled,
            radiusKm: newRadius ?? radius,
            homeGeoPoint: newGeoPoint,
          );
      if (!mounted) return true;
      ref.invalidate(currentUserProfileProvider);
      return true;
    } catch (_) {
      if (!mounted) return false;
      widget.onShowSnack(
        widget.isAr
            ? 'تعذر حفظ إعدادات التنبيهات القريبة.'
            : 'Couldn\'t update nearby alert preferences.',
        color: context.tokens.danger,
      );
      return false;
    } finally {
      if (mounted) setState(() => _isSavingPrefs = false);
    }
  }

  Future<void> _captureHomeLocation({
    required bool enabled,
    required int radius,
  }) async {
    if (_isCapturingLocation) return;
    final isAr = widget.isAr;
    AppFeedback.selection();
    setState(() => _isCapturingLocation = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (!mounted) return;
      if (permission == LocationPermission.deniedForever) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                isAr
                    ? 'إذن الموقع مرفوض بشكل دائم. فعّله من الإعدادات.'
                    : 'Location permission is permanently denied. Enable it in Settings.',
              ),
              backgroundColor: context.tokens.danger,
              action: SnackBarAction(
                label: isAr ? 'فتح الإعدادات' : 'Open Settings',
                textColor: Colors.white,
                onPressed: Geolocator.openAppSettings,
              ),
            ),
          );
        return;
      }
      if (permission == LocationPermission.denied) {
        widget.onShowSnack(
          isAr
              ? 'إذن الموقع مطلوب لتفعيل التنبيهات القريبة.'
              : 'Location permission is needed for nearby alerts.',
          color: context.tokens.danger,
        );
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
        ),
      );
      if (!mounted) return;
      final saved = await _updatePrefs(
        enabled: enabled,
        radius: radius,
        newGeoPoint: GeoPoint(position.latitude, position.longitude),
      );
      if (saved && mounted) {
        widget.onShowSnack(
          isAr ? 'تم تحديد موقعك بنجاح.' : 'Location set successfully.',
        );
      }
    } catch (_) {
      if (!mounted) return;
      widget.onShowSnack(
        isAr
            ? 'تعذر تحديد موقعك الحالي.'
            : 'Couldn\'t determine your current location.',
        color: context.tokens.danger,
      );
    } finally {
      if (mounted) setState(() => _isCapturingLocation = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.isAr;
    final theme = Theme.of(context);
    final t = context.tokens;
    final profile = ref.watch(currentUserProfileProvider).value;
    final enabled = profile?.nearbyAlertsEnabled ?? false;
    final radius = profile?.notifyRadiusKm ?? 10;
    final hasLocation = profile?.homeGeoPoint != null;

    return ProfileSettingsCard(
      children: [
        _sectionHeader(
          context: context,
          icon: Icons.notifications_active_outlined,
          title: isAr ? 'تنبيهات البلاغات القريبة' : 'Nearby Report Alerts',
        ),
        Divider(height: 1, color: theme.dividerColor),
        SwitchListTile(
          value: enabled,
          onChanged: (_isSavingPrefs || _isCapturingLocation)
              ? null
              : (val) {
                  AppFeedback.selection();
                  if (val && !hasLocation) {
                    _captureHomeLocation(enabled: true, radius: radius);
                    return;
                  }
                  _updatePrefs(
                    enabled: enabled,
                    radius: radius,
                    newEnabled: val,
                  );
                },
          title: Text(
            isAr
                ? 'تنبيهني بالبلاغات القريبة مني'
                : 'Notify me about nearby reports',
            style: GoogleFonts.notoNaskhArabic(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          subtitle: Text(
            isAr
                ? 'إشعار فوري عند نشر بلاغ جديد بالقرب من موقعك'
                : 'A push notification when a new report is published near your location',
            style: TextStyle(fontSize: 11, color: t.textMuted),
          ),
          secondary: _iconBox(context, Icons.location_on_outlined),
        ),
        if (enabled) ...[
          Divider(height: 1, indent: 64, color: theme.dividerColor),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'نطاق التنبيه' : 'Alert radius',
                  style: GoogleFonts.notoNaskhArabic(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: t.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [5, 10, 25, 50].map((km) {
                    final selected = radius == km;
                    return GestureDetector(
                      onTap: (_isSavingPrefs || _isCapturingLocation)
                          ? null
                          : () {
                              AppFeedback.selection();
                              _updatePrefs(
                                enabled: enabled,
                                radius: radius,
                                newRadius: km,
                              );
                            },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? t.brandPrimary : t.surfaceElevated,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: selected ? t.brandPrimary : t.borderSubtle,
                          ),
                        ),
                        child: Text(
                          context.l10n.distanceKm(km),
                          style: GoogleFonts.notoNaskhArabic(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: selected ? t.brandOnPrimary : t.textPrimary,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                GestureDetector(
                  onTap: _isCapturingLocation
                      ? null
                      : () => _captureHomeLocation(
                          enabled: enabled,
                          radius: radius,
                        ),
                  child: Row(
                    children: [
                      if (_isCapturingLocation)
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: t.brandPrimary,
                          ),
                        )
                      else
                        Icon(
                          hasLocation
                              ? Icons.check_circle_rounded
                              : Icons.my_location_rounded,
                          size: 16,
                          color: hasLocation ? t.success : t.brandPrimary,
                        ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _isCapturingLocation
                              ? (isAr
                                    ? 'جارٍ تحديد موقعك...'
                                    : 'Getting your location...')
                              : hasLocation
                              ? (isAr
                                    ? 'تم تحديد موقعك — اضغط للتحديث'
                                    : 'Location set — tap to update')
                              : (isAr
                                    ? 'حدد موقعك الحالي'
                                    : 'Set your current location'),
                          style: GoogleFonts.notoNaskhArabic(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: hasLocation ? t.success : t.brandPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

// ─── Help & Support ────────────────────────────────────────────────────────────

class ProfileSupportSection extends StatelessWidget {
  const ProfileSupportSection({
    super.key,
    required this.isAr,
    required this.feedbackEmail,
    required this.onOpenFeedback,
  });

  final bool isAr;
  final String feedbackEmail;
  final Future<void> Function() onOpenFeedback;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = context.tokens;

    return ProfileSettingsCard(
      children: [
        _sectionHeader(
          context: context,
          icon: Icons.help_outline_rounded,
          title: isAr ? 'المساعدة والدعم' : 'Help & Support',
        ),
        Divider(height: 1, color: theme.dividerColor),
        ListTile(
          onTap: () {
            AppFeedback.selection();
            Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const HelpCenterPage()));
          },
          leading: _iconBox(context, Icons.support_agent_rounded),
          title: Text(
            isAr ? 'مركز المساعدة والأسئلة الشائعة' : 'Help Center & FAQ',
            style: GoogleFonts.notoNaskhArabic(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          trailing: Icon(
            isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
            color: t.textMuted,
            size: 20,
          ),
        ),
        Divider(height: 1, indent: 64, color: theme.dividerColor),
        ListTile(
          onTap: () {
            AppFeedback.selection();
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PrivacyPolicyPage()),
            );
          },
          leading: _iconBox(context, Icons.privacy_tip_outlined),
          title: Text(
            isAr ? 'سياسة الخصوصية' : 'Privacy Policy',
            style: GoogleFonts.notoNaskhArabic(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          trailing: Icon(
            isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
            color: t.textMuted,
            size: 20,
          ),
        ),
        Divider(height: 1, indent: 64, color: theme.dividerColor),
        ListTile(
          onTap: () {
            AppFeedback.selection();
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TermsOfServicePage()),
            );
          },
          leading: _iconBox(context, Icons.gavel_rounded),
          title: Text(
            isAr ? 'شروط الاستخدام' : 'Terms of Service',
            style: GoogleFonts.notoNaskhArabic(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          trailing: Icon(
            isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
            color: t.textMuted,
            size: 20,
          ),
        ),
        Divider(height: 1, indent: 64, color: theme.dividerColor),
        ListTile(
          onTap: () async {
            AppFeedback.selection();
            await onOpenFeedback();
          },
          leading: _iconBox(context, Icons.alternate_email_rounded),
          title: Text(
            isAr ? 'تواصل مع الدعم الفني' : 'Contact Support Team',
            style: GoogleFonts.notoNaskhArabic(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          subtitle: Text(
            feedbackEmail,
            style: TextStyle(fontSize: 11, color: t.textMuted),
          ),
          trailing: Icon(
            isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
            color: t.textMuted,
            size: 20,
          ),
        ),
      ],
    );
  }
}

// ─── Logout Button ─────────────────────────────────────────────────────────────

class ProfileLogoutButton extends ConsumerStatefulWidget {
  const ProfileLogoutButton({super.key, required this.isAr});

  final bool isAr;

  @override
  ConsumerState<ProfileLogoutButton> createState() =>
      _ProfileLogoutButtonState();
}

class _ProfileLogoutButtonState extends ConsumerState<ProfileLogoutButton> {
  bool _isLoggingOut = false;

  Future<void> _handleLogout() async {
    if (_isLoggingOut) return;
    final isAr = widget.isAr;
    final t = context.tokens;
    AppFeedback.medium();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          isAr ? 'تسجيل الخروج' : 'Log Out',
          style: GoogleFonts.notoNaskhArabic(fontWeight: FontWeight.w800),
        ),
        content: Text(
          isAr
              ? 'هل أنت متأكد من أنك تريد تسجيل الخروج؟'
              : 'Are you sure you want to log out?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(backgroundColor: t.danger),
            child: Text(
              isAr ? 'تسجيل الخروج' : 'Log Out',
              style: TextStyle(color: t.textOnBrand),
            ),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() => _isLoggingOut = true);
    try {
      await ref.read(authFormControllerProvider.notifier).signOut();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              isAr
                  ? 'تعذر تسجيل الخروج. حاول مرة أخرى.'
                  : 'Couldn\'t log out. Please try again.',
            ),
            backgroundColor: context.tokens.danger,
          ),
        );
    } finally {
      if (mounted) setState(() => _isLoggingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final isAr = widget.isAr;

    return ElevatedButton(
      onPressed: _isLoggingOut ? null : _handleLogout,
      style: ElevatedButton.styleFrom(
        backgroundColor: t.statusUrgentContainer,
        foregroundColor: t.danger,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: t.danger, width: 1.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (_isLoggingOut)
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: t.danger),
            )
          else
            Icon(Icons.logout_rounded, color: t.danger, size: 20),
          const SizedBox(width: 8),
          Text(
            isAr ? 'تسجيل الخروج من الحساب' : 'Log Out of Account',
            style: GoogleFonts.notoNaskhArabic(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: t.danger,
            ),
          ),
        ],
      ),
    );
  }
}
