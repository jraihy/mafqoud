import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/services/app_feedback.dart';
import 'package:mafqud/core/services/app_settings_store.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/auth/domain/app_user.dart';
import 'package:mafqud/features/posts/presentation/pages/saved_posts_page.dart';
import 'package:mafqud/features/profile/application/profile_providers.dart';
import 'package:mafqud/features/profile/presentation/widgets/profile_header.dart';
import 'package:mafqud/features/profile/presentation/widgets/profile_info_section.dart';
import 'package:mafqud/features/profile/presentation/widgets/profile_reports_section.dart';
import 'package:mafqud/features/profile/presentation/widgets/profile_settings_sections.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

class MafqudProfilePage extends ConsumerStatefulWidget {
  const MafqudProfilePage({super.key});

  @override
  ConsumerState<MafqudProfilePage> createState() => MafqudProfilePageState();
}

class MafqudProfilePageState extends ConsumerState<MafqudProfilePage> {
  bool _showSettings = false;
  final _settings = AppSettingsStore.instance;
  static const _feedbackEmail = 'mahmoudeljraihy@gmail.com';

  // ── Design constants ──────────────────────────────────────────────────────
  static const double _pagePadding = 20;
  static const double _sectionGap = 20;

  void setSettingsVisible(bool visible) {
    if (_showSettings == visible) return;
    setState(() => _showSettings = visible);
  }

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
                  style: GoogleFonts.notoNaskhArabic(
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
      _showSnack(isAr ? 'تم إيقاف الوصول للموقع' : 'Location access disabled');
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
                style: GoogleFonts.notoNaskhArabic(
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
                style: GoogleFonts.notoNaskhArabic(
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
                        style: GoogleFonts.notoNaskhArabic(
                          fontWeight: FontWeight.w700,
                        ),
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
                        style: GoogleFonts.notoNaskhArabic(
                          fontWeight: FontWeight.w800,
                        ),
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
    if (_showSettings) return _buildSettingsPage(isAr);

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(_pagePadding, 12, _pagePadding, 110),
      children: [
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
        profileAsync.when(
          loading: () => const SizedBox.shrink(),
          error: (e, _) => const SizedBox.shrink(),
          data: (profile) => Column(
            children: [
              ProfileInfoSection(
                isAr: isAr,
                email: profile?.email ?? '',
                phone: profile?.phone ?? '',
                profession: profile?.profession ?? '',
                address: profile?.address ?? '',
                education: profile?.education ?? '',
                settings: _settings,
                onEditTap: () {
                  if (profile != null) _openEditProfileSheet(isAr, profile);
                },
                onToggleHidePhone: () async {
                  final next = !_settings.hidePhone;
                  await _settings.setHidePhone(next);
                  final uid =
                      ref.read(supabaseUserStreamProvider).value?.id ??
                      ref.read(authRepositoryProvider).currentUser?.id;
                  if (uid == null) return;
                  try {
                    await ref
                        .read(authRepositoryProvider)
                        .updatePrivacySettings(uid: uid, hidePhone: next);
                    ref.invalidate(currentUserProfileProvider);
                  } catch (_) {
                    await _settings.setHidePhone(!next);
                    if (!mounted) return;
                    _showSnack(
                      isAr
                          ? 'تعذر حفظ إعدادات الخصوصية. حاول مرة أخرى.'
                          : 'Couldn\'t save privacy settings. Please try again.',
                      color: context.tokens.danger,
                    );
                  }
                },
                onToggleHideEmail: () async {
                  final next = !_settings.hideEmail;
                  await _settings.setHideEmail(next);
                  final uid =
                      ref.read(supabaseUserStreamProvider).value?.id ??
                      ref.read(authRepositoryProvider).currentUser?.id;
                  if (uid == null) return;
                  try {
                    await ref
                        .read(authRepositoryProvider)
                        .updatePrivacySettings(uid: uid, hideEmail: next);
                    ref.invalidate(currentUserProfileProvider);
                  } catch (_) {
                    await _settings.setHideEmail(!next);
                    if (!mounted) return;
                    _showSnack(
                      isAr
                          ? 'تعذر حفظ إعدادات الخصوصية. حاول مرة أخرى.'
                          : 'Couldn\'t save privacy settings. Please try again.',
                      color: context.tokens.danger,
                    );
                  }
                },
              ),
              const SizedBox(height: 16),
              _buildSavedReportsCard(context, isAr),
              const SizedBox(height: 20),
              Divider(
                height: 1,
                thickness: 1,
                color: context.tokens.borderSubtle,
              ),
              const SizedBox(height: 16),
              ProfileMyReportsSection(isAr: isAr),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSavedReportsCard(BuildContext context, bool isAr) {
    final theme = Theme.of(context);
    final t = context.tokens;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: theme.dividerColor),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        onTap: () {
          AppFeedback.selection();
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const SavedPostsPage()));
        },
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: t.brandPrimary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.bookmark_rounded, color: t.brandPrimary, size: 20),
        ),
        title: Text(
          isAr ? 'البلاغات المحفوظة' : 'Saved Reports',
          style: GoogleFonts.notoNaskhArabic(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: theme.colorScheme.onSurface,
          ),
        ),
        subtitle: Text(
          isAr
              ? 'عرض ومتابعة البلاغات التي قمت بحفظها'
              : 'View and follow up on your bookmarked reports',
          style: TextStyle(fontSize: 12, color: t.textMuted),
        ),
        trailing: Icon(
          isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
          color: t.textMuted,
          size: 22,
        ),
      ),
    );
  }

  Widget _buildSettingsPage(bool isAr) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setSettingsVisible(false);
      },
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(_pagePadding, 28, _pagePadding, 110),
        children: [
          Text(
            isAr ? 'إعدادات الحساب' : 'Account Settings',
            style: GoogleFonts.notoNaskhArabic(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: context.tokens.textPrimary,
            ),
          ),
          const SizedBox(height: _sectionGap),
          _buildSettingsContent(isAr),
        ],
      ),
    );
  }

  Widget _buildSettingsContent(bool isAr) {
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
        ProfileAccountSecuritySection(isAr: isAr),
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
  void _openEditProfileSheet(bool isAr, AppUser profile) {
    final phoneController = TextEditingController(text: profile.phone);
    final emailController = TextEditingController(text: profile.email);
    final professionController = TextEditingController(
      text: profile.profession,
    );
    final addressController = TextEditingController(text: profile.address);
    final educationController = TextEditingController(text: profile.education);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    InputDecoration fieldDecoration(String label, IconData icon) {
      OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c, width: w),
      );
      return InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.notoNaskhArabic(
          fontSize: 13.5,
          color: scheme.onSurface.withValues(alpha: 0.6),
        ),
        prefixIcon: Icon(icon, size: 21),
        filled: true,
        fillColor: scheme.onSurface.withValues(alpha: 0.04),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: border(Colors.transparent),
        enabledBorder: border(Colors.transparent),
        focusedBorder: border(scheme.primary.withValues(alpha: 0.7), 1.4),
      );
    }

    Widget textField(
      TextEditingController controller,
      String label,
      IconData icon, {
      TextInputType keyboardType = TextInputType.text,
      bool autocorrect = true,
    }) {
      return TextField(
        controller: controller,
        keyboardType: keyboardType,
        autocorrect: autocorrect,
        textInputAction: TextInputAction.next,
        style: GoogleFonts.notoNaskhArabic(fontSize: 14.5),
        decoration: fieldDecoration(label, icon),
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
        String? sheetError;
        return StatefulBuilder(
          builder: (statefulCtx, setSheetState) {
            return Consumer(
              builder: (consumerContext, sheetRef, _) {
                final isSubmitting = sheetRef
                    .watch(updateProfileControllerProvider)
                    .isLoading;

                return Padding(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.viewInsetsOf(sheetContext).bottom + 24,
                    left: 24,
                    right: 24,
                    top: 12,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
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
                          isAr
                              ? 'تعديل البيانات الشخصية'
                              : 'Edit Profile Details',
                          style: GoogleFonts.notoNaskhArabic(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isAr
                              ? 'حدّث بيانات التواصل والعمل والدراسة. تغيير البريد يتطلب التأكيد.'
                              : 'Update your contact, work, and education details. Email changes require confirmation.',
                          style: GoogleFonts.notoNaskhArabic(
                            fontSize: 13,
                            color: scheme.onSurface.withValues(alpha: 0.55),
                          ),
                        ),
                        const SizedBox(height: 24),
                        textField(
                          phoneController,
                          isAr ? 'رقم الهاتف' : 'Phone Number',
                          Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                        ),
                        const SizedBox(height: 14),
                        textField(
                          emailController,
                          isAr ? 'البريد الإلكتروني' : 'Email',
                          Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                        ),
                        const SizedBox(height: 14),
                        textField(
                          professionController,
                          isAr
                              ? 'المهنة أو الوظيفة'
                              : 'Profession or occupation',
                          Icons.work_outline_rounded,
                        ),
                        const SizedBox(height: 14),
                        textField(
                          addressController,
                          isAr ? 'العنوان' : 'Address',
                          Icons.location_on_outlined,
                        ),
                        const SizedBox(height: 14),
                        textField(
                          educationController,
                          isAr ? 'المؤهل الدراسي' : 'Education',
                          Icons.school_outlined,
                        ),
                        if (sheetError != null) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.danger.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.error_outline_rounded,
                                  color: tokens.danger,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    sheetError!,
                                    style: GoogleFonts.notoNaskhArabic(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: tokens.danger,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 26),
                        ElevatedButton(
                          onPressed: isSubmitting
                              ? null
                              : () async {
                                  final email = emailController.text
                                      .trim()
                                      .toLowerCase();
                                  final currentEmail = profile.email
                                      .trim()
                                      .toLowerCase();
                                  final emailChanged = email != currentEmail;
                                  if (emailChanged &&
                                      !RegExp(
                                        r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                      ).hasMatch(email)) {
                                    setSheetState(
                                      () => sheetError = isAr
                                          ? 'أدخل بريدًا إلكترونيًا صحيحًا.'
                                          : 'Enter a valid email address.',
                                    );
                                    return;
                                  }

                                  setSheetState(() => sheetError = null);

                                  final success = await sheetRef
                                      .read(
                                        updateProfileControllerProvider
                                            .notifier,
                                      )
                                      .submit(
                                        phone: phoneController.text,
                                        profession: professionController.text,
                                        address: addressController.text,
                                        education: educationController.text,
                                      );
                                  if (!sheetContext.mounted) return;
                                  if (!success) {
                                    setSheetState(
                                      () => sheetError = isAr
                                          ? 'تعذر حفظ البيانات الشخصية.'
                                          : 'Couldn\'t save personal details.',
                                    );
                                    return;
                                  }

                                  var message = isAr
                                      ? 'تم حفظ التعديلات.'
                                      : 'Changes saved.';
                                  var messageColor = tokens.success;
                                  if (emailChanged) {
                                    final emailFailure = await sheetRef
                                        .read(
                                          updateProfileControllerProvider
                                              .notifier,
                                        )
                                        .requestEmailChange(email);
                                    if (!sheetContext.mounted) return;
                                    if (emailFailure == null) {
                                      message = isAr
                                          ? 'تم حفظ البيانات وإرسال رابط تأكيد البريد الجديد.'
                                          : 'Details saved; a confirmation link was sent to the new email.';
                                    } else {
                                      setSheetState(
                                        () => sheetError = isAr
                                            ? 'تم حفظ باقي البيانات، لكن تعذر تغيير البريد: ${emailFailure.message(isAr)}'
                                            : 'Other details were saved, but email change failed: ${emailFailure.message(isAr)}',
                                      );
                                      return;
                                    }
                                  }

                                  if (sheetContext.mounted) {
                                    Navigator.of(sheetContext).pop();
                                  }
                                  if (mounted) {
                                    _showSnack(message, color: messageColor);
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
                                    color: tokens.brandOnPrimary,
                                  ),
                                )
                              : Text(
                                  isAr ? 'حفظ التعديلات' : 'Save Changes',
                                  style: GoogleFonts.notoNaskhArabic(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    ).whenComplete(() {
      phoneController.dispose();
      emailController.dispose();
      professionController.dispose();
      addressController.dispose();
      educationController.dispose();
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
            style: GoogleFonts.notoNaskhArabic(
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
              style: GoogleFonts.notoNaskhArabic(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
