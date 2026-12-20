import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';
import 'package:mafqud/features/profile/application/profile_providers.dart';

class PostAuthorAvatar extends ConsumerWidget {
  const PostAuthorAvatar({
    required this.photoUrl,
    required this.tokens,
    this.ownerUid,
    this.radius = 15,
    super.key,
  });

  final String? photoUrl;
  final String? ownerUid;
  final AppColorTokens tokens;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    var url = photoUrl?.trim();

    if ((url == null || url.isEmpty) && ownerUid != null && ownerUid!.isNotEmpty) {
      final memberProfile = ref.watch(userProfileByUidProvider(ownerUid!)).value;
      if (memberProfile?.photoUrl != null && memberProfile!.photoUrl!.trim().isNotEmpty) {
        url = memberProfile.photoUrl!.trim();
      }
    }

    if (url == null || url.isEmpty) return _placeholder();

    return ClipOval(
      child: SizedBox.square(
        dimension: radius * 2,
        child: Image.network(
          url,
          fit: BoxFit.cover,
          cacheWidth: (radius * 2 * 3).round(),
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return _placeholder();
          },
          errorBuilder: (context, error, stackTrace) => _placeholder(),
        ),
      ),
    );
  }

  Widget _placeholder() {
    return CircleAvatar(
      radius: radius,
      backgroundColor: tokens.brandPrimary.withValues(alpha: 0.12),
      child: Icon(
        Icons.person_outline_rounded,
        size: radius * 1.1,
        color: tokens.brandPrimary,
      ),
    );
  }
}
