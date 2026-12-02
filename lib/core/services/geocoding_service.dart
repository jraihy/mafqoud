import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Service for converting GPS coordinates into human-readable street/neighborhood/city addresses.
class GeocodingService {
  GeocodingService._();
  static final GeocodingService instance = GeocodingService._();

  final Map<String, String> _cache = <String, String>{};
  static const int _maxCacheEntries = 200;

  /// Reverse geocodes latitude and longitude into a localized address string.
  /// Uses OpenStreetMap Nominatim with a short timeout to prevent UI freezes.
  Future<String?> reverseGeocode({
    required double latitude,
    required double longitude,
    required bool isArabic,
  }) async {
    final cacheKey =
        '${latitude.toStringAsFixed(3)},${longitude.toStringAsFixed(3)},${isArabic ? 'ar' : 'en'}';
    final cached = _cache[cacheKey];
    if (cached != null) return cached;

    final separator = isArabic ? '، ' : ', ';
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'json',
        'lat': latitude.toString(),
        'lon': longitude.toString(),
        'zoom': '16',
        'addressdetails': '1',
        'accept-language': isArabic ? 'ar' : 'en',
      });

      final response = await http.get(
        uri,
        headers: const {
          'User-Agent': 'MafqudApp/1.0 (contact@mafqud.app)',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 4));

      if (response.statusCode != 200) {
        debugPrint(
          'GeocodingService: non-200 status (${response.statusCode}) for $cacheKey',
        );
        return null;
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        debugPrint(
          'GeocodingService: unexpected payload type ${decoded.runtimeType}',
        );
        return null;
      }

      String? resolved;
      final addressRaw = decoded['address'];
      if (addressRaw is Map<String, dynamic>) {
        final district =
            addressRaw['neighbourhood'] ??
            addressRaw['suburb'] ??
            addressRaw['quarter'] ??
            addressRaw['residential'] ??
            addressRaw['city_district'];
        final city =
            addressRaw['city'] ??
            addressRaw['town'] ??
            addressRaw['village'] ??
            addressRaw['county'] ??
            addressRaw['state'];

        if (district != null && city != null) {
          resolved = '$district$separator$city';
        } else if (district != null) {
          resolved = district.toString();
        } else if (city != null) {
          resolved = city.toString();
        }
      }

      if (resolved == null) {
        final displayName = decoded['display_name']?.toString();
        if (displayName != null && displayName.isNotEmpty) {
          final parts = displayName.split(',').map((s) => s.trim()).toList();
          if (parts.length >= 2) {
            resolved = '${parts[0]}$separator${parts[1]}';
          } else {
            resolved = parts[0];
          }
        }
      }

      if (resolved != null && resolved.isNotEmpty) {
        if (_cache.length >= _maxCacheEntries) {
          _cache.remove(_cache.keys.first);
        }
        _cache[cacheKey] = resolved;
      }
      return resolved;
    } catch (e) {
      debugPrint('GeocodingService: reverseGeocode error: $e');
      return null;
    }
  }
}
