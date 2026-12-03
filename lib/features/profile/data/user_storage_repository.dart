import 'dart:io';

import 'package:mafqud/core/services/media_storage_service.dart';

class UserStorageRepository {
  UserStorageRepository({MediaStorageService? media})
      : _media = media ?? MediaStorageService();

  final MediaStorageService _media;

  Future<String> uploadAvatar({required String uid, required File file}) {
    return _media.uploadImage(
      file: file,
      path: 'user_avatars/$uid/${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
  }

  Future<void> deleteByUrl(String url) => _media.deleteByUrl(url);
}
