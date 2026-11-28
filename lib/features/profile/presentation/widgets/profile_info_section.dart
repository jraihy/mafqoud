import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/services/app_settings_store.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';

class ProfileInfoSection extends StatelessWidget {
  const ProfileInfoSection({
    super.key,
    required this.isAr,
    required this.name,
    required this.email,
    required this.phone,
    required this.settings,
    required this.onEditTap,
  });

  final bool isAr;
  final String name;
  final String email;
  final String phone;
  final AppSettingsStore settings;
  final VoidCallback onEditTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = context.tokens;

    return Container(
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Row(
              children: [
                Icon(
                  Icons.person_outline_rounded,
                  color: t.brandPrimary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  isAr ? 'البيانات الشخصية' : 'Personal Details',
                  style: GoogleFonts.cairo(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: onEditTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: t.brandPrimary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      isAr ? 'تعديل' : 'Edit',
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: t.brandPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: theme.dividerColor),
          _InfoTile(
            label: isAr ? 'الاسم الكامل' : 'Full Name',
            value:
                name.isEmpty ? (isAr ? 'لم يُضف بعد' : 'Not added yet') : name,
            icon: Icons.badge_outlined,
            isLast: false,
          ),
          _InfoTile(
            label: isAr ? 'البريد الإلكتروني' : 'Email',
            value: settings.hideEmail
                ? (isAr ? 'مخفي عن الآخرين' : 'Hidden from public')
                : (email.isEmpty
                      ? (isAr ? 'لم يُضف بعد' : 'Not added yet')
                      : email),
            icon: Icons.email_outlined,
            isLast: false,
            showToggle: email.isNotEmpty,
            hidden: settings.hideEmail,
            onToggle: () => settings.setHideEmail(!settings.hideEmail),
          ),
          _InfoTile(
            label: isAr ? 'رقم الهاتف' : 'Phone Number',
            value: settings.hidePhone
                ? (isAr ? 'مخفي عن الآخرين' : 'Hidden from public')
                : (phone.isEmpty
                      ? (isAr ? 'لم يُضف بعد' : 'Not added yet')
                      : phone),
            icon: Icons.phone_outlined,
            isLast: true,
            showToggle: phone.isNotEmpty,
            hidden: settings.hidePhone,
            onToggle: () => settings.setHidePhone(!settings.hidePhone),
          ),
        ],
      ),
    );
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
                      style: GoogleFonts.cairo(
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
