import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mafqud/core/models/report_post.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/providers/theme_mode_controller.dart';
import 'package:mafqud/core/services/app_feedback.dart';
import 'package:mafqud/core/services/push_notifications_service.dart';
import 'package:mafqud/core/services/app_settings_store.dart';
import 'package:mafqud/core/services/auth_session.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';
import 'package:mafqud/core/theme/app_dimens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/communities/application/communities_providers.dart';
import 'package:mafqud/features/posts/application/posts_providers.dart';
import 'package:mafqud/features/posts/presentation/widgets/post_card.dart';
import 'package:mafqud/features/posts/presentation/widgets/post_card_skeleton.dart';
import 'package:mafqud/features/profile/application/profile_providers.dart';
import 'package:mafqud/features/settings/presentation/pages/help_center_page.dart';
import 'package:mafqud/features/settings/presentation/pages/privacy_policy_page.dart';
import 'package:mafqud/features/profile/presentation/pages/account_security_page.dart';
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

  @override
  void initState() {
    super.initState();
    // AppSettingsStore still owns notifications/sound/location/hide-*
    // (unrelated to the Riverpod theme/locale cutover), so this screen
    // listens directly for those specific toggles' switch state.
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

  Future<void> _changeAvatar(bool isAr) async {
    HapticFeedback.selectionClick();
    final theme = Theme.of(context);
    final picker = ImagePicker();

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: theme.cardTheme.color ?? theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 20), decoration: BoxDecoration(color: theme.dividerColor, borderRadius: BorderRadius.circular(2))),
                Text(isAr ? 'تغيير صورة الملف الشخصي' : 'Change Profile Picture', style: GoogleFonts.cairo(fontSize: 17, fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface)),
                const SizedBox(height: 18),
                _imageSourceTile(icon: Icons.photo_library_outlined, title: isAr ? 'اختيار من المعرض' : 'Choose from Gallery', onTap: () => Navigator.pop(context, ImageSource.gallery)),
                const SizedBox(height: 10),
                _imageSourceTile(icon: Icons.photo_camera_outlined, title: isAr ? 'التقاط صورة جديدة' : 'Take a Photo', onTap: () => Navigator.pop(context, ImageSource.camera)),
              ],
            ),
          ),
        );
      },
    );
    if (source == null || !mounted) return;

    final picked = await picker.pickImage(source: source, maxWidth: 1024, maxHeight: 1024, imageQuality: 85);
    if (picked == null || !mounted) return;

    final success = await ref.read(updateProfileControllerProvider.notifier).submit(newAvatar: File(picked.path));
    if (!mounted) return;
    _showSnack(
      success ? (isAr ? 'تم تحديث صورة الملف الشخصي بنجاح!' : 'Profile photo updated successfully!') : (isAr ? 'تعذر رفع الصورة.' : 'Couldn\'t upload the photo.'),
      color: success ? context.tokens.success : context.tokens.danger,
    );
  }

  Widget _imageSourceTile({required IconData icon, required String title, required VoidCallback onTap}) {
    final t = context.tokens;
    return Material(
      color: Colors.transparent,
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        tileColor: t.brandPrimary.withValues(alpha: 0.08),
        leading: Icon(icon, color: t.brandPrimary),
        title: Text(title, style: GoogleFonts.cairo(fontWeight: FontWeight.w700, color: t.textPrimary)),
      ),
    );
  }

  void _openEditProfile(bool isAr, String currentName, String currentPhone) {
    final nameController = TextEditingController(text: currentName);
    final phoneController = TextEditingController(text: currentPhone);
    final theme = Theme.of(context);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.cardTheme.color ?? theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setInnerState) {
            final isSubmitting = ref.watch(updateProfileControllerProvider).isLoading;
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20, left: 20, right: 20, top: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(isAr ? 'تعديل البيانات الشخصية' : 'Edit Profile Details', style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface)),
                  const SizedBox(height: AppSpacing.lg),
                  TextField(controller: nameController, style: GoogleFonts.cairo(fontSize: 14), decoration: InputDecoration(labelText: isAr ? 'الاسم الكامل' : 'Full Name', prefixIcon: const Icon(Icons.person_outline))),
                  const SizedBox(height: AppSpacing.md),
                  TextField(controller: phoneController, keyboardType: TextInputType.phone, style: GoogleFonts.cairo(fontSize: 14), decoration: InputDecoration(labelText: isAr ? 'رقم الهاتف' : 'Phone Number', prefixIcon: const Icon(Icons.phone_outlined))),
                  const SizedBox(height: AppSpacing.xl),
                  ElevatedButton(
                    onPressed: isSubmitting
                        ? null
                        : () async {
                            HapticFeedback.mediumImpact();
                            final success = await ref
                                .read(updateProfileControllerProvider.notifier)
                                .submit(fullName: nameController.text, phone: phoneController.text);
                            if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                            if (mounted) {
                              _showSnack(
                                success ? (isAr ? 'تم حفظ التعديلات.' : 'Changes saved.') : (isAr ? 'تعذر الحفظ.' : 'Couldn\'t save changes.'),
                                color: success ? context.tokens.success : context.tokens.danger,
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    child: isSubmitting
                        ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: context.tokens.brandOnPrimary))
                        : Text(isAr ? 'حفظ التعديلات' : 'Save Changes', style: GoogleFonts.cairo(fontWeight: FontWeight.w800, fontSize: 15)),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showSnack(String message, {Color? color}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.cairo(fontWeight: FontWeight.w700)),
        backgroundColor: color ?? context.tokens.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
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
        _showSnack(isAr ? 'تم السماح بالوصول للموقع' : 'Location access granted');
      } else if (status.isPermanentlyDenied) {
        await _settings.setLocation(false);
        if (!mounted) return;
        final open = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(isAr ? 'إذن الموقع مطلوب' : 'Location permission needed', style: GoogleFonts.cairo(fontWeight: FontWeight.w800)),
            content: Text(isAr ? 'الإذن مرفوض بشكل دائم. افتح إعدادات النظام لتفعيله.' : 'Permission permanently denied. Open system settings to enable.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: Text(isAr ? 'إلغاء' : 'Cancel')),
              ElevatedButton(onPressed: () => Navigator.pop(context, true), child: Text(isAr ? 'فتح الإعدادات' : 'Open settings')),
            ],
          ),
        );
        if (open == true) await openAppSettings();
      } else {
        await _settings.setLocation(false);
        if (!mounted) return;
        _showSnack(isAr ? 'لم يتم منح إذن الموقع' : 'Location permission not granted', color: context.tokens.danger);
      }
    } else {
      await _settings.setLocation(false);
      _showSnack(isAr ? 'تم إيقاف الوصول للموقع' : 'Location access disabled');
    }
  }

  Future<void> _openFeedbackEmail(bool isAr) async {
    final uri = Uri(scheme: 'mailto', path: _feedbackEmail, queryParameters: {'subject': 'ملاحظات تطبيق مفقود | Mafqud App Feedback'});
    try {
      final launched = await launchUrl(uri);
      if (!launched) {
        _showSnack(isAr ? 'البريد الرسمي للتواصل: $_feedbackEmail' : 'Contact Email: $_feedbackEmail');
      }
    } catch (_) {
      _showSnack(isAr ? 'البريد الرسمي للتواصل: $_feedbackEmail' : 'Contact Email: $_feedbackEmail');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final profileAsync = ref.watch(currentUserProfileProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        profileAsync.when(
          loading: () => const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: Center(child: CircularProgressIndicator())),
          error: (e, _) => Padding(padding: const EdgeInsets.symmetric(vertical: 20), child: Text(isAr ? 'تعذر تحميل الملف الشخصي.' : 'Couldn\'t load your profile.')),
          data: (profile) => _buildHeader(
            isAr,
            profile?.fullName ?? '',
            profile?.photoUrl,
            profile?.isVerified ?? false,
            profile?.isSuperUser ?? false,
          ),
        ),
        const SizedBox(height: 18),
        _buildTabSwitcher(isAr),
        const SizedBox(height: 18),
        if (_selectedTab == 0)
          profileAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (e, _) => const SizedBox.shrink(),
            data: (profile) => Column(
              children: [
                _buildStatsSection(isAr),
                const SizedBox(height: 18),
                _buildInfoSection(isAr, profile?.fullName ?? '', profile?.email ?? '', profile?.phone ?? ''),
                const SizedBox(height: 18),
                _buildMyReportsSection(isAr),
              ],
            ),
          )
        else if (_selectedTab == 1)
          _buildSavedReportsSection(isAr)
        else ...[
          if (ref.watch(currentUserProfileProvider).value?.isSuperUser == true) ...[
            _buildSuperAdminSection(isAr),
            const SizedBox(height: 16),
          ],
          _buildAppearanceSection(isAr),
          const SizedBox(height: 16),
          _buildNotificationsSection(isAr),
          const SizedBox(height: 16),
          _buildSecuritySection(isAr),
          const SizedBox(height: 16),
          _buildLinkedAccountsSection(isAr),
          const SizedBox(height: 16),
          _buildNearbyAlertsSection(isAr),
          const SizedBox(height: 16),
          _buildSupportSection(isAr),
          const SizedBox(height: 24),
          _buildLogoutButton(isAr),
        ],
      ],
    );
  }

  Widget _buildHeader(bool isAr, String name, String? photoUrl, bool isVerified, bool isSuperAdmin) {
    final t = context.tokens;
    final displayName = name.isNotEmpty ? name : (isAr ? 'مستخدم جديد' : 'New User');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(gradient: t.brandGradient, borderRadius: BorderRadius.circular(28), boxShadow: [BoxShadow(color: t.brandPrimary.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8))]),
      child: Row(
        children: [
          Stack(
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(shape: BoxShape.circle, gradient: t.brandGradient, boxShadow: [BoxShadow(color: t.brandPrimary.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 6))]),
                child: Padding(
                  padding: const EdgeInsets.all(3.5),
                  child: Container(
                    decoration: BoxDecoration(
                      color: t.surfaceCard,
                      shape: BoxShape.circle,
                      image: (photoUrl != null && photoUrl.isNotEmpty) ? DecorationImage(image: NetworkImage(photoUrl), fit: BoxFit.cover) : null,
                    ),
                    child: (photoUrl == null || photoUrl.isEmpty) ? Icon(Icons.person_rounded, color: t.brandPrimary, size: 52) : null,
                  ),
                ),
              ),
              Positioned(top: 2, right: 2, child: Container(width: 16, height: 16, decoration: BoxDecoration(color: t.success, shape: BoxShape.circle, border: Border.all(color: t.surfaceCard, width: 2.5)))),
              Positioned(
                bottom: 0,
                left: 0,
                child: GestureDetector(
                  onTap: () => _changeAvatar(isAr),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(color: t.surfaceCard, shape: BoxShape.circle, boxShadow: [BoxShadow(color: t.shadow.withValues(alpha: 0.25), blurRadius: 6, offset: const Offset(0, 2))]),
                    child: Icon(Icons.camera_alt_rounded, color: t.brandPrimary, size: 16),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(displayName, style: GoogleFonts.cairo(fontSize: 21, fontWeight: FontWeight.w900, color: t.textOnBrand, height: 1.2), maxLines: 1, overflow: TextOverflow.ellipsis)),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => _openEditProfile(isAr, name, ref.read(currentUserProfileProvider).value?.phone ?? ''),
                      child: Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: t.brandOnPrimary.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(10)), child: Icon(Icons.edit_rounded, color: t.brandOnPrimary, size: 16)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: t.brandOnPrimary.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(16)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isSuperAdmin
                            ? Icons.shield_rounded
                            : (isVerified ? Icons.verified_rounded : Icons.person_outline_rounded),
                        size: 14,
                        color: t.brandOnPrimary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isSuperAdmin
                            ? (isAr ? 'المشرف العام (Super Admin)' : 'Super Admin')
                            : (isVerified ? (isAr ? 'حساب موثق' : 'Verified Member') : (isAr ? 'عضو المجتمع' : 'Community member')),
                        style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.w700, color: t.brandOnPrimary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabSwitcher(bool isAr) {
    final theme = Theme.of(context);
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: theme.cardTheme.color ?? theme.colorScheme.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: theme.dividerColor)),
      child: Row(
        children: [
          Expanded(child: _tabButton(0, Icons.campaign_rounded, isAr ? 'بلاغاتي' : 'My Reports', t)),
          Expanded(child: _tabButton(1, Icons.bookmark_rounded, isAr ? 'محفوظاتي' : 'Saved', t)),
          Expanded(child: _tabButton(2, Icons.settings_rounded, isAr ? 'الإعدادات' : 'Settings', t)),
        ],
      ),
    );
  }

  Widget _tabButton(int index, IconData icon, String label, AppColorTokens t) {
    final selected = _selectedTab == index;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _selectedTab = index);
      },
      child: AnimatedContainer(
        duration: AppMotion.fast,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(color: selected ? t.brandPrimary : null, borderRadius: BorderRadius.circular(16)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: selected ? t.brandOnPrimary : t.textMuted),
            const SizedBox(width: 8),
            Text(label, style: GoogleFonts.cairo(fontSize: 13, fontWeight: selected ? FontWeight.w800 : FontWeight.w600, color: selected ? t.brandOnPrimary : t.textMuted)),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsSection(bool isAr) {
    final myPosts = ref.watch(myPostsProvider).value ?? const <ReportPost>[];
    final joinedCount = ref.watch(joinedCommunityIdsProvider).value?.length ?? 0;
    final likesReceived = myPosts.fold<int>(0, (acc, p) => acc + p.likesCount);

    return Row(
      children: [
        Expanded(child: _statCard('${myPosts.length}', isAr ? 'بلاغاتي' : 'My Reports', Icons.report_outlined, context.tokens.statusUrgentContainer, context.tokens.statusUrgent)),
        const SizedBox(width: 10),
        Expanded(child: _statCard('$joinedCount', isAr ? 'المجتمعات' : 'Communities', Icons.groups_outlined, context.tokens.statusFoundContainer, context.tokens.success)),
        const SizedBox(width: 10),
        Expanded(child: _statCard('$likesReceived', isAr ? 'إعجابات' : 'Likes', Icons.favorite_outline, context.tokens.brandPrimary.withValues(alpha: 0.12), context.tokens.brandPrimary)),
      ],
    );
  }

  Widget _statCard(String value, String label, IconData icon, Color bg, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(value, style: GoogleFonts.cairo(fontSize: 20, fontWeight: FontWeight.w900, color: color)),
          Text(label, style: GoogleFonts.cairo(fontSize: 11, color: color.withValues(alpha: 0.85), fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _buildInfoSection(bool isAr, String name, String email, String phone) {
    final theme = Theme.of(context);
    final t = context.tokens;

    return Container(
      decoration: BoxDecoration(color: theme.cardTheme.color ?? theme.colorScheme.surface, borderRadius: BorderRadius.circular(22), border: Border.all(color: theme.dividerColor)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Row(
              children: [
                Icon(Icons.person_outline_rounded, color: t.brandPrimary, size: 20),
                const SizedBox(width: 8),
                Text(isAr ? 'البيانات الشخصية' : 'Personal Details', style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface)),
                const Spacer(),
                GestureDetector(
                  onTap: () => _openEditProfile(isAr, name, phone),
                  child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: t.brandPrimary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: Text(isAr ? 'تعديل' : 'Edit', style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.w700, color: t.brandPrimary))),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: theme.dividerColor),
          _infoTile(isAr ? 'الاسم الكامل' : 'Full Name', name.isEmpty ? (isAr ? 'لم يُضف بعد' : 'Not added yet') : name, Icons.badge_outlined, isLast: false),
          _infoTile(
            isAr ? 'البريد الإلكتروني' : 'Email',
            _settings.hideEmail ? (isAr ? 'مخفي عن الآخرين' : 'Hidden from public') : (email.isEmpty ? (isAr ? 'لم يُضف بعد' : 'Not added yet') : email),
            Icons.email_outlined,
            isLast: false,
            showToggle: email.isNotEmpty,
            hidden: _settings.hideEmail,
            onToggle: () => _settings.setHideEmail(!_settings.hideEmail),
          ),
          _infoTile(
            isAr ? 'رقم الهاتف' : 'Phone Number',
            _settings.hidePhone ? (isAr ? 'مخفي عن الآخرين' : 'Hidden from public') : (phone.isEmpty ? (isAr ? 'لم يُضف بعد' : 'Not added yet') : phone),
            Icons.phone_outlined,
            isLast: true,
            showToggle: phone.isNotEmpty,
            hidden: _settings.hidePhone,
            onToggle: () => _settings.setHidePhone(!_settings.hidePhone),
          ),
        ],
      ),
    );
  }

  Widget _infoTile(String label, String value, IconData icon, {required bool isLast, bool showToggle = false, bool hidden = false, VoidCallback? onToggle}) {
    final theme = Theme.of(context);
    final t = context.tokens;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(width: 38, height: 38, decoration: BoxDecoration(color: t.brandPrimary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: t.brandPrimary, size: 19)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: TextStyle(fontSize: 11, color: t.textMuted, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 2),
                    Text(value, style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface)),
                  ],
                ),
              ),
              if (showToggle && onToggle != null)
                GestureDetector(
                  onTap: onToggle,
                  child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: t.brandPrimary.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)), child: Icon(hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: t.brandPrimary, size: 18)),
                ),
            ],
          ),
        ),
        if (!isLast) Divider(height: 1, indent: 64, color: theme.dividerColor),
      ],
    );
  }

  Widget _buildMyReportsSection(bool isAr) {
    final theme = Theme.of(context);
    final t = context.tokens;
    final myPostsAsync = ref.watch(myPostsProvider);

    return myPostsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: PostCardSkeleton(),
      ),
      error: (e, _) => Center(child: Text(isAr ? 'تعذر تحميل بلاغاتك.' : 'Couldn\'t load your reports.')),
      data: (posts) {
        if (posts.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: theme.cardTheme.color ?? theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: theme.dividerColor),
            ),
            child: Column(
              children: [
                Icon(Icons.inbox_outlined, size: 48, color: t.textMuted.withValues(alpha: 0.5)),
                const SizedBox(height: 12),
                Text(
                  isAr ? 'لم تنشر أي بلاغ بعد' : 'No reports submitted yet',
                  style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface),
                ),
                const SizedBox(height: 6),
                Text(
                  isAr ? 'عند نشر بلاغ عن مفقود أو موجود، ستتمكن من إدارته ومتابعة حالته هنا.' : 'When you post a lost or found report, you can manage and track it here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: t.textMuted, height: 1.5),
                ),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Text(
                isAr ? 'جميع بلاغاتي (${posts.length})' : 'All My Reports (${posts.length})',
                style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w800, color: t.textPrimary),
              ),
            ),
            ...posts.map((post) => PostCard(post: post, heroTagPrefix: 'profile-my')),
          ],
        );
      },
    );
  }

  Widget _buildSavedReportsSection(bool isAr) {
    final t = context.tokens;
    final savedIds = ref.watch(savedPostIdsProvider);

    return savedIds.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: PostCardSkeleton(),
      ),
      error: (err, stack) => Center(child: Text(isAr ? 'تعذر تحميل المحفوظات.' : 'Couldn’t load saved reports.')),
      data: (ids) {
        final posts = ids
            .map((id) => ref.watch(postByIdProvider(id)).value)
            .whereType<ReportPost>()
            .toList();

        if (ids.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: t.surfaceCard,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: t.borderSubtle),
            ),
            child: Column(
              children: [
                Icon(Icons.bookmark_border_rounded, size: 48, color: t.textMuted.withValues(alpha: 0.5)),
                const SizedBox(height: 12),
                Text(
                  isAr ? 'لا توجد بلاغات محفوظة بعد' : 'No saved reports yet',
                  style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.w800, color: t.textPrimary),
                ),
                const SizedBox(height: 6),
                Text(
                  isAr ? 'يمكنك حفظ أي بلاغ ترغب بمتابعته لاحقاً عبر زر الحفظ في تفاصيل البلاغ.' : 'You can bookmark reports to track them later using the save button.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: t.textMuted, height: 1.5),
                ),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Text(
                isAr ? 'المحفوظات (${ids.length})' : 'Saved Reports (${ids.length})',
                style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w800, color: t.textPrimary),
              ),
            ),
            ...posts.map((post) => PostCard(post: post, heroTagPrefix: 'profile-saved')),
          ],
        );
      },
    );
  }

  Widget _buildSettingsCard({ThemeData? theme, required List<Widget> children}) {
    final t = context.tokens;
    return Material(
      color: t.surfaceCard,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: t.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _buildSuperAdminSection(bool isAr) {
    final theme = Theme.of(context);
    final t = context.tokens;

    return _buildSettingsCard(
      theme: theme,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Row(
            children: [
              Icon(Icons.admin_panel_settings_rounded, color: t.statusWarning, size: 20),
              const SizedBox(width: 8),
              Text(
                isAr ? 'لوحة تحكم المشرف العام' : 'Super Admin Panel',
                style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface),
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
                        isAr ? 'حساب بصلاحيات سوبر يوزر (Super Admin)' : 'Super Admin Account Active',
                        style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isAr
                            ? 'يمتلك هذا الحساب الصلاحية الكاملة لاستعراض ومعالجة كافة البلاغات، حظر المخالفين، وحذف أي منشورات مخالفة مباشرة على مستوى السيرفر.'
                            : 'This account has full privileges to review and resolve reports, ban bad actors, and delete violating posts across the platform.',
                        style: GoogleFonts.cairo(fontSize: 11.5, height: 1.5, color: t.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAppearanceSection(bool isAr) {
    final theme = Theme.of(context);
    final t = context.tokens;
    final themeMode = ref.watch(themeModeControllerProvider);
    final locale = ref.watch(localeControllerProvider);
    final isDark = themeMode == ThemeMode.dark;

    return _buildSettingsCard(
      theme: theme,
      children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 10), child: Row(children: [Icon(Icons.palette_outlined, color: t.brandPrimary, size: 20), const SizedBox(width: 8), Text(isAr ? 'المظهر واللغة' : 'Appearance & Language', style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface))])),
        Divider(height: 1, color: theme.dividerColor),
        SwitchListTile(
          value: isDark,
          onChanged: (val) {
            AppFeedback.selection();
            ref.read(themeModeControllerProvider.notifier).setDarkMode(val);
            _showSnack(val ? (isAr ? 'تم تفعيل الوضع الداكن' : 'Dark mode enabled') : (isAr ? 'تم تفعيل الوضع الفاتح' : 'Light mode enabled'));
          },
          title: Text(isAr ? 'الوضع الداكن' : 'Dark Mode', style: GoogleFonts.cairo(fontWeight: FontWeight.w700, fontSize: 14)),
          subtitle: Text(isAr ? 'تغيير سمة التطبيق بين الفاتح والداكن' : 'Toggle between light and dark theme', style: TextStyle(fontSize: 11, color: t.textMuted)),
          secondary: Container(width: 38, height: 38, decoration: BoxDecoration(color: t.brandPrimary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: Icon(isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded, color: t.brandPrimary, size: 19)),
        ),
        Divider(height: 1, indent: 64, color: theme.dividerColor),
        ListTile(
          leading: Container(width: 38, height: 38, decoration: BoxDecoration(color: t.brandPrimary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: Icon(Icons.language_rounded, color: t.brandPrimary, size: 19)),
          title: Text(isAr ? 'لغة التطبيق' : 'App Language', style: GoogleFonts.cairo(fontWeight: FontWeight.w700, fontSize: 14)),
          subtitle: Text(locale.languageCode == 'ar' ? 'العربية' : 'English', style: TextStyle(fontSize: 11, color: t.textMuted)),
          trailing: PopupMenuButton<String>(
            onSelected: (lang) {
              AppFeedback.selection();
              ref.read(localeControllerProvider.notifier).setLocale(lang);
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'ar', child: Row(children: [Text(context.l10n.flagArabic), const SizedBox(width: 8), Text(context.l10n.arabicLang, style: GoogleFonts.cairo())])),
              PopupMenuItem(value: 'en', child: Row(children: [Text(context.l10n.flagEnglish), const SizedBox(width: 8), Text(context.l10n.englishLang, style: GoogleFonts.cairo())])),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: t.brandPrimary.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14), border: Border.all(color: t.brandPrimary.withValues(alpha: 0.2))),
              child: Row(mainAxisSize: MainAxisSize.min, children: [Text(locale.languageCode == 'ar' ? 'العربية' : 'English', style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.w700, color: t.brandPrimary)), Icon(Icons.arrow_drop_down_rounded, color: t.brandPrimary, size: 18)]),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNotificationsSection(bool isAr) {
    final theme = Theme.of(context);
    final t = context.tokens;
    return _buildSettingsCard(
      theme: theme,
      children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 10), child: Row(children: [Icon(Icons.notifications_active_outlined, color: t.brandPrimary, size: 20), const SizedBox(width: 8), Text(isAr ? 'الإشعارات والأصوات' : 'Notifications & Sound', style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface))])),
        Divider(height: 1, color: theme.dividerColor),
        SwitchListTile(
          value: _settings.notificationsEnabled,
          onChanged: (val) async {
            AppFeedback.selection();
            final effective = await PushNotificationsService.instance.setEnabled(val);
            await _settings.setNotifications(effective);
            if (val && !effective && mounted) {
              final isAr = _settings.isArabic;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isAr
                        ? 'لم يتم تفعيل الإشعارات. اسمح بها من إعدادات النظام ثم حاول مرة أخرى.'
                        : 'Notifications were not enabled. Allow them in system settings and try again.',
                  ),
                ),
              );
            }
          },
          title: Text(isAr ? 'إشعارات البلاغات والتحديثات' : 'Report Notifications', style: GoogleFonts.cairo(fontWeight: FontWeight.w700, fontSize: 14)),
          subtitle: Text(isAr ? 'تنبيهات عند إضافة بلاغات أو تعليقات' : 'Alerts for reports & comments', style: TextStyle(fontSize: 11, color: t.textMuted)),
          secondary: Container(width: 38, height: 38, decoration: BoxDecoration(color: t.brandPrimary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: Icon(Icons.notifications_outlined, color: t.brandPrimary, size: 19)),
        ),
        Divider(height: 1, indent: 64, color: theme.dividerColor),
        SwitchListTile(
          value: _settings.soundVibrationEnabled,
          onChanged: (val) async {
            await _settings.setSoundVibration(val);
            if (val) AppFeedback.medium();
          },
          title: Text(isAr ? 'الصوت والاهتزاز' : 'Sound & Vibration', style: GoogleFonts.cairo(fontWeight: FontWeight.w700, fontSize: 14)),
          subtitle: Text(isAr ? 'تأثيرات صوتية واهتزاز تفاعلي' : 'Haptic feedback and sound effects', style: TextStyle(fontSize: 11, color: t.textMuted)),
          secondary: Container(width: 38, height: 38, decoration: BoxDecoration(color: t.brandPrimary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: Icon(Icons.volume_up_outlined, color: t.brandPrimary, size: 19)),
        ),
        Divider(height: 1, indent: 64, color: theme.dividerColor),
        SwitchListTile(
          value: _settings.emailDigestEnabled,
          onChanged: (val) async {
            AppFeedback.selection();
            await _settings.setEmailDigest(val);
          },
          title: Text(isAr ? 'ملخص البريد الأسبوعي' : 'Weekly Email Digest', style: GoogleFonts.cairo(fontWeight: FontWeight.w700, fontSize: 14)),
          subtitle: Text(isAr ? 'استلام ملخص بالإحصائيات والبلاغات' : 'Receive weekly digest of reports', style: TextStyle(fontSize: 11, color: t.textMuted)),
          secondary: Container(width: 38, height: 38, decoration: BoxDecoration(color: t.brandPrimary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: Icon(Icons.mark_email_unread_outlined, color: t.brandPrimary, size: 19)),
        ),
      ],
    );
  }

  Widget _buildSecuritySection(bool isAr) {
    final theme = Theme.of(context);
    final t = context.tokens;
    return _buildSettingsCard(
      theme: theme,
      children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 10), child: Row(children: [Icon(Icons.security_outlined, color: t.brandPrimary, size: 20), const SizedBox(width: 8), Text(isAr ? 'الأمان والموقع الجغرافي' : 'Security & Location', style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface))])),
        Divider(height: 1, color: theme.dividerColor),
        SwitchListTile(
          value: _settings.locationEnabled,
          onChanged: (val) => _toggleLocationPermission(val, isAr),
          title: Text(isAr ? 'خدمة تحديد الموقع GPS' : 'GPS Location Access', style: GoogleFonts.cairo(fontWeight: FontWeight.w700, fontSize: 14)),
          subtitle: Text(isAr ? 'تسهيل تحديد أماكن المفقودات على الخريطة' : 'Help pinpoint missing locations on map', style: TextStyle(fontSize: 11, color: t.textMuted)),
          secondary: Container(width: 38, height: 38, decoration: BoxDecoration(color: t.brandPrimary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: Icon(Icons.my_location_rounded, color: t.brandPrimary, size: 19)),
        ),
      ],
    );
  }

  Widget _buildLinkedAccountsSection(bool isAr) {
    final theme = Theme.of(context);
    final t = context.tokens;
    final authRepo = ref.watch(authRepositoryProvider);
    final googleLinked = authRepo.hasGoogleLinked;
    final isBusy = ref.watch(linkedAccountsControllerProvider).isLoading;

    return _buildSettingsCard(
      theme: theme,
      children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 10), child: Row(children: [Icon(Icons.link_rounded, color: t.brandPrimary, size: 20), const SizedBox(width: 8), Text(isAr ? 'الحسابات المرتبطة' : 'Linked Accounts', style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface))])),
        Divider(height: 1, color: theme.dividerColor),
        ListTile(
          leading: Container(width: 38, height: 38, decoration: BoxDecoration(color: t.brandPrimary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.g_mobiledata_rounded, size: 22)),
          title: Text(context.l10n.google, style: GoogleFonts.cairo(fontWeight: FontWeight.w700, fontSize: 14)),
          subtitle: Text(
            googleLinked ? (isAr ? 'يمكنك تسجيل الدخول بحساب Google' : 'You can sign in with Google') : (isAr ? 'غير مرتبط' : 'Not linked'),
            style: TextStyle(fontSize: 11, color: t.textMuted),
          ),
          trailing: isBusy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : TextButton(
                  onPressed: () => googleLinked ? _unlinkGoogle(isAr) : _linkGoogle(isAr),
                  child: Text(
                    googleLinked ? (isAr ? 'إلغاء الربط' : 'Unlink') : (isAr ? 'ربط' : 'Link'),
                    style: TextStyle(color: googleLinked ? t.danger : t.brandPrimary, fontWeight: FontWeight.w700),
                  ),
                ),
        ),
      ],
    );
  }

  Future<void> _linkGoogle(bool isAr) async {
    HapticFeedback.selectionClick();
    final failure = await ref.read(linkedAccountsControllerProvider.notifier).linkGoogle();
    if (!mounted) return;
    if (failure == null) {
      _showSnack(isAr ? 'تم ربط حساب Google بنجاح.' : 'Google account linked successfully.');
    } else {
      _showSnack(failure.message(isAr), color: context.tokens.danger);
    }
  }

  Future<void> _unlinkGoogle(bool isAr) async {
    HapticFeedback.selectionClick();
    final failure = await ref.read(linkedAccountsControllerProvider.notifier).unlinkGoogle();
    if (!mounted) return;
    if (failure == null) {
      _showSnack(isAr ? 'تم إلغاء ربط حساب Google.' : 'Google account unlinked.');
    } else {
      _showSnack(failure.message(isAr), color: context.tokens.danger);
    }
  }

  Widget _buildNearbyAlertsSection(bool isAr) {
    final theme = Theme.of(context);
    final t = context.tokens;
    final profile = ref.watch(currentUserProfileProvider).value;
    final enabled = profile?.nearbyAlertsEnabled ?? false;
    final radius = profile?.notifyRadiusKm ?? 10;
    final hasLocation = profile?.homeGeoPoint != null;

    Future<void> updatePrefs({bool? newEnabled, int? newRadius, GeoPoint? newGeoPoint}) async {
      final uid = ref.read(firebaseUserStreamProvider).value?.uid;
      if (uid == null) return;
      await ref.read(authRepositoryProvider).updateNearbyAlertPrefs(
        uid,
        enabled: newEnabled ?? enabled,
        radiusKm: newRadius ?? radius,
        homeGeoPoint: newGeoPoint,
      );
      ref.invalidate(currentUserProfileProvider);
    }

    return _buildSettingsCard(
      theme: theme,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Row(children: [Icon(Icons.notifications_active_outlined, color: t.brandPrimary, size: 20), const SizedBox(width: 8), Text(isAr ? 'تنبيهات البلاغات القريبة' : 'Nearby Report Alerts', style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface))]),
        ),
        Divider(height: 1, color: theme.dividerColor),
        SwitchListTile(
          value: enabled,
          onChanged: (val) {
            AppFeedback.selection();
            updatePrefs(newEnabled: val);
          },
          title: Text(isAr ? 'تنبيهني بالبلاغات القريبة مني' : 'Notify me about nearby reports', style: GoogleFonts.cairo(fontWeight: FontWeight.w700, fontSize: 14)),
          subtitle: Text(
            isAr ? 'إشعار فوري عند نشر بلاغ جديد بالقرب من موقعك' : 'A push notification when a new report is published near your location',
            style: TextStyle(fontSize: 11, color: t.textMuted),
          ),
          secondary: Container(width: 38, height: 38, decoration: BoxDecoration(color: t.brandPrimary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: Icon(Icons.location_on_outlined, color: t.brandPrimary, size: 19)),
        ),
        if (enabled) ...[
          Divider(height: 1, indent: 64, color: theme.dividerColor),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isAr ? 'نطاق التنبيه' : 'Alert radius', style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.w700, color: t.textSecondary)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [5, 10, 25, 50].map((km) {
                    final selected = radius == km;
                    return GestureDetector(
                      onTap: () {
                        AppFeedback.selection();
                        updatePrefs(newRadius: km);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(color: selected ? t.brandPrimary : t.surfaceElevated, borderRadius: BorderRadius.circular(20), border: Border.all(color: selected ? t.brandPrimary : t.borderSubtle)),
                        child: Text(context.l10n.distanceKm(km), style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.w700, color: selected ? t.brandOnPrimary : t.textPrimary)),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                GestureDetector(
                  onTap: () => _captureHomeLocation(isAr, updatePrefs),
                  child: Row(
                    children: [
                      Icon(hasLocation ? Icons.check_circle_rounded : Icons.my_location_rounded, size: 16, color: hasLocation ? t.success : t.brandPrimary),
                      const SizedBox(width: 6),
                      Text(
                        hasLocation ? (isAr ? 'تم تحديد موقعك — اضغط للتحديث' : 'Location set — tap to update') : (isAr ? 'حدد موقعك الحالي' : 'Set your current location'),
                        style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.w700, color: hasLocation ? t.success : t.brandPrimary),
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

  Future<void> _captureHomeLocation(bool isAr, Future<void> Function({bool? newEnabled, int? newRadius, GeoPoint? newGeoPoint}) updatePrefs) async {
    AppFeedback.selection();
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        _showSnack(isAr ? 'إذن الموقع مطلوب لتفعيل التنبيهات القريبة.' : 'Location permission is needed for nearby alerts.', color: context.tokens.danger);
        return;
      }
      final position = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium));
      await updatePrefs(newGeoPoint: GeoPoint(position.latitude, position.longitude));
      if (mounted) _showSnack(isAr ? 'تم تحديد موقعك بنجاح.' : 'Location set successfully.');
    } catch (_) {
      if (!mounted) return;
      _showSnack(isAr ? 'تعذر تحديد موقعك الحالي.' : 'Couldn\'t determine your current location.', color: context.tokens.danger);
    }
  }

  Widget _buildSupportSection(bool isAr) {
    final theme = Theme.of(context);
    final t = context.tokens;
    return _buildSettingsCard(
      theme: theme,
      children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 10), child: Row(children: [Icon(Icons.help_outline_rounded, color: t.brandPrimary, size: 20), const SizedBox(width: 8), Text(isAr ? 'المساعدة والدعم' : 'Help & Support', style: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface))])),
        Divider(height: 1, color: theme.dividerColor),
        ListTile(
          onTap: () {
            AppFeedback.selection();
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HelpCenterPage()));
          },
          leading: Container(width: 38, height: 38, decoration: BoxDecoration(color: t.brandPrimary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: Icon(Icons.support_agent_rounded, color: t.brandPrimary, size: 19)),
          title: Text(isAr ? 'مركز المساعدة والأسئلة الشائعة' : 'Help Center & FAQ', style: GoogleFonts.cairo(fontWeight: FontWeight.w700, fontSize: 14)),
          trailing: Icon(isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: t.textMuted, size: 20),
        ),
        Divider(height: 1, indent: 64, color: theme.dividerColor),
        ListTile(
          onTap: () {
            AppFeedback.selection();
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PrivacyPolicyPage()));
          },
          leading: Container(width: 38, height: 38, decoration: BoxDecoration(color: t.brandPrimary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: Icon(Icons.privacy_tip_outlined, color: t.brandPrimary, size: 19)),
          title: Text(isAr ? 'سياسة الخصوصية والشروط' : 'Privacy Policy & Terms', style: GoogleFonts.cairo(fontWeight: FontWeight.w700, fontSize: 14)),
          trailing: Icon(isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: t.textMuted, size: 20),
        ),
        Divider(height: 1, indent: 64, color: theme.dividerColor),
        ListTile(
          onTap: () async {
            AppFeedback.selection();
            await _openFeedbackEmail(isAr);
          },
          leading: Container(width: 38, height: 38, decoration: BoxDecoration(color: t.brandPrimary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: Icon(Icons.alternate_email_rounded, color: t.brandPrimary, size: 19)),
          title: Text(isAr ? 'تواصل مع الدعم الفني' : 'Contact Support Team', style: GoogleFonts.cairo(fontWeight: FontWeight.w700, fontSize: 14)),
          subtitle: Text(_feedbackEmail, style: TextStyle(fontSize: 11, color: t.textMuted)),
          trailing: Icon(isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: t.textMuted, size: 20),
        ),
        Divider(height: 1, indent: 64, color: theme.dividerColor),
        ListTile(
          onTap: () {
            AppFeedback.selection();
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AccountSecurityPage()));
          },
          leading: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: t.danger.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
            child: Icon(Icons.security_rounded, color: t.danger, size: 19),
          ),
          title: Text(isAr ? 'الأمان وحذف الحساب' : 'Security & Account Deletion', style: GoogleFonts.cairo(fontWeight: FontWeight.w700, fontSize: 14)),
          trailing: Icon(isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: t.textMuted, size: 20),
        ),
      ],
    );
  }

  Widget _buildLogoutButton(bool isAr) {
    final t = context.tokens;
    return ElevatedButton(
      onPressed: () async {
        HapticFeedback.mediumImpact();
        final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(isAr ? 'تسجيل الخروج' : 'Log Out', style: GoogleFonts.cairo(fontWeight: FontWeight.w800)),
            content: Text(isAr ? 'هل أنت متأكد من أنك تريد تسجيل الخروج؟' : 'Are you sure you want to log out?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: Text(isAr ? 'إلغاء' : 'Cancel')),
              ElevatedButton(onPressed: () => Navigator.pop(context, true), style: ElevatedButton.styleFrom(backgroundColor: t.danger), child: Text(isAr ? 'تسجيل الخروج' : 'Log Out', style: TextStyle(color: t.textOnBrand))),
            ],
          ),
        );
        if (confirm == true) await AuthSession.instance.logout();
      },
      style: ElevatedButton.styleFrom(backgroundColor: t.statusUrgentContainer, foregroundColor: t.danger, elevation: 0, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: t.danger, width: 1.2))),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.logout_rounded, color: t.danger, size: 20),
          const SizedBox(width: 8),
          Text(isAr ? 'تسجيل الخروج من الحساب' : 'Log Out of Account', style: GoogleFonts.cairo(fontWeight: FontWeight.w800, fontSize: 15, color: t.danger)),
        ],
      ),
    );
  }
}
