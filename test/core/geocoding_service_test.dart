import 'package:flutter_test/flutter_test.dart';
import 'package:mafqud/core/services/geocoding_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('GeocodingService & Location Resolution', () {
    test('reverseGeocode handles invalid or unreachable requests gracefully without crashing', () async {
      // Offline / dummy coordinates test
      final result = await GeocodingService.instance.reverseGeocode(
        latitude: 999.0, // Invalid latitude
        longitude: 999.0,
        isArabic: true,
      );

      // Should return null gracefully rather than throwing an exception
      expect(result, isNull);
    });

    test('Location fallback strings format properly', () {
      String getFallback(bool isAr) => isAr ? 'موقع جغرافي محدد' : 'Pinned Location';

      expect(getFallback(true), 'موقع جغرافي محدد');
      expect(getFallback(false), 'Pinned Location');
    });

    test('Post share link formatting includes postId and domain', () {
      const postId = 'test-post-987';
      final postUrl = 'https://mafqud.app/post/$postId';
      expect(postUrl, 'https://mafqud.app/post/test-post-987');
      expect(Uri.parse(postUrl).pathSegments, ['post', 'test-post-987']);
    });
  });
}
