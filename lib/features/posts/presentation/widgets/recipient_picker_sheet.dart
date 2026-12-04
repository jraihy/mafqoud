import 'package:material_ui/material_ui.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';
import 'package:mafqud/core/theme/app_dimens.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/features/communities/application/communities_providers.dart';
import 'package:mafqud/features/communities/domain/community_member.dart';

/// Opens a bottom sheet letting the user pick specific recipients from
/// [reachableRecipientsProvider] (their community-mates). Returns the
/// updated selection, or null if the sheet was dismissed without
/// changes being confirmed.
Future<Set<String>?> showRecipientPicker(
  BuildContext context, {
  required Set<String> initiallySelected,
  required bool isArabic,
}) {
  return showModalBottomSheet<Set<String>>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => _RecipientPickerSheet(
      initiallySelected: initiallySelected,
      isArabic: isArabic,
    ),
  );
}

class _RecipientPickerSheet extends ConsumerStatefulWidget {
  const _RecipientPickerSheet({
    required this.initiallySelected,
    required this.isArabic,
  });

  final Set<String> initiallySelected;
  final bool isArabic;

  @override
  ConsumerState<_RecipientPickerSheet> createState() =>
      _RecipientPickerSheetState();
}

class _RecipientPickerSheetState extends ConsumerState<_RecipientPickerSheet> {
  late final Set<String> _selected = {...widget.initiallySelected};
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final isAr = widget.isArabic;
    final t = context.tokens;
    final recipientsAsync = ref.watch(reachableRecipientsProvider);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.4,
          maxChildSize: 0.92,
          expand: false,
          builder: (context, scrollController) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: t.borderStrong,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              isAr ? 'اختر المستلمين' : 'Select Recipients',
                              style: GoogleFonts.tajawal(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: t.textPrimary,
                              ),
                            ),
                          ),
                          if (_selected.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: t.brandPrimary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                context.l10n.selectedCount(_selected.length),
                                style: GoogleFonts.tajawal(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: t.brandPrimary,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isAr
                            ? 'من أعضاء المجتمعات التي انضممت إليها فقط.'
                            : 'From the members of communities you\'ve joined.',
                        style: TextStyle(fontSize: 12, color: t.textMuted),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        decoration: BoxDecoration(
                          color: t.inputFill,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: TextField(
                          onChanged: (v) => setState(() => _query = v),
                          decoration: InputDecoration(
                            hintText: isAr
                                ? 'ابحث بالاسم...'
                                : 'Search by name...',
                            prefixIcon: Icon(
                              CupertinoIcons.search,
                              color: t.textMuted,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: recipientsAsync.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(
                      child: Text(
                        isAr
                            ? 'تعذر تحميل الأعضاء.'
                            : 'Couldn\'t load members.',
                        style: TextStyle(color: t.textMuted),
                      ),
                    ),
                    data: (members) {
                      final query = _query.trim().toLowerCase();
                      final filtered = query.isEmpty
                          ? members
                          : members
                                .where(
                                  (m) => m.displayName.toLowerCase().contains(
                                    query,
                                  ),
                                )
                                .toList();

                      if (members.isEmpty) {
                        return _emptyState(isAr, t);
                      }
                      if (filtered.isEmpty) {
                        return Center(
                          child: Text(
                            isAr
                                ? 'لا يوجد أعضاء مطابقين'
                                : 'No matching members',
                            style: TextStyle(color: t.textMuted),
                          ),
                        );
                      }

                      return ListView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) =>
                            _memberRow(filtered[index], t),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(_selected),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(
                      _selected.isEmpty
                          ? (isAr ? 'تم' : 'Done')
                          : (isAr
                                ? 'تأكيد (${_selected.length})'
                                : 'Confirm (${_selected.length})'),
                      style: GoogleFonts.tajawal(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _emptyState(bool isAr, AppColorTokens t) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.people_outline_rounded, size: 40, color: t.textMuted),
            const SizedBox(height: 12),
            Text(
              isAr
                  ? 'لسه معندكش أي زملاء مجتمع تختار منهم.\nانضم لمجتمع الأول.'
                  : 'No community-mates to pick from yet.\nJoin a community first.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: t.textMuted, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }

  Widget _memberRow(CommunityMember member, AppColorTokens t) {
    final selected = _selected.contains(member.uid);
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.md),
      onTap: () => setState(
        () =>
            selected ? _selected.remove(member.uid) : _selected.add(member.uid),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: t.brandPrimary.withValues(alpha: 0.15),
              backgroundImage: member.photoUrl != null
                  ? NetworkImage(member.photoUrl!)
                  : null,
              child: member.photoUrl == null
                  ? Text(
                      member.displayName.isNotEmpty
                          ? member.displayName[0]
                          : '?',
                      style: TextStyle(
                        color: t.brandPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                member.displayName,
                style: GoogleFonts.tajawal(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: t.textPrimary,
                ),
              ),
            ),
            AnimatedContainer(
              duration: AppMotion.fast,
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? t.brandPrimary : null,
                border: Border.all(
                  color: selected ? t.brandPrimary : t.borderStrong,
                  width: 1.6,
                ),
              ),
              child: selected
                  ? Icon(CupertinoIcons.check_mark, size: 16, color: t.brandOnPrimary)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
