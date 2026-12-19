import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mafqud/core/models/report_post.dart';
import 'package:mafqud/core/theme/theme_extensions.dart';
import 'package:mafqud/core/utils/time_ago.dart';
import 'package:mafqud/features/posts/presentation/pages/post_detail_page.dart';
import 'package:mafqud/features/posts/presentation/widgets/post_author_avatar.dart';
import 'package:mafqud/features/posts/presentation/post_visuals.dart';

class CompactPostCard extends StatelessWidget {
  const CompactPostCard({
    super.key,
    required this.post,
    required this.isAr,
  });

  final ReportPost post;
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final accent = post.accent(t);
    final hasPhoto = post.imageUrls.isNotEmpty;

    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PostDetailPage(postId: post.id),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: t.surfaceCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: t.borderSubtle),
          boxShadow: [
            BoxShadow(
              color: t.shadow.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image / Placeholder Banner
            Expanded(
              flex: 5,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (hasPhoto)
                    Image.network(
                      post.imageUrls.first,
                      fit: BoxFit.cover,
                      cacheWidth: 400,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: t.surfaceElevated,
                        child: Icon(post.category.icon, color: accent, size: 36),
                      ),
                    )
                  else
                    Container(
                      color: accent.withValues(alpha: 0.12),
                      child: Icon(post.category.icon, color: accent, size: 38),
                    ),
                  // Status Pill
                  PositionedDirectional(
                    top: 8,
                    start: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: post.accent(t),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        post.status.label(isAr),
                        style: GoogleFonts.notoNaskhArabic(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: t.textOnBrand,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Text Info
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      post.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.notoNaskhArabic(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: t.textPrimary,
                        height: 1.25,
                      ),
                    ),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: t.textMuted,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            post.location.isNotEmpty
                                ? post.location
                                : (isAr ? 'الموقع غير محدد' : 'Unknown'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.notoNaskhArabic(
                              fontSize: 10.5,
                              color: t.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        PostAuthorAvatar(
                          photoUrl: post.authorPhotoUrl,
                          tokens: t,
                          radius: 10,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            post.reporterName.isNotEmpty
                                ? post.reporterName
                                : (isAr ? 'مستخدم' : 'User'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.notoNaskhArabic(
                              fontSize: 10.5,
                              color: t.textSecondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            timeAgoLabel(post.createdAt, isArabic: isAr),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              color: t.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.favorite_rounded,
                              size: 12,
                              color: t.brandPrimary,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${post.likesCount}',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: t.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 200.ms);
  }
}
