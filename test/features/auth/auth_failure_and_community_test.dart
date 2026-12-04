import 'package:flutter_test/flutter_test.dart';
import 'package:mafqud/features/auth/domain/auth_failure.dart';
import 'package:mafqud/features/communities/domain/community.dart';

void main() {
  group('AuthFailure.message', () {
    test('returns Arabic and English messages for same-password', () {
      const failure = AuthFailure('same-password');
      expect(
        failure.message(true),
        'يجب أن تختلف كلمة المرور الجديدة عن كلمة المرور الحالية.',
      );
      expect(
        failure.message(false),
        'Your new password must be different from your current password.',
      );
    });

    test('returns Arabic and English messages for email-already-in-use', () {
      const failure = AuthFailure('email-already-in-use');
      expect(failure.message(true), 'هذا البريد الإلكتروني مستخدم بالفعل.');
      expect(failure.message(false), 'This email is already registered.');
    });

    test('returns Arabic and English messages for network-request-failed', () {
      const failure = AuthFailure('network-request-failed');
      expect(failure.message(true), 'تحقق من اتصالك بالإنترنت.');
      expect(failure.message(false), 'Check your internet connection.');
    });

    test(
      'returns Arabic and English messages for google-configuration with intact تحقق',
      () {
        const failure = AuthFailure('google-configuration');
        final ar = failure.message(true);
        final en = failure.message(false);

        expect(ar, contains('تحقق'));
        expect(
          ar,
          'إعدادات Google غير مكتملة. تحقق من معرّف التطبيق وبصمة SHA-1.',
        );
        expect(
          en,
          'Google sign-in is misconfigured. Check the app ID and SHA-1 fingerprint.',
        );
      },
    );
  });

  group('Community.fromRow', () {
    test('defensively handles null and malformed fields', () {
      final before = DateTime.now();
      final community = Community.fromRow(<String, dynamic>{
        'id': null,
        'name': null,
        'description': null,
        'creator_uid': null,
        'admin_uids': null,
        'member_count': null,
        'created_at': 'not-a-valid-timestamp',
        'image_url': null,
        'rules': null,
      });
      final after = DateTime.now();

      expect(community.id, '');
      expect(community.name, '');
      expect(community.description, '');
      expect(community.creatorUid, '');
      expect(community.adminUids, isEmpty);
      expect(community.memberCount, 0);
      expect(community.imageUrl, isNull);
      expect(community.rules, isEmpty);
      expect(
        community.createdAt.isAfter(before.subtract(const Duration(seconds: 1))),
        isTrue,
      );
      expect(
        community.createdAt.isBefore(after.add(const Duration(seconds: 1))),
        isTrue,
      );
    });

    test('filters non-string entries in admin_uids and rules and stringifies non-string id', () {
      final community = Community.fromRow(<String, dynamic>{
        'id': 42,
        'name': 'Cairo Helpers',
        'description': 'Neighborhood search team',
        'creator_uid': 'creator-1',
        'admin_uids': <dynamic>['admin-1', 123, null, 'admin-2', true],
        'member_count': 15.0,
        'created_at': null,
        'rules': <dynamic>['Rule 1', 99, null, 'Rule 2'],
      });

      expect(community.id, '42');
      expect(community.adminUids, <String>['admin-1', 'admin-2']);
      expect(community.rules, <String>['Rule 1', 'Rule 2']);
      expect(community.memberCount, 15);
      expect(community.isAdmin('creator-1'), isTrue);
      expect(community.isAdmin('admin-2'), isTrue);
      expect(community.isAdmin('random-user'), isFalse);
    });

    test('parses valid ISO-8601 created_at accurately', () {
      final community = Community.fromRow(<String, dynamic>{
        'id': 'comm-123',
        'name': 'Alexandria',
        'created_at': '2026-05-10T14:30:00.000Z',
      });

      expect(community.id, 'comm-123');
      expect(community.createdAt, DateTime.utc(2026, 5, 10, 14, 30));
    });
  });
}
