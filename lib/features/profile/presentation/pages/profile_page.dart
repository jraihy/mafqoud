import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/services/app_feedback.dart';
import 'package:mafqud/core/services/app_settings_store.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/profile/application/profile_providers.dart';
import 'package:mafqud/features/profile/presentation/widgets/profile_header.dart';
import 'package:mafqud/features/profile/presentation/widgets/profile_info_section.dart';
import 'package:mafqud/features/profile/presentation/widgets/profile_reports_section.dart';
import 'package:mafqud/features/profile/presentation/widgets/profile_settings_sections.dart';
import 'package:mafqud/features/profile/presentation/widgets/profile_stats_section.dart';
import 'package:mafqud/features/profile/presentation/widgets/profile_tab_switcher.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

class MafqudProfilePage extends ConsumerStatefulWidget {
  const MafqudProfilePage({super.key});

  @override
  ConsumerState<MafqudProfilePage> createState() => _MafqudProfilePageState();
}

class _MafqudProfilePageState extends ConsumerState<MafqudProfilePage> {
  int _selectedTab = 0;
  final _settings = AppSettingsStore.instance;
  static const _feedbackEmail = 'mahmoudeljraihy@gmail.com';

  // ── Design constants ──────────────────────────────────────────────────────
  static const double _pagePadding = 20;
  static const double _sectionGap = 20;
  static const double _radius = 24;

  @override
  void initState() {
    super.initState();
    _settings.addListener(_onSettingsChanged);
  }

  @override
  void dispose() {
    _settings.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void _onSettingsChanged() {
    if (mounted) setState(() {});
  }

  // ── Snackbar: soft, floating, with icon ───────────────────────────────────
  void _showSnack(String message, {Color? color}) {
    if (!mounted) return;
    final bg = color ?? context.tokens.success;
    final isError = color == context.tokens.danger;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: bg,
          elevation: 0,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Future<void> _toggleLocationPermission(bool value, bool isAr) async {
    AppFeedback.selection();
    if (value) {
      final status = await Permission.locationWhenInUse.request();
      if (!mounted) return;
      if (status.isGranted) {
        await _settings.setLocation(true);
        _showSnack(
          isAr ? 'تم السماح بالوصول للموقع' : 'Location access granted',
        );
      } else if (status.isPermanentlyDenied) {
        await _settings.setLocation(false);
        if (!mounted) return;
        final open = await _showPermissionDialog(isAr);
        if (open == true) await openAppSettings();
      } else {
        await _settings.setLocation(false);
        if (!mounted) return;
        _showSnack(
          isAr ? 'لم يتم منح إذن الموقع' : 'Location permission not granted',
          color: context.tokens.danger,
        );
      }
    } else {
      await _settings.setLocation(false);
      _showSnack(
        isAr ? 'تم إيقاف الوصول للموقع' : 'Location access disabled',
      );
    }
  }

  // ── Permission dialog: soft icon, centered, rounded buttons ───────────────
  Future<bool?> _showPermissionDialog(bool isAr) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: theme.cardTheme.color ?? scheme.surface,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.location_on_outlined,
                  size: 30,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                isAr ? 'إذن الموقع مطلوب' : 'Location permission needed',
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isAr
                    ? 'الإذن مرفوض بشكل دائم. افتح إعدادات النظام لتفعيله.'
                    : 'Permission permanently denied. Open system settings to enable.',
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(
                  fontSize: 13.5,
                  height: 1.6,
                  color: scheme.onSurface.withValues(alpha: 0.65),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        isAr ? 'إلغاء' : 'Cancel',
                        style: GoogleFonts.cairo(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      style: ElevatedButton.styleFrom(
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        isAr ? 'فتح الإعدادات' : 'Open settings',
                        style: GoogleFonts.cairo(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openFeedbackEmail(bool isAr) async {
    final uri = Uri(
      scheme: 'mailto',
      path: _feedbackEmail,
      queryParameters: {'subject': 'ملاحظات تطبيق مفقود | Mafqud App Feedback'},
    );
    final fallback = isAr
        ? 'البريد الرسمي للتواصل: $_feedbackEmail'
        : 'Contact Email: $_feedbackEmail';
    try {
      final launched = await launchUrl(uri);
      if (!launched) _showSnack(fallback);
    } catch (_) {
      _showSnack(fallback);
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final profileAsync = ref.watch(currentUserProfileProvider);
    final theme = Theme.of(context);

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(_pagePadding, 12, _pagePadding, 110),
      children: [
        // ── Header ────────────────────────────────────────────────────────
        profileAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 56),
            child: Center(
              child: SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 2.6),
              ),
            ),
          ),
          error: (e, _) => _ErrorCard(
            message: isAr
                ? 'تعذر تحميل الملف الشخصي.'
                : 'Couldn\'t load your profile.',
            retryLabel: isAr ? 'إعادة المحاولة' : 'Try again',
            onRetry: () => ref.invalidate(currentUserProfileProvider),
          ),
          data: (profile) => ProfileHeader(
            isAr: isAr,
            name: profile?.fullName ?? '',
            photoUrl: profile?.photoUrl,
            isVerified: profile?.isVerified ?? false,
            isSuperAdmin: profile?.isSuperUser ?? false,
            onShowSnack: _showSnack,
          ),
        ),

        const SizedBox(height: _sectionGap + 4),

        // ── Tab switcher (soft pill container) ────────────────────────────
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(_radius - 4),
          ),
          child: ProfileTabSwitcher(
            isAr: isAr,
            selectedTab: _selectedTab,
            onTabChanged: (i) {
              if (i == _selectedTab) return;
              AppFeedback.selection();
              setState(() => _selectedTab = i);
            },
          ),
        ),

        const SizedBox(height: _sectionGap),

        // ── Tab content with a gentle cross-fade ──────────────────────────
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.02),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.topCenter,
            children: [
              ...previous,
              ?current,
            ],
          ),
          child: KeyedSubtree(
            key: ValueKey(_selectedTab),
            child: _buildTabContent(isAr, profileAsync),
          ),
        ),
      ],
    );
  }

  Widget _buildTabContent(
    bool isAr,
    AsyncValue<dynamic> profileAsync,
  ) {
    // Overview
    if (_selectedTab == 0) {
      return profileAsync.when(
        loading: () => const SizedBox.shrink(),
        error: (e, _) => const SizedBox.shrink(),
        data: (profile) => Column(
          children: [
            ProfileStatsSection(isAr: isAr),
            const SizedBox(height: _sectionGap),
            ProfileInfoSection(
              isAr: isAr,
              name: profile?.fullName ?? '',
              email: profile?.email ?? '',
              phone: profile?.phone ?? '',
              settings: _settings,
              onEditTap: () => _openEditProfileSheet(
                isAr,
                profile?.fullName ?? '',
                profile?.phone ?? '',
              ),
            ),
            const SizedBox(height: _sectionGap),
            ProfileMyReportsSection(isAr: isAr),
          ],
        ),
      );
    }

    // Saved
    if (_selectedTab == 1) {
      return ProfileSavedReportsSection(isAr: isAr);
    }

    // Settings
    final isSuperUser =
        ref.watch(currentUserProfileProvider).value?.isSuperUser == true;

    return Column(
      children: [
        if (isSuperUser) ...[
          ProfileSuperAdminSection(isAr: isAr),
          const SizedBox(height: _sectionGap),
        ],
        ProfileAppearanceSection(isAr: isAr, onShowSnack: _showSnack),
        const SizedBox(height: _sectionGap),
        ProfileNotificationsSection(isAr: isAr, settings: _settings),
        const SizedBox(height: _sectionGap),
        ProfileSecuritySection(
          isAr: isAr,
          settings: _settings,
          onToggleLocation: _toggleLocationPermission,
        ),
        const SizedBox(height: _sectionGap),
        ProfileLinkedAccountsSection(isAr: isAr, onShowSnack: _showSnack),
        const SizedBox(height: _sectionGap),
        ProfileNearbyAlertsSection(isAr: isAr, onShowSnack: _showSnack),
        const SizedBox(height: _sectionGap),
        ProfileSupportSection(
          isAr: isAr,
          feedbackEmail: _feedbackEmail,
          onOpenFeedback: () => _openFeedbackEmail(isAr),
        ),
        const SizedBox(height: 28),
        ProfileLogoutButton(isAr: isAr),
      ],
    );
  }

  // ── Edit profile bottom sheet ─────────────────────────────────────────────
  void _openEditProfileSheet(
    bool isAr,
    String currentName,
    String currentPhone,
  ) {
    final nameController = TextEditingController(text: currentName);
    final phoneController = TextEditingController(text: currentPhone);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    InputDecoration fieldDecoration(String label, IconData icon) {
      OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: c, width: w),
          );
      return InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.cairo(
          fontSize: 13.5,
          color: scheme.onSurface.withValues(alpha: 0.6),
        ),
        prefixIcon: Icon(icon, size: 21),
        filled: true,
        fillColor: scheme.onSurface.withValues(alpha: 0.04),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: border(Colors.transparent),
        enabledBorder: border(Colors.transparent),
        focusedBorder: border(scheme.primary.withValues(alpha: 0.7), 1.4),
      );
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: theme.cardTheme.color ?? scheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (sheetContext) {
        return Consumer(
          builder: (consumerContext, sheetRef, _) {
            final isSubmitting =
                sheetRef.watch(updateProfileControllerProvider).isLoading;

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
                left: 24,
                right: 24,
                top: 12,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Drag handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: scheme.onSurface.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    isAr ? 'تعديل البيانات الشخصية' : 'Edit Profile Details',
                    style: GoogleFonts.cairo(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isAr
                        ? 'حدّث اسمك ورقم هاتفك ليسهل التواصل معك.'
                        : 'Update your name and phone so people can reach you.',
                    style: GoogleFonts.cairo(
                      fontSize: 13,
                      color: scheme.onSurface.withValues(alpha: 0.55),
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: nameController,
                    textInputAction: TextInputAction.next,
                    style: GoogleFonts.cairo(fontSize: 14.5),
                    decoration: fieldDecoration(
                      isAr ? 'الاسم الكامل' : 'Full Name',
                      Icons.person_outline_rounded,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    style: GoogleFonts.cairo(fontSize: 14.5),
                    decoration: fieldDecoration(
                      isAr ? 'رقم الهاتف' : 'Phone Number',
                      Icons.phone_outlined,
                    ),
                  ),
                  const SizedBox(height: 26),
                  ElevatedButton(
                    onPressed: isSubmitting
                        ? null
                        : () async {
                            final success = await sheetRef
                                .read(updateProfileControllerProvider.notifier)
                                .submit(
                                  fullName: nameController.text,
                                  phone: phoneController.text,
                                );
                            if (sheetContext.mounted) {
                              Navigator.of(sheetContext).pop();
                            }
                            if (mounted) {
                              _showSnack(
                                success
                                    ? (isAr
                                        ? 'تم حفظ التعديلات.'
                                        : 'Changes saved.')
                                    : (isAr
                                        ? 'تعذر الحفظ.'
                                        : 'Couldn\'t save changes.'),
                                color: success
                                    ? context.tokens.success
                                    : context.tokens.danger,
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      minimumSize: const Size.fromHeight(54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    child: isSubmitting
                        ? SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: context.tokens.brandOnPrimary,
                            ),
                          )
                        : Text(
                            isAr ? 'حفظ التعديلات' : 'Save Changes',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      nameController.dispose();
      phoneController.dispose();
    });
  }
}

// ── Soft error card with retry ────────────────────────────────────────────────
class _ErrorCard extends StatelessWidget {
  const _ErrorCard({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final danger = context.tokens.danger;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: danger.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Icon(Icons.cloud_off_rounded, size: 34, color: danger),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(
              retryLabel,
              style: GoogleFonts.cairo(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
