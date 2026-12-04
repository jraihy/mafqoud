import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/theme/app_dimens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/profile/application/profile_providers.dart';
import 'package:mafqud/shared/widgets/app_button.dart';

class MafqudProfileSetupPage extends ConsumerStatefulWidget {
  const MafqudProfileSetupPage({
    required this.onCompleted,
    this.fullName = '',
    super.key,
  });

  final VoidCallback onCompleted;
  final String fullName;

  @override
  ConsumerState<MafqudProfileSetupPage> createState() =>
      _MafqudProfileSetupPageState();
}

class _MafqudProfileSetupPageState
    extends ConsumerState<MafqudProfileSetupPage> {
  File? _pickedImage;
  bool _isUploading = false;
  final _picker = ImagePicker();

  Future<void> _pickImage(ImageSource source, bool isAr) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      setState(() => _pickedImage = File(picked.path));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تعذر اختيار الصورة. تأكد من صلاحيات الكاميرا أو المعرض.'
                : 'Could not pick the image. Please check camera or gallery permissions.',
          ),
        ),
      );
    }
  }

  Future<void> _showPickOptions(bool isAr) async {
    HapticFeedback.selectionClick();
    final theme = Theme.of(context);
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: theme.colorScheme.surface,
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
                  isAr ? 'صورة الملف الشخصي' : 'Profile Picture',
                  style: GoogleFonts.tajawal(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  onTap: () => Navigator.pop(context, ImageSource.gallery),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  tileColor: context.tokens.brandPrimary.withValues(alpha: 0.1),
                  leading: Icon(
                    Icons.photo_library_outlined,
                    color: context.tokens.brandPrimary,
                  ),
                  title: Text(
                    isAr ? 'اختيار من المعرض' : 'Choose from Gallery',
                    style: GoogleFonts.tajawal(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 10),
                ListTile(
                  onTap: () => Navigator.pop(context, ImageSource.camera),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  tileColor: context.tokens.brandPrimary.withValues(alpha: 0.1),
                  leading: Icon(
                    Icons.photo_camera_outlined,
                    color: context.tokens.brandPrimary,
                  ),
                  title: Text(
                    isAr ? 'التقاط صورة' : 'Take a Photo',
                    style: GoogleFonts.tajawal(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (source != null) await _pickImage(source, isAr);
  }

  Future<void> _finish(bool isAr, {bool skipPhoto = false}) async {
    if (_isUploading) return;
    if (_pickedImage == null && !skipPhoto) return;
    HapticFeedback.mediumImpact();
    setState(() => _isUploading = true);

    final success = skipPhoto
        ? true
        : await ref
              .read(updateProfileControllerProvider.notifier)
              .submit(newAvatar: _pickedImage);

    if (!mounted) return;
    setState(() => _isUploading = false);

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تعذر رفع الصورة، لكن يمكنك المتابعة وإضافتها لاحقًا.'
                : 'Couldn\'t upload the photo — you can add it later from Profile.',
          ),
        ),
      );
    }

    widget.onCompleted();
    if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final t = context.tokens;
    final hasImage = _pickedImage != null;

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop || _isUploading) return;
          _finish(isAr, skipPhoto: true);
        },
        child: Scaffold(
          appBar: AppBar(elevation: 0, automaticallyImplyLeading: !hasImage),
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (constraints.maxHeight - 32).clamp(
                        0.0,
                        double.infinity,
                      ),
                    ),
                    child: IntrinsicHeight(
                      child: Column(
                        children: [
                          const Spacer(flex: 1),
                          Text(
                            isAr ? 'صورة الملف الشخصي' : 'Profile Picture',
                            style: GoogleFonts.tajawal(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              color: t.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (widget.fullName.isNotEmpty) ...[
                            Text(
                              isAr
                                  ? 'مرحباً ${widget.fullName}'
                                  : 'Hello ${widget.fullName}',
                              style: GoogleFonts.tajawal(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: t.brandPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                          ],
                          Text(
                            isAr
                                ? 'أضف صورة شخصية ليتعرّف عليك الآخرون بسهولة.'
                                : 'Add a profile photo so others can recognize you easily.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.6,
                              color: t.textMuted,
                            ),
                          ),
                          const SizedBox(height: 36),
                          Semantics(
                            button: true,
                            label: isAr
                                ? 'اختيار صورة الملف الشخصي'
                                : 'Choose profile photo',
                            child: GestureDetector(
                              onTap: _isUploading
                                  ? null
                                  : () => _showPickOptions(isAr),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  AnimatedContainer(
                                    duration: AppMotion.base,
                                    width: 160,
                                    height: 160,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: t.brandPrimary.withValues(
                                        alpha: 0.12,
                                      ),
                                      border: Border.all(
                                        color: hasImage
                                            ? t.success
                                            : t.brandPrimary.withValues(
                                                alpha: 0.35,
                                              ),
                                        width: 3,
                                      ),
                                      image: hasImage
                                          ? DecorationImage(
                                              image: FileImage(_pickedImage!),
                                              fit: BoxFit.cover,
                                            )
                                          : null,
                                      boxShadow: [
                                        BoxShadow(
                                          color: t.brandPrimary.withValues(
                                            alpha: 0.18,
                                          ),
                                          blurRadius: 24,
                                          offset: const Offset(0, 10),
                                        ),
                                      ],
                                    ),
                                    child: hasImage
                                        ? null
                                        : Icon(
                                            Icons.person_rounded,
                                            size: 72,
                                            color: t.brandPrimary,
                                          ),
                                  ),
                                  if (_isUploading)
                                    Container(
                                      width: 160,
                                      height: 160,
                                      decoration: BoxDecoration(
                                        color: t.scrim,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Center(
                                        child: CircularProgressIndicator(
                                          color: t.brandOnPrimary,
                                        ),
                                      ),
                                    ),
                                  PositionedDirectional(
                                    bottom: 6,
                                    end: 10,
                                    child: Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: t.brandPrimary,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: t.surfaceCard,
                                          width: 3,
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.camera_alt_rounded,
                                        color: t.brandOnPrimary,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),
                          OutlinedButton.icon(
                            onPressed: _isUploading
                                ? null
                                : () => _showPickOptions(isAr),
                            icon: Icon(
                              hasImage
                                  ? Icons.refresh_rounded
                                  : Icons.upload_rounded,
                            ),
                            label: Text(
                              hasImage
                                  ? (isAr ? 'تغيير الصورة' : 'Change Photo')
                                  : (isAr ? 'رفع صورة' : 'Upload Photo'),
                              style: GoogleFonts.tajawal(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Spacer(flex: 2),
                          AnimatedSlide(
                            duration: AppMotion.slow,
                            offset: hasImage
                                ? Offset.zero
                                : const Offset(0, 0.4),
                            curve: Curves.easeOutCubic,
                            child: AnimatedOpacity(
                              duration: AppMotion.base,
                              opacity: hasImage ? 1 : 0,
                              child: hasImage
                                  ? AppButton(
                                      label: isAr
                                          ? 'الصفحة الرئيسية'
                                          : 'Go to Home',
                                      isLoading: _isUploading,
                                      onPressed: () => _finish(isAr),
                                    )
                                  : const SizedBox(height: 52),
                            ),
                          ),
                          if (!hasImage)
                            TextButton(
                              onPressed: _isUploading
                                  ? null
                                  : () => _finish(isAr, skipPhoto: true),
                              child: Text(isAr ? 'تخطي الآن' : 'Skip for now'),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
