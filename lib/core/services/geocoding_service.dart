import 'dart:convert';
import 'package:http/http.dart' as http;

/// Service for converting GPS coordinates into human-readable street/neighborhood/city addresses.
class GeocodingService {
  GeocodingService._();
  static final GeocodingService instance = GeocodingService._();

  /// Reverse geocodes latitude and longitude into a localized address string.
  /// Uses OpenStreetMap Nominatim with a short timeout to prevent UI freezes.
  Future<String?> reverseGeocode({
    required double latitude,
    required double longitude,
    required bool isArabic,
  }) async {
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse'
        '?format=json'
        '&lat=$latitude'
        '&lon=$longitude'
        '&zoom=16'
        '&addressdetails=1'
        '&accept-language=${isArabic ? "ar" : "en"}',
      );

      final response = await http.get(
        uri,
        headers: {
          'User-Agent': 'MafqudApp/1.0 (contact@mafqud.app)',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        final address = data['address'] as Map<String, dynamic>?;

        if (address != null) {
          final district = address['neighbourhood'] ??
              address['suburb'] ??
              address['quarter'] ??
              address['residential'] ??
              address['city_district'];
          final city = address['city'] ??
              address['town'] ??
              address['village'] ??
              address['county'] ??
              address['state'];

          if (district != null && city != null) {
            return '$district، $city';
          } else if (district != null) {
            return district.toString();
          } else if (city != null) {
            return city.toString();
          }
        }

        final displayName = data['display_name'] as String?;
        if (displayName != null && displayName.isNotEmpty) {
          final parts = displayName.split(',').map((s) => s.trim()).toList();
          if (parts.length >= 2) {
            return '${parts[0]}، ${parts[1]}';
          }
          return parts[0];
        }
      }
    } catch (_) {
      // Gracefully ignore network errors or timeouts
    }
    return null;
  }
}
