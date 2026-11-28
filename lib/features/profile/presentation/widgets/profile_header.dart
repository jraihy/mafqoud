import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/profile/application/profile_providers.dart';

class ProfileHeader extends ConsumerWidget {
  const ProfileHeader({
    super.key,
    required this.isAr,
    required this.name,
    required this.photoUrl,
    required this.isVerified,
    required this.isSuperAdmin,
    required this.onShowSnack,
  });

  final bool isAr;
  final String name;
  final String? photoUrl;
  final bool isVerified;
  final bool isSuperAdmin;
  final void Function(String message, {Color? color}) onShowSnack;

  Future<void> _changeAvatar(BuildContext context, WidgetRef ref) async {
    HapticFeedback.selectionClick();
    final theme = Theme.of(context);
    final picker = ImagePicker();
    final t = context.tokens;

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: theme.cardTheme.color ?? theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: theme.dividerColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Text(
                  isAr ? 'تغيير صورة الملف الشخصي' : 'Change Profile Picture',
                  style: GoogleFonts.cairo(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 18),
                _ImageSourceTile(
                  icon: Icons.photo_library_outlined,
                  title: isAr ? 'اختيار من المعرض' : 'Choose from Gallery',
                  onTap: () => Navigator.pop(context, ImageSource.gallery),
                  t: t,
                ),
                const SizedBox(height: 10),
                _ImageSourceTile(
                  icon: Icons.photo_camera_outlined,
                  title: isAr ? 'التقاط صورة جديدة' : 'Take a Photo',
                  onTap: () => Navigator.pop(context, ImageSource.camera),
                  t: t,
                ),
              ],
            ),
          ),
        );
      },
    );
    if (source == null || !context.mounted) return;

    final picked = await picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (picked == null || !context.mounted) return;

    final success = await ref
        .read(updateProfileControllerProvider.notifier)
        .submit(newAvatar: File(picked.path));
    if (!context.mounted) return;
    onShowSnack(
      success
          ? (isAr
                ? 'تم تحديث صورة الملف الشخصي بنجاح!'
                : 'Profile photo updated successfully!')
          : (isAr ? 'تعذر رفع الصورة.' : 'Couldn\'t upload the photo.'),
      color: success ? context.tokens.success : context.tokens.danger,
    );
  }

  void _openEditProfile(
    BuildContext context,
    WidgetRef ref,
    String currentPhone,
  ) {
    final nameController = TextEditingController(text: name);
    final phoneController = TextEditingController(text: currentPhone);
    final theme = Theme.of(context);
    final t = context.tokens;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.cardTheme.color ?? theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setInnerState) {
            final isSubmitting = ref
                .watch(updateProfileControllerProvider)
                .isLoading;
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isAr ? 'تعديل البيانات الشخصية' : 'Edit Profile Details',
                    style: GoogleFonts.cairo(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: nameController,
                    style: GoogleFonts.cairo(fontSize: 14),
                    decoration: InputDecoration(
                      labelText: isAr ? 'الاسم الكامل' : 'Full Name',
                      prefixIcon: const Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    style: GoogleFonts.cairo(fontSize: 14),
                    decoration: InputDecoration(
                      labelText: isAr ? 'رقم الهاتف' : 'Phone Number',
                      prefixIcon: const Icon(Icons.phone_outlined),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: isSubmitting
                        ? null
                        : () async {
                            HapticFeedback.mediumImpact();
                            final success = await ref
                                .read(updateProfileControllerProvider.notifier)
                                .submit(
                                  fullName: nameController.text,
                                  phone: phoneController.text,
                                );
                            if (sheetContext.mounted) {
                              Navigator.of(sheetContext).pop();
                            }
                            if (context.mounted) {
                              onShowSnack(
                                success
                                    ? (isAr ? 'تم حفظ التعديلات.' : 'Changes saved.')
                                    : (isAr ? 'تعذر الحفظ.' : 'Couldn\'t save changes.'),
                                color: success
                                    ? context.tokens.success
                                    : context.tokens.danger,
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: isSubmitting
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: t.brandOnPrimary,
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
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final displayName =
        name.isNotEmpty ? name : (isAr ? 'مستخدم جديد' : 'New User');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: t.brandGradient,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: t.brandPrimary.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Stack(
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: t.brandGradient,
                  boxShadow: [
                    BoxShadow(
                      color: t.brandPrimary.withValues(alpha: 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(3.5),
                  child: Container(
                    decoration: BoxDecoration(
                      color: t.surfaceCard,
                      shape: BoxShape.circle,
                      image: (photoUrl != null && photoUrl!.isNotEmpty)
                          ? DecorationImage(
                              image: NetworkImage(photoUrl!),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: (photoUrl == null || photoUrl!.isEmpty)
                        ? Icon(
                            Icons.person_rounded,
                            color: t.brandPrimary,
                            size: 52,
                          )
                        : null,
                  ),
                ),
              ),
              Positioned(
                top: 2,
                right: 2,
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: t.success,
                    shape: BoxShape.circle,
                    border: Border.all(color: t.surfaceCard, width: 2.5),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                child: GestureDetector(
                  onTap: () => _changeAvatar(context, ref),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: t.surfaceCard,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: t.shadow.withValues(alpha: 0.25),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.camera_alt_rounded,
                      color: t.brandPrimary,
                      size: 16,
                    ),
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
                    Expanded(
                      child: Text(
                        displayName,
                        style: GoogleFonts.cairo(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          color: t.textOnBrand,
                          height: 1.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => _openEditProfile(
                        context,
                        ref,
                        ref.read(currentUserProfileProvider).value?.phone ?? '',
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: t.brandOnPrimary.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.edit_rounded,
                          color: t.brandOnPrimary,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: t.brandOnPrimary.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isSuperAdmin
                            ? Icons.shield_rounded
                            : (isVerified
                                  ? Icons.verified_rounded
                                  : Icons.person_outline_rounded),
                        size: 14,
                        color: t.brandOnPrimary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isSuperAdmin
                            ? (isAr
                                  ? 'المشرف العام (Super Admin)'
                                  : 'Super Admin')
                            : (isVerified
                                  ? (isAr ? 'حساب موثق' : 'Verified Member')
                                  : (isAr
                                        ? 'عضو المجتمع'
                                        : 'Community member')),
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: t.brandOnPrimary,
                        ),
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
}

class _ImageSourceTile extends StatelessWidget {
  const _ImageSourceTile({
    required this.icon,
    required this.title,
    required this.onTap,
    required this.t,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final dynamic t; // AppColorTokens

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        tileColor: t.brandPrimary.withValues(alpha: 0.08),
        leading: Icon(icon, color: t.brandPrimary),
        title: Text(
          title,
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.w700,
            color: t.textPrimary,
          ),
        ),
      ),
    );
  }
}
