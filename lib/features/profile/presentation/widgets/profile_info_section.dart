import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/services/app_settings_store.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';

class ProfileInfoSection extends StatelessWidget {
  const ProfileInfoSection({
    super.key,
    required this.isAr,
    required this.email,
    required this.phone,
    required this.profession,
    required this.address,
    required this.education,
    required this.settings,
    required this.onEditTap,
    this.onToggleHidePhone,
    this.onToggleHideEmail,
  });

  final bool isAr;
  final String email;
  final String phone;
  final String profession;
  final String address;
  final String education;
  final AppSettingsStore settings;
  final VoidCallback onEditTap;
  final VoidCallback? onToggleHidePhone;
  final VoidCallback? onToggleHideEmail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = context.tokens;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: t.brandPrimary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.person_outline_rounded,
                    color: t.brandPrimary,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isAr ? 'البيانات الشخصية' : 'Personal Details',
                    style: GoogleFonts.notoNaskhArabic(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: onEditTap,
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: Text(isAr ? 'تعديل' : 'Edit'),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: theme.dividerColor),
          ..._addedInfoTiles(),
        ],
      ),
    );
  }

  List<Widget> _addedInfoTiles() {
    final tiles = <_InfoTile>[];

    void add({
      required String label,
      required String value,
      required IconData icon,
      bool showToggle = false,
      bool hidden = false,
      VoidCallback? onToggle,
    }) {
      if (value.trim().isEmpty) return;
      tiles.add(
        _InfoTile(
          label: label,
          value: hidden
              ? (isAr ? 'مخفي عن الآخرين' : 'Hidden from public')
              : value,
          icon: icon,
          isLast: false,
          showToggle: showToggle,
          hidden: hidden,
          onToggle: onToggle,
        ),
      );
    }

    add(
      label: isAr ? 'رقم الهاتف' : 'Phone Number',
      value: phone,
      icon: Icons.phone_outlined,
      showToggle: true,
      hidden: settings.hidePhone,
      onToggle: onToggleHidePhone ?? () => settings.setHidePhone(!settings.hidePhone),
    );
    add(
      label: isAr ? 'البريد الإلكتروني' : 'Email',
      value: email,
      icon: Icons.email_outlined,
      showToggle: true,
      hidden: settings.hideEmail,
      onToggle: onToggleHideEmail ?? () => settings.setHideEmail(!settings.hideEmail),
    );
    add(
      label: isAr ? 'المهنة أو الوظيفة' : 'Profession or occupation',
      value: profession,
      icon: Icons.work_outline_rounded,
    );
    add(
      label: isAr ? 'العنوان' : 'Address',
      value: address,
      icon: Icons.location_on_outlined,
    );
    add(
      label: isAr ? 'المؤهل الدراسي' : 'Education',
      value: education,
      icon: Icons.school_outlined,
    );

    if (tiles.isNotEmpty) {
      final last = tiles.removeLast();
      tiles.add(last.copyWith(isLast: true));
    }
    return tiles;
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.isLast,
    this.showToggle = false,
    this.hidden = false,
    this.onToggle,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool isLast;
  final bool showToggle;
  final bool hidden;
  final VoidCallback? onToggle;

  _InfoTile copyWith({required bool isLast}) => _InfoTile(
    label: label,
    value: value,
    icon: icon,
    isLast: isLast,
    showToggle: showToggle,
    hidden: hidden,
    onToggle: onToggle,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = context.tokens;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: t.brandPrimary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: t.brandPrimary, size: 19),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 11,
                        color: t.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: GoogleFonts.notoNaskhArabic(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              if (showToggle && onToggle != null)
                GestureDetector(
                  onTap: onToggle,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: t.brandPrimary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      hidden
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: t.brandPrimary,
                      size: 18,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (!isLast) Divider(height: 1, indent: 64, color: theme.dividerColor),
      ],
    );
  }
}
