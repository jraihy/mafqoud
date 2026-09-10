import 'dart:io';

import 'package:mafqud/core/services/media_storage_service.dart';

class CommunityStorageRepository {
  CommunityStorageRepository({MediaStorageService? media})
      : _media = media ?? MediaStorageService();

  final MediaStorageService _media;

  Future<String> uploadCoverImage({
    required String communityId,
    required File file,
  }) {
    return _media.uploadImage(
      file: file,
      path: 'community_images/$communityId/cover.jpg',
    );
  }

  Future<void> deleteByUrl(String url) => _media.deleteByUrl(url);
}
