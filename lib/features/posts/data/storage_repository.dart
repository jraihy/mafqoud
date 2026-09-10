import 'dart:io';

import 'package:mafqud/core/services/media_storage_service.dart';

class PostImageUploadResult {
  const PostImageUploadResult(this.downloadUrl);
  final String downloadUrl;
}

class StorageRepository {
  StorageRepository({MediaStorageService? media})
      : _media = media ?? MediaStorageService();

  final MediaStorageService _media;

  Future<String> uploadPostImage({
    required String uid,
    required String postId,
    required File file,
    required int index,
    void Function(double progress)? onProgress,
  }) {
    return _media.uploadImage(
      file: file,
      path: 'post_images/$uid/$postId/$index.jpg',
      onProgress: onProgress,
    );
  }

  Future<void> deleteByUrl(String url) => _media.deleteByUrl(url);

  Future<void> deleteAll(List<String> urls) => _media.deleteAll(urls);
}
