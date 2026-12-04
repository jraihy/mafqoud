import 'package:material_ui/material_ui.dart';
import 'package:mafqud/core/models/post_status.dart';
import 'package:mafqud/core/models/report_post.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';

/// `post.accent(context)` instead of a hardcoded `AppColors.urgent`
/// baked into the model — this is what makes post-status colors
/// correctly repaint when the user switches to dark mode.
extension PostVisuals on ReportPost {
  Color accent(AppColorTokens t) =>
      status == PostStatus.missing ? t.statusUrgent : t.statusFound;

  Color accentContainer(AppColorTokens t) => status == PostStatus.missing
      ? t.statusUrgentContainer
      : t.statusFoundContainer;

  IconData get statusIcon => status == PostStatus.missing
      ? Icons.search_rounded
      : Icons.check_circle_rounded;
}
