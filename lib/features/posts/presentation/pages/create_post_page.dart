import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:mafqud/core/services/app_settings_store.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:mafqud/core/models/post_category.dart';
import 'package:mafqud/core/models/geo_point.dart';
import 'package:mafqud/core/models/post_status.dart';
import 'package:mafqud/core/models/report_post.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/services/geocoding_service.dart';
import 'package:mafqud/core/theme/app_dimens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/communities/application/communities_providers.dart';
import 'package:mafqud/features/communities/domain/community.dart';
import 'package:mafqud/features/communities/domain/community_member.dart';
import 'package:mafqud/features/posts/application/posts_providers.dart';
import 'package:mafqud/features/posts/presentation/widgets/recipient_picker_sheet.dart';
import 'package:mafqud/shared/widgets/app_button.dart';
import 'package:mafqud/shared/widgets/app_text_field.dart';

class CreatePostPage extends ConsumerStatefulWidget {
  const CreatePostPage({
    required this.postStatus,
    required this.category,
    this.existingPost,
    this.communityId,
    this.isAdminAnnouncement = false,
    super.key,
  });

  final PostStatus postStatus;
  final PostCategory category;
  final ReportPost? existingPost;
  final String? communityId;
  final bool isAdminAnnouncement;

  @override
  ConsumerState<CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends ConsumerState<CreatePostPage> {
  final _titleController = TextEditingController();
  final _locationController = TextEditingController();
  final _phoneController = TextEditingController();
  final _descController = TextEditingController();
  final _picker = ImagePicker();

  final List<File> _newPhotos = [];
  final List<String> _existingPhotoUrls = [];

  late PostStatus _status;
  late PostCategory _category;
  late PostAudience _audience;
  bool _isAudienceExpanded = true;
  bool _isStatusExpanded = true;
  String? _communityId;
  Set<String> _selectedRecipients = {};
  GeoPoint? _geoPoint;
  bool _sharePhone = false;
  bool _commentsOnly = false;
  bool _isLocating = false;
  bool _wasPhoneEmpty = true;
  bool _userClearedGeo = false;
  bool _isSubmittingFlow = false;
  bool _isDirty = false;

  bool get _hasUnsavedChanges {
    final existing = widget.existingPost;
    if (existing == null) {
      return _titleController.text.trim().isNotEmpty ||
          _descController.text.trim().isNotEmpty ||
          _locationController.text.trim().isNotEmpty ||
          _phoneController.text.trim().isNotEmpty ||
          _newPhotos.isNotEmpty;
    }
    final current = existing;
    return _titleController.text.trim() != current.title ||
        _descController.text.trim() != current.body ||
        _locationController.text.trim() != current.location ||
        _phoneController.text.trim() != current.phone ||
        _newPhotos.isNotEmpty ||
        _existingPhotoUrls.length != current.imageUrls.length ||
        _geoPoint != current.geoPoint ||
        _status != current.status ||
        _category != current.category ||
        _audience != current.audience ||
        _commentsOnly != current.commentsOnly ||
        _sharePhone != current.phone.isNotEmpty;
  }

  bool get _isAdminAnnouncement =>
      widget.isAdminAnnouncement ||
      widget.existingPost?.status == PostStatus.announcement;

  void _onTextChanged() {
    final dirty = _hasUnsavedChanges;
    if (dirty != _isDirty && mounted) {
      setState(() => _isDirty = dirty);
    }
  }

  void _onPhoneChanged() {
    final isEmpty = _phoneController.text.trim().isEmpty;
    if (_wasPhoneEmpty && !isEmpty && !_commentsOnly && !_sharePhone) {
      setState(() => _sharePhone = true);
    }
    _wasPhoneEmpty = isEmpty;
    _onTextChanged();
  }

  @override
  void initState() {
    super.initState();
    final existing = widget.existingPost;
    _status = _isAdminAnnouncement
        ? PostStatus.announcement
        : (existing?.status ?? widget.postStatus);
    _category = existing?.category ?? widget.category;
    _audience =
        existing?.audience ??
        (widget.communityId != null
            ? PostAudience.community
            : PostAudience.public);
    _communityId = existing?.communityId ?? widget.communityId;
    _selectedRecipients = {...(existing?.recipientUserIds ?? const [])};
    _geoPoint = existing?.geoPoint;

    if (existing != null) {
      _titleController.text = existing.title;
      _locationController.text = existing.location;
      _phoneController.text = existing.phone;
      _sharePhone = existing.phone.isNotEmpty;
      _commentsOnly = existing.commentsOnly;
      _descController.text = existing.body;
      _existingPhotoUrls.addAll(existing.imageUrls);
    }
    _wasPhoneEmpty = _phoneController.text.trim().isEmpty;
    _titleController.addListener(_onTextChanged);
    _locationController.addListener(_onTextChanged);
    _descController.addListener(_onTextChanged);
    _phoneController.addListener(_onPhoneChanged);

    if (existing == null &&
        !kIsWeb &&
        (Platform.isAndroid || Platform.isIOS) &&
        AppSettingsStore.instance.locationEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _attachCurrentLocation(ref.read(isArabicProvider));
      });
    }
  }

  @override
  void dispose() {
    _titleController.removeListener(_onTextChanged);
    _locationController.removeListener(_onTextChanged);
    _descController.removeListener(_onTextChanged);
    _phoneController.removeListener(_onPhoneChanged);
    _titleController.dispose();
    _locationController.dispose();
    _phoneController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _attachCurrentLocation(bool isAr) async {
    HapticFeedback.selectionClick();
    setState(() => _isLocating = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isAr
                    ? 'يجب السماح باستخدام الموقع لإرفاق البلاغ وتنبيه القريبين.'
                    : 'Location access is required to attach the report location and alert nearby users.',
              ),
              action: permission == LocationPermission.deniedForever
                  ? SnackBarAction(
                      label: isAr ? 'فتح الإعدادات' : 'Open Settings',
                      onPressed: openAppSettings,
                    )
                  : null,
            ),
          );
        }
        return;
      }
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isAr
                    ? 'خدمة الموقع غير مفعّلة؛ لن تصل تنبيهات هذا البلاغ للمستخدمين القريبين.'
                    : 'Location services are off; nearby users won\'t receive an alert for this report.',
              ),
            ),
          );
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
        ),
      );
      if (!mounted) return;
      setState(() {
        _geoPoint = GeoPoint(position.latitude, position.longitude);
        _userClearedGeo = false;
      });

      // Auto-populate address field if currently empty
      if (_locationController.text.trim().isEmpty) {
        final resolved = await GeocodingService.instance.reverseGeocode(
          latitude: position.latitude,
          longitude: position.longitude,
          isArabic: isAr,
        );
        if (mounted && _locationController.text.trim().isEmpty) {
          final fallbackText = isAr ? 'موقع جغرافي محدد' : 'Pinned Location';
          setState(() {
            _locationController.text = resolved ?? fallbackText;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isAr
                  ? 'تعذر تحديد موقع البلاغ. لن تصل تنبيهات هذا البلاغ للمستخدمين القريبين.'
                  : 'Couldn\'t determine the report location. Nearby users won\'t receive an alert for this report.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Widget _buildGeoAttachRow(bool isAr, AppColorTokens t) {
    final attached = _geoPoint != null;
    return GestureDetector(
      onTap: _isLocating ? null : () => _attachCurrentLocation(isAr),
      child: Row(
        children: [
          if (_isLocating)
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
              attached
                  ? CupertinoIcons.check_mark_circled_solid
                  : CupertinoIcons.location,
              size: 16,
              color: attached ? t.success : t.brandPrimary,
            ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              attached
                  ? (isAr
                        ? 'تم إرفاق موقعك الحالي — هيساعد في تنبيه القريبين منك'
                        : 'Current location attached — helps notify nearby users')
                  : (_audience == PostAudience.public &&
                            widget.existingPost == null &&
                            !_userClearedGeo
                        ? (isAr
                              ? 'سيُرفق موقعك الحالي بالبلاغ العام لتنبيه القريبين'
                              : 'Your current location is included to alert nearby users')
                        : (isAr
                              ? 'إرفاق موقعي الحالي (اختياري)'
                              : 'Attach my current location (optional)')),
              style: GoogleFonts.tajawal(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: attached ? t.success : t.brandPrimary,
              ),
            ),
          ),
          if (attached)
            IconButton(
              tooltip: isAr ? 'إزالة الموقع' : 'Clear location',
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.all(8),
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              onPressed: () => setState(() {
                _geoPoint = null;
                _userClearedGeo = true;
                if (_locationController.text == 'موقع جغرافي محدد' ||
                    _locationController.text == 'Pinned Location') {
                  _locationController.clear();
                }
              }),
              icon: Icon(CupertinoIcons.xmark, size: 16, color: t.textMuted),
            ),
        ],
      ),
    );
  }

  Future<void> _pickPhotos(bool isAr) async {
    HapticFeedback.lightImpact();
    final theme = Theme.of(context);

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(CupertinoIcons.photo),
                  title: Text(
                    isAr
                        ? 'اختيار عدة صور من المعرض'
                        : 'Choose photos from Gallery',
                  ),
                  onTap: () => Navigator.pop(context, ImageSource.gallery),
                ),
                ListTile(
                  leading: const Icon(CupertinoIcons.camera),
                  title: Text(
                    isAr ? 'التقاط صورة من الكاميرا' : 'Take a photo',
                  ),
                  onTap: () => Navigator.pop(context, ImageSource.camera),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (source == null || !mounted) return;

    try {
      if (source == ImageSource.gallery) {
        final picked = await _picker.pickMultiImage(
          maxWidth: 1600,
          imageQuality: 85,
        );
        if (picked.isEmpty || !mounted) return;
        final remaining = 10 - _existingPhotoUrls.length - _newPhotos.length;
        if (remaining <= 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isAr
                    ? 'يمكنك إضافة 10 صور كحد أقصى.'
                    : 'You can add up to 10 images.',
              ),
            ),
          );
          return;
        }
        final files = picked.take(remaining).map((f) => File(f.path)).toList();
        setState(() => _newPhotos.addAll(files));
        if (picked.length > remaining) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isAr
                    ? 'تمت إضافة أول 10 صور فقط.'
                    : 'Only the first 10 images were added.',
              ),
            ),
          );
        }
      } else {
        final picked = await _picker.pickImage(
          source: ImageSource.camera,
          maxWidth: 1600,
          imageQuality: 85,
        );
        if (picked == null || !mounted) return;
        if (_existingPhotoUrls.length + _newPhotos.length >= 10) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isAr
                    ? 'يمكنك إضافة 10 صور كحد أقصى.'
                    : 'You can add up to 10 images.',
              ),
            ),
          );
          return;
        }
        setState(() => _newPhotos.add(File(picked.path)));
      }
    } on PlatformException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تعذر الوصول إلى الكاميرا أو الصور. تحقق من الأذونات.'
                : 'Could not access camera or photos. Check permissions.',
          ),
          action: SnackBarAction(
            label: isAr ? 'فتح الإعدادات' : 'Open Settings',
            onPressed: openAppSettings,
          ),
        ),
      );
    }
  }

  void _removeNewPhoto(int index) {
    HapticFeedback.selectionClick();
    setState(() => _newPhotos.removeAt(index));
  }

  void _removeExistingPhoto(int index) {
    HapticFeedback.selectionClick();
    setState(() => _existingPhotoUrls.removeAt(index));
  }

  Future<void> _submit(bool isAr) async {
    if (_isLocating ||
        _isSubmittingFlow ||
        ref.read(createPostControllerProvider).isLoading) {
      return;
    }

    final title = _titleController.text.trim();
    if (title.isEmpty || title.length > 160) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'اكتب عنوانًا واضحًا بحد أقصى 160 حرفًا.'
                : 'Enter a clear title up to 160 characters.',
          ),
        ),
      );
      return;
    }
    final body = _descController.text.trim();
    if (body.length > 5000) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'الوصف طويل جدًا (الحد الأقصى 5000 حرف).'
                : 'Description is too long (max 5000 characters).',
          ),
        ),
      );
      return;
    }
    if (_sharePhone && !_commentsOnly && _phoneController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'أدخل رقم الهاتف أو أوقف خيار إظهار الرقم للآخرين.'
                : 'Enter a phone number or turn off "Show phone number to others".',
          ),
        ),
      );
      return;
    }
    if (_audience == PostAudience.community &&
        (_communityId == null || _communityId!.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'اختر مجتمعًا صالحًا أولًا.'
                : 'Choose a valid community first.',
          ),
        ),
      );
      return;
    }
    var validRecipients = const <String>[];
    if (_audience == PostAudience.specific) {
      final recipientsAsync = ref.read(reachableRecipientsProvider);
      if (recipientsAsync.hasValue) {
        final reachableIds =
            (recipientsAsync.value ?? const <CommunityMember>[])
                .map((m) => m.uid)
                .toSet();
        validRecipients = _selectedRecipients
            .where(reachableIds.contains)
            .toList();
      } else {
        validRecipients = _selectedRecipients.toList();
      }
      if (validRecipients.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isAr
                  ? 'اختر مستلمًا واحدًا على الأقل.'
                  : 'Select at least one recipient.',
            ),
          ),
        );
        return;
      }
    }

    _isSubmittingFlow = true;
    try {
      final isEdit = widget.existingPost != null;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(isAr ? 'مراجعة البلاغ' : 'Review report'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.notoNaskhArabic(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Text(
                body.isEmpty ? (isAr ? 'بدون وصف' : 'No description') : body,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: context.tokens.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                isAr
                    ? '${_newPhotos.length + _existingPhotoUrls.length} صورة • ${_status.label(true)} • ${_category.label(true)}'
                    : '${_newPhotos.length + _existingPhotoUrls.length} photos • ${_status.label(false)} • ${_category.label(false)}',
                style: TextStyle(fontSize: 12, color: context.tokens.textMuted),
              ),
              const SizedBox(height: 6),
              Text(
                isAr
                    ? 'الظهور: ${_audience == PostAudience.public ? 'عام' : _audience == PostAudience.community ? 'المجتمع فقط' : 'أعضاء محددون'} • الهاتف: ${_sharePhone && !_commentsOnly ? 'مرئي' : 'مخفي'} • الموقع: ${_geoPoint != null ? 'مرفق' : 'غير مرفق'}'
                    : 'Visibility: ${_audience == PostAudience.public ? 'Public' : _audience == PostAudience.community ? 'Community' : 'Specific members'} • Phone: ${_sharePhone && !_commentsOnly ? 'Shown' : 'Hidden'} • GPS: ${_geoPoint != null ? 'Attached' : 'Not attached'}',
                style: TextStyle(fontSize: 11.5, color: context.tokens.textMuted),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(isAr ? 'تعديل' : 'Edit'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(
                isEdit
                    ? (isAr ? 'حفظ التعديلات' : 'Save Changes')
                    : (isAr ? 'نشر البلاغ' : 'Publish'),
              ),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;

      HapticFeedback.mediumImpact();

      // Do not trigger an unexpected GPS permission prompt after Publish confirmation.

      final resolvedLocation = _locationController.text.trim().isNotEmpty
          ? _locationController.text.trim()
          : (_geoPoint != null
                ? (isAr ? 'موقع جغرافي محدد' : 'Pinned Location')
                : '');

      final draft = PostDraft(
        title: title,
        body: _descController.text.trim(),
        category: _category,
        status: _status,
        location: resolvedLocation,
        phone: _phoneController.text.trim(),
        sharePhone: _sharePhone,
        newImageFiles: _newPhotos,
        existingImageUrls: _existingPhotoUrls,
        audience: _audience,
        communityId: _audience == PostAudience.community
            ? _communityId?.trim()
            : null,
        recipientUserIds: _audience == PostAudience.specific
            ? validRecipients
            : const [],
        geoPoint: _geoPoint,
        commentsOnly: _commentsOnly,
      );

      final success = await ref
          .read(createPostControllerProvider.notifier)
          .submit(draft, existingPost: widget.existingPost);

      if (!mounted) return;
      if (!success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isEdit
                  ? (isAr
                        ? 'تعذر حفظ التعديلات. حاول مرة أخرى.'
                        : "Couldn't save changes. Try again.")
                  : (isAr
                        ? 'تعذر نشر البلاغ. حاول مرة أخرى.'
                        : "Couldn't publish. Try again."),
            ),
          ),
        );
        return;
      }

      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEdit
                ? (isAr
                      ? 'تم حفظ التعديلات بنجاح!'
                      : 'Changes saved successfully!')
                : (isAr
                      ? 'تم نشر البلاغ بنجاح!'
                      : 'Report published successfully!'),
          ),
          backgroundColor: context.tokens.success,
        ),
      );
      Navigator.of(context).pop(true);
    } finally {
      _isSubmittingFlow = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final t = context.tokens;
    final isSubmitting = ref.watch(createPostControllerProvider).isLoading;

    return PopScope(
      canPop: !_hasUnsavedChanges && !isSubmitting,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || isSubmitting) return;
        final leave = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(isAr ? 'تجاهل التغييرات؟' : 'Discard draft?'),
            content: Text(
              isAr
                  ? 'لديك بيانات أو صور غير محفوظة في البلاغ. هل تريد المغادرة؟'
                  : 'You have unsaved report details or photos. Leave anyway?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(isAr ? 'متابعة التعديل' : 'Keep editing'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(isAr ? 'مغادرة' : 'Discard'),
              ),
            ],
          ),
        );
        if (leave == true && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Directionality(
        textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          appBar: AppBar(
            title: Text(
              _isAdminAnnouncement
                  ? (isAr ? 'منشور إداري جديد' : 'New Admin Post')
                  : (widget.existingPost != null
                      ? (isAr ? 'تعديل البلاغ' : 'Edit Report')
                      : (isAr ? 'إضافة بلاغ جديد' : 'Add New Report')),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
            children: [
              _buildAudienceCard(isAr, t),
              const SizedBox(height: AppSpacing.lg),
              _buildStatusCategoryCard(isAr, t),
              const SizedBox(height: AppSpacing.xl),
              AppTextField(
                label: isAr ? 'عنوان البلاغ' : 'Report title',
                /*
                    ? (isAr ? 'اسم الشخص' : 'Person name')
                    : (isAr ? 'اسم العنصر' : 'Item name'),
                */
                controller: _titleController,
                prefixIcon: Icons.label_outline,
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: isAr
                    ? 'الموقع أو الحي (مثال: المعادي - القاهرة)'
                    : 'Area or neighborhood (e.g. Maadi, Cairo)',
                controller: _locationController,
                prefixIcon: CupertinoIcons.location,
              ),
              const SizedBox(height: AppSpacing.sm),
              _buildGeoAttachRow(isAr, t),
              const SizedBox(height: AppSpacing.md),
              if (!_commentsOnly) ...[
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: AppTextField(
                    label: isAr ? 'رقم الهاتف للتواصل' : 'Contact phone',
                    controller: _phoneController,
                    prefixIcon: CupertinoIcons.phone,
                    keyboardType: TextInputType.phone,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: _sharePhone,
                  onChanged: (value) => setState(() => _sharePhone = value),
                  title: Text(
                    isAr
                        ? 'إظهار الرقم للآخرين'
                        : 'Show phone number to others',
                    style: GoogleFonts.tajawal(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    isAr
                        ? 'عند إيقافه، لن يُنشر رقمك داخل البلاغ.'
                        : 'When off, your number is not published with this report.',
                    style: TextStyle(fontSize: 11.5, color: t.textMuted),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _commentsOnly,
                onChanged: (value) => setState(() {
                  _commentsOnly = value;
                  if (value) _sharePhone = false;
                }),
                title: Text(
                  isAr
                      ? 'السماح بالتواصل عبر التعليقات فقط'
                      : 'Allow contact via comments only',
                  style: GoogleFonts.tajawal(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  isAr
                      ? 'حماية رقم هاتفك واقتصار التواصل على تعليقات التطبيق.'
                      : 'Protect your phone number and restrict contact to in-app comments.',
                  style: TextStyle(fontSize: 11.5, color: t.textMuted),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: isAr ? 'وصف تفصيلي' : 'Detailed description',
                controller: _descController,
                prefixIcon: Icons.description_outlined,
                maxLines: 4,
              ),
              const SizedBox(height: AppSpacing.xl),
              _buildPhotoSection(isAr, t),
              const SizedBox(height: AppSpacing.xxl),
              _buildProgressBar(isSubmitting),
              AppButton(
                label: widget.existingPost != null
                    ? (isAr ? 'حفظ التعديلات' : 'Save Changes')
                    : (isAr ? 'نشر البلاغ' : 'Publish Report'),
                icon: Icons.send_rounded,
                isLoading: isSubmitting || _isLocating,
                onPressed: () => _submit(isAr),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressBar(bool isSubmitting) {
    if (!isSubmitting || _newPhotos.isEmpty) return const SizedBox.shrink();
    final controller = ref.read(createPostControllerProvider.notifier);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: ValueListenableBuilder<double>(
        valueListenable: controller.uploadProgress,
        builder: (context, value, _) => ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: LinearProgressIndicator(value: value, minHeight: 6),
        ),
      ),
    );
  }

  Widget _buildAudienceCard(bool isAr, AppColorTokens t) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: t.surfaceCard,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDisclosureHeader(
            title: isAr ? 'نطاق نشر البلاغ' : 'Report visibility',
            summary: _audienceSummary(isAr),
            expanded: _isAudienceExpanded,
            onTap: () =>
                setState(() => _isAudienceExpanded = !_isAudienceExpanded),
            t: t,
          ),
          AnimatedSize(
            duration: AppMotion.base,
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: _isAudienceExpanded
                ? Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _audienceOption(
                          PostAudience.public,
                          isAr ? 'العام' : 'Public',
                          Icons.public_rounded,
                          isAr,
                          t,
                        ),
                        const SizedBox(height: 10),
                        _audienceOption(
                          PostAudience.community,
                          isAr ? 'مجتمع معين' : 'Specific community',
                          CupertinoIcons.person_2,
                          isAr,
                          t,
                        ),
                        if (_audience == PostAudience.community) ...[
                          const SizedBox(height: 12),
                          _buildCommunityDropdown(isAr, t),
                        ],
                        const SizedBox(height: 10),
                        _audienceOption(
                          PostAudience.specific,
                          isAr ? 'أعضاء محددون' : 'Specific members',
                          CupertinoIcons.person_crop_circle,
                          isAr,
                          t,
                        ),
                        if (_audience == PostAudience.specific) ...[
                          const SizedBox(height: 12),
                          _buildRecipientSelector(isAr, t),
                        ],
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  String _audienceSummary(bool isAr) {
    switch (_audience) {
      case PostAudience.public:
        return isAr ? 'عام' : 'Public';
      case PostAudience.community:
        return isAr ? 'داخل مجتمع محدد' : 'Within a community';
      case PostAudience.specific:
        final count = _selectedRecipients.length;
        return isAr ? 'أعضاء محددون ($count)' : 'Specific members ($count)';
    }
  }

  Widget _buildDisclosureHeader({
    required String title,
    required String summary,
    required bool expanded,
    required VoidCallback onTap,
    required AppColorTokens t,
  }) {
    return Semantics(
      button: true,
      expanded: expanded,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.tajawal(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: t.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      summary,
                      style: GoogleFonts.tajawal(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: t.brandPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                expanded
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                color: t.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _audienceOption(
    PostAudience value,
    String title,
    IconData icon,
    bool isAr,
    AppColorTokens t,
  ) {
    final selected = _audience == value;
    return InkWell(
      onTap: () => setState(() => _audience = value),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? t.brandPrimary.withValues(alpha: 0.1)
              : t.surfaceElevated,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: selected
                ? t.brandPrimary.withValues(alpha: 0.4)
                : t.borderSubtle,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: selected ? t.brandPrimary : t.textMuted),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.tajawal(
                  fontWeight: FontWeight.w700,
                  color: t.textPrimary,
                ),
              ),
            ),
            if (selected)
              Icon(
                CupertinoIcons.check_mark_circled_solid,
                color: t.brandPrimary,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommunityDropdown(bool isAr, AppColorTokens t) {
    final joinedIds =
        ref.watch(joinedCommunityIdsProvider).value ?? const <String>{};
    final allCommunities =
        ref.watch(allCommunitiesStreamProvider).value ?? const <Community>[];
    final joinedCommunities = allCommunities
        .where(
          (c) =>
              joinedIds.contains(c.id) ||
              (widget.communityId != null && c.id == widget.communityId) ||
              (_communityId != null && c.id == _communityId),
        )
        .toList();

    if (joinedCommunities.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: t.inputFill,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: t.borderSubtle),
        ),
        child: Text(
          isAr
              ? 'لم تنضم إلى أي مجتمع بعد. انضم لمجتمع أولًا للنشر داخله.'
              : 'You haven\'t joined any communities yet. Join one first.',
          style: GoogleFonts.tajawal(
            fontSize: 12.5,
            color: t.textMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    final validValue = joinedCommunities.any((c) => c.id == _communityId)
        ? _communityId
        : null;

    return DropdownButtonFormField<String>(
      initialValue: validValue,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: isAr ? 'اختر المجتمع' : 'Select community',
        prefixIcon: const Icon(CupertinoIcons.person_2),
        filled: true,
        fillColor: t.inputFill,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: t.borderStrong),
        ),
      ),
      items: joinedCommunities
          .map(
            (c) => DropdownMenuItem<String>(
              value: c.id,
              child: Text(
                c.name,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.tajawal(fontWeight: FontWeight.w600),
              ),
            ),
          )
          .toList(),
      onChanged: widget.communityId != null
          ? null
          : (value) => setState(() => _communityId = value),
    );
  }

  Widget _buildRecipientSelector(bool isAr, AppColorTokens t) {
    final recipientsAsync = ref.watch(reachableRecipientsProvider);
    final allMembers = recipientsAsync.value ?? const <CommunityMember>[];
    final selectedMembers = allMembers
        .where((m) => _selectedRecipients.contains(m.uid))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: () async {
            final result = await showRecipientPicker(
              context,
              initiallySelected: _selectedRecipients,
              isArabic: isAr,
            );
            if (result != null && mounted) {
              setState(() => _selectedRecipients = result);
            }
          },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: t.inputFill,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: t.borderStrong),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.person_add_alt_1_rounded,
                  color: t.brandPrimary,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    selectedMembers.isEmpty
                        ? (isAr
                              ? 'اضغط لاختيار المستلمين (مطلوب)'
                              : 'Tap to select recipients (required)')
                        : (isAr
                              ? 'تم اختيار ${selectedMembers.length} مستلم'
                              : '${selectedMembers.length} recipient(s) chosen'),
                    style: GoogleFonts.tajawal(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: selectedMembers.isEmpty
                          ? t.textMuted
                          : t.textPrimary,
                    ),
                  ),
                ),
                Icon(
                  isAr
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                  color: t.textMuted,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
        if (selectedMembers.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: selectedMembers.map((m) {
              return Chip(
                avatar: CircleAvatar(
                  backgroundImage: m.photoUrl != null
                      ? NetworkImage(m.photoUrl!)
                      : null,
                  child: m.photoUrl == null
                      ? Text(m.displayName.isNotEmpty ? m.displayName[0] : '?')
                      : null,
                ),
                label: Text(
                  m.displayName,
                  style: GoogleFonts.tajawal(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                deleteIcon: const Icon(Icons.close_rounded, size: 14),
                onDeleted: () =>
                    setState(() => _selectedRecipients.remove(m.uid)),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildStatusCategoryCard(bool isAr, AppColorTokens t) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: t.surfaceCard,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!_isAdminAnnouncement) ...[
          _buildDisclosureHeader(
            title: isAr ? 'حالة البلاغ' : 'Report status',
            summary: _status.label(isAr),
            expanded: _isStatusExpanded,
            onTap: () => setState(() => _isStatusExpanded = !_isStatusExpanded),
            t: t,
          ),
          AnimatedSize(
            duration: AppMotion.base,
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: _isStatusExpanded
                ? Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Row(
                      children: [
                        Expanded(
                          child: _statusChip(
                            PostStatus.missing,
                            t.statusUrgent,
                            isAr,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _statusChip(PostStatus.found, t.success, isAr),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(
            isAr ? 'نوع العنصر' : 'Category',
            style: GoogleFonts.tajawal(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: t.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: PostCategory.values.map((cat) {
              final selected = _category == cat;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _category = cat);
                },
                child: AnimatedContainer(
                  duration: AppMotion.fast,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? t.brandPrimary
                        : t.brandPrimary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    cat.label(isAr),
                    style: GoogleFonts.tajawal(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: selected ? t.brandOnPrimary : t.brandPrimary,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _statusChip(PostStatus status, Color color, bool isAr) {
    final selected = _status == status;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _status = status);
      },
      child: AnimatedContainer(
        duration: AppMotion.fast,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? color : color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color, width: selected ? 1.5 : 1),
        ),
        child: Center(
          child: Text(
            status.label(isAr),
            style: GoogleFonts.notoNaskhArabic(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: selected ? context.tokens.textOnBrand : color,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoSection(bool isAr, AppColorTokens t) {
    final total = _existingPhotoUrls.length + _newPhotos.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              isAr ? 'صور البلاغ' : 'Report photos',
              style: GoogleFonts.tajawal(
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Spacer(),
            Text(
              context.l10n.attachedPhotosCount(total),
              style: TextStyle(
                fontSize: 12,
                color: t.brandPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 110,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              ..._existingPhotoUrls.asMap().entries.map(
                (e) => _photoThumb(
                  child: Image.network(e.value, fit: BoxFit.cover),
                  onRemove: () => _removeExistingPhoto(e.key),
                ),
              ),
              ..._newPhotos.asMap().entries.map(
                (e) => _photoThumb(
                  child: Image.file(e.value, fit: BoxFit.cover),
                  onRemove: () => _removeNewPhoto(e.key),
                ),
              ),
              GestureDetector(
                onTap: () => _pickPhotos(isAr),
                child: Container(
                  width: 100,
                  margin: const EdgeInsetsDirectional.only(end: 10),
                  decoration: BoxDecoration(
                    color: t.brandPrimary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: t.brandPrimary.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        CupertinoIcons.plus,
                        color: t.brandPrimary,
                        size: 28,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isAr ? 'إضافة صورة' : 'Add photo',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: t.brandPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _photoThumb({required Widget child, required VoidCallback onRemove}) {
    return Container(
      width: 100,
      margin: const EdgeInsetsDirectional.only(end: 10),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(width: 100, height: 110, child: child),
          ),
          PositionedDirectional(
            top: 6,
            start: 6,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: context.tokens.scrim,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  CupertinoIcons.xmark,
                  size: 14,
                  color: context.tokens.textOnBrand,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
