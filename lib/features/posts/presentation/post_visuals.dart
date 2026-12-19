import 'package:material_ui/material_ui.dart';
import 'package:mafqud/core/models/post_status.dart';
import 'package:mafqud/core/models/report_post.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';

/// `post.accent(context)` instead of a hardcoded `AppColors.urgent`
/// baked into the model — this is what makes post-status colors
/// correctly repaint when the user switches to dark mode.
extension PostVisuals on ReportPost {
  Color accent(AppColorTokens t) => switch (status) {
    PostStatus.missing => t.statusUrgent,
    PostStatus.found => t.statusFound,
    PostStatus.announcement => t.brandPrimary,
  };

  Color accentContainer(AppColorTokens t) => switch (status) {
    PostStatus.missing => t.statusUrgentContainer,
    PostStatus.found => t.statusFoundContainer,
    PostStatus.announcement => t.brandPrimary.withValues(alpha: 0.1),
  };

  IconData get statusIcon => switch (status) {
    PostStatus.missing => Icons.search_rounded,
    PostStatus.found => Icons.check_circle_rounded,
    PostStatus.announcement => Icons.campaign_rounded,
  };
}
