import 'package:material_ui/material_ui.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';

/// A shared card container used by all settings sections.
class ProfileSettingsCard extends StatelessWidget {
  const ProfileSettingsCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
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
}
