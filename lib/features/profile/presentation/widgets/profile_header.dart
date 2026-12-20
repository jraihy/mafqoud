import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mafqud/core/services/app_feedback.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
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
    if (ref.read(updateProfileControllerProvider).isLoading) return;
    AppFeedback.selection();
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
                  style: GoogleFonts.notoNaskhArabic(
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

    XFile? picked;
    try {
      picked = await picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
    } catch (_) {
      if (!context.mounted) return;
      onShowSnack(
        isAr ? 'تعذر اختيار الصورة.' : 'Couldn\'t pick an image.',
        color: context.tokens.danger,
      );
      return;
    }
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

  Widget _avatarPlaceholder(AppColorTokens tokens) => ColoredBox(
    color: tokens.surfaceCard,
    child: Icon(Icons.person_rounded, color: tokens.brandPrimary, size: 52),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final isUploading = ref.watch(
      updateProfileControllerProvider.select((s) => s.isLoading),
    );
    final displayName = name.isNotEmpty
        ? name
        : (isAr ? 'مستخدم جديد' : 'New User');
    final theme = Theme.of(context);

    return SizedBox(
      width: double.infinity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Stack(
            children: [
              Container(
                width: 116,
                height: 116,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: t.brandGradient,
                  boxShadow: [
                    BoxShadow(
                      color: t.brandPrimary.withValues(alpha: 0.22),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(3.5),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: SizedBox.expand(
                      child: photoUrl != null && photoUrl!.isNotEmpty
                          ? Image.network(
                              photoUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  _avatarPlaceholder(t),
                            )
                          : _avatarPlaceholder(t),
                    ),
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
                  onTap: isUploading ? null : () => _changeAvatar(context, ref),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: t.surfaceCard,
                      shape: BoxShape.circle,
                      border: Border.all(color: t.borderSubtle, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: t.shadow.withValues(alpha: 0.25),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: isUploading
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: t.brandPrimary,
                            ),
                          )
                        : Icon(
                            Icons.camera_alt_rounded,
                            color: t.brandPrimary,
                            size: 16,
                          ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            displayName,
            textAlign: TextAlign.center,
            style: GoogleFonts.tajawal(
              fontSize: 21,
              fontWeight: FontWeight.w900,
              color: theme.colorScheme.onSurface,
              height: 1.2,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: t.brandPrimary.withValues(alpha: 0.1),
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
                  color: t.brandPrimary,
                ),
                const SizedBox(width: 6),
                Text(
                  isSuperAdmin
                      ? (isAr ? 'المشرف العام' : 'Super Admin')
                      : (isVerified
                            ? (isAr ? 'حساب موثق' : 'Verified Member')
                            : (isAr ? 'عضو المجتمع' : 'Community member')),
                  style: GoogleFonts.notoNaskhArabic(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: t.brandPrimary,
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
  final AppColorTokens t;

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
          style: GoogleFonts.notoNaskhArabic(
            fontWeight: FontWeight.w700,
            color: t.textPrimary,
          ),
        ),
      ),
    );
  }
}
