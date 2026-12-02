import 'dart:io';

import 'package:mafqud/core/services/supabase_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MediaStorageConfig {
  static const bucket = 'mafqud-media';
}

class MediaStorageService {
  MediaStorageService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<String> uploadImage({
    required File file,
    required String path,
    void Function(double progress)? onProgress,
  }) async {
    final normalizedPath = _normalizePath(path);
    await _client.storage
        .from(MediaStorageConfig.bucket)
        .upload(
          normalizedPath,
          file,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: true,
          ),
        );
    onProgress?.call(1);
    return _client.storage
        .from(MediaStorageConfig.bucket)
        .getPublicUrl(normalizedPath);
  }

  Future<void> deleteByUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) throw FormatException('Invalid media URL.', url);
    final configuredHost = Uri.parse(SupabaseConfig.url).host;
    if (uri.host != configuredHost) return;
    final segments = uri.pathSegments;
    final publicIndex = segments.indexOf('public');
    if (publicIndex < 0 ||
        publicIndex + 2 >= segments.length ||
        segments[publicIndex + 1] != MediaStorageConfig.bucket) {
      return;
    }
    final objectSegments = segments.skip(publicIndex + 2).toList();
    if (objectSegments.any((segment) => segment == '.' || segment == '..')) {
      throw FormatException('Media URL contains an invalid object path.', url);
    }
    final path = objectSegments.join('/');
    await _client.storage.from(MediaStorageConfig.bucket).remove([path]);
  }

  Future<void> deleteAll(Iterable<String> urls) async {
    await Future.wait(urls.map(deleteByUrl));
  }

  static String _normalizePath(String path) {
    final normalized = path
        .replaceAll('\\', '/')
        .replaceAll(RegExp(r'^/+'), '');
    if (normalized.isEmpty || normalized.split('/').contains('..')) {
      throw ArgumentError.value(
        path,
        'path',
        'A valid storage object path is required.',
      );
    }
    return normalized;
  }
}
