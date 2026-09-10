import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:http/http.dart' as http;

/// Compile-time selectable media backend.
///
/// Default is Cloudinary so Mafqud can run without Firebase Cloud Storage,
/// which currently requires the Firebase Blaze plan. Set
/// `--dart-define=MAFQUD_STORAGE=firebase` only if you intentionally want
/// to keep using Firebase Storage.
class MediaStorageConfig {
  static const provider = String.fromEnvironment(
    'MAFQUD_STORAGE',
    defaultValue: 'cloudinary',
  );
  static const cloudName = String.fromEnvironment('CLOUDINARY_CLOUD_NAME');
  static const uploadPreset = String.fromEnvironment('CLOUDINARY_UPLOAD_PRESET');

  static bool get isCloudinary => provider.toLowerCase() == 'cloudinary';
  static bool get isFirebase => provider.toLowerCase() == 'firebase';

  static void validate() {
    if (!isCloudinary && !isFirebase) {
      throw StateError(
        'Unsupported MAFQUD_STORAGE="$provider". Use cloudinary or firebase.',
      );
    }
    if (isCloudinary && (cloudName.isEmpty || uploadPreset.isEmpty)) {
      throw StateError(
        'Cloudinary is selected but CLOUDINARY_CLOUD_NAME or '
        'CLOUDINARY_UPLOAD_PRESET is missing.',
      );
    }
  }
}

/// One media service shared by posts, communities and profiles.
/// Keeping the provider behind this boundary makes switching storage a
/// build-time configuration change instead of a rewrite of the app.
class MediaStorageService {
  MediaStorageService({FirebaseStorage? firebaseStorage})
      : _firebaseStorage = firebaseStorage ?? FirebaseStorage.instance;

  final FirebaseStorage _firebaseStorage;

  Future<String> uploadImage({
    required File file,
    required String path,
    void Function(double progress)? onProgress,
  }) async {
    MediaStorageConfig.validate();

    if (MediaStorageConfig.isFirebase) {
      final ref = _firebaseStorage.ref(path);
      final task = ref.putFile(
        file,
        SettableMetadata(contentType: 'image/jpeg'),
      );
      if (onProgress != null) {
        task.snapshotEvents.listen((snapshot) {
          if (snapshot.totalBytes > 0) {
            onProgress(snapshot.bytesTransferred / snapshot.totalBytes);
          }
        });
      }
      final snapshot = await task;
      onProgress?.call(1);
      return snapshot.ref.getDownloadURL();
    }

    final request = http.MultipartRequest(
      'POST',
      Uri.parse(
        'https://api.cloudinary.com/v1_1/${Uri.encodeComponent(MediaStorageConfig.cloudName)}/image/upload',
      ),
    )
      ..fields['upload_preset'] = MediaStorageConfig.uploadPreset
      ..fields['folder'] = _folderForPath(path)
      ..files.add(await http.MultipartFile.fromPath('file', file.path));

    final response = await request.send();
    final body = await response.stream.bytesToString();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('Cloudinary upload failed (${response.statusCode}): $body');
    }

    final url = _extractSecureUrl(body);
    onProgress?.call(1);
    return url;
  }

  Future<void> deleteByUrl(String url) async {
    if (MediaStorageConfig.isFirebase) {
      try {
        await _firebaseStorage.refFromURL(url).delete();
      } on FirebaseException {
        // Best-effort cleanup.
      }
      return;
    }

    // Cloudinary deletion requires a signed server-side destroy request.
    // Never put the Cloudinary API secret in a mobile app. The asset remains
    // intentionally intact until a trusted cleanup job/server is configured.
  }

  Future<void> deleteAll(Iterable<String> urls) async {
    await Future.wait(urls.map(deleteByUrl));
  }

  static String _folderForPath(String path) {
    final normalized = path.replaceAll('\\', '/').replaceAll(RegExp(r'^/+'), '');
    final parts = normalized.split('/');
    if (parts.length <= 1) return 'mafqud';
    return 'mafqud/${parts.take(parts.length - 1).join('/')}';
  }

  static String _extractSecureUrl(String body) {
    final match = RegExp(r'"secure_url"\s*:\s*"([^"]+)"').firstMatch(body);
    if (match == null) {
      throw StateError('Cloudinary returned no secure_url.');
    }
    return match.group(1)!;
  }
}
