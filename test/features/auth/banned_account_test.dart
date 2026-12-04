import 'package:flutter_test/flutter_test.dart';
import 'package:mafqud/features/auth/domain/app_user.dart';

void main() {
  group('AppUser banned grace period fields', () {
    test('fromRow defaults active account status cleanly', () {
      final user = AppUser.fromRow(<String, dynamic>{
        'id': 'uid-active-1',
        'full_name': 'Nadia Hassan',
        'email': 'nadia@example.com',
      });

      expect(user.accountStatus, 'active');
      expect(user.isBannedGrace, isFalse);
      expect(user.banReason, '');
      expect(user.bannedAt, isNull);
      expect(user.deletionScheduledAt, isNull);
      expect(user.daysUntilDeletion, 0);
    });

    test('fromRow parses banned_grace status, reason, and timestamps', () {
      final bannedAt = DateTime.now().toUtc().subtract(const Duration(days: 2));
      final scheduledAt = DateTime.now().toUtc().add(const Duration(days: 12));

      final user = AppUser.fromRow(<String, dynamic>{
        'id': 'uid-banned-1',
        'full_name': 'Suspended User',
        'email': 'suspended@example.com',
        'account_status': 'banned_grace',
        'ban_reason': 'Repeated false reports',
        'banned_at': bannedAt.toIso8601String(),
        'deletion_scheduled_at': scheduledAt.toIso8601String(),
      });

      expect(user.accountStatus, 'banned_grace');
      expect(user.isBannedGrace, isTrue);
      expect(user.banReason, 'Repeated false reports');
      expect(user.bannedAt, bannedAt);
      expect(user.deletionScheduledAt, scheduledAt);
      expect(user.daysUntilDeletion, 12);
    });

    test('fromRow defensively ignores malformed timestamps', () {
      final user = AppUser.fromRow(<String, dynamic>{
        'id': 'uid-bad-dates',
        'account_status': 'banned_grace',
        'banned_at': 'not-a-date',
        'deletion_scheduled_at': 'also-not-a-date',
      });

      expect(user.isBannedGrace, isTrue);
      expect(user.bannedAt, isNull);
      expect(user.deletionScheduledAt, isNull);
      expect(user.daysUntilDeletion, 0);
    });

    test('daysUntilDeletion clamps between 0 and 14', () {
      final pastUser = AppUser(
        uid: 'uid-past',
        fullName: 'Past',
        email: 'past@example.com',
        accountStatus: 'banned_grace',
        deletionScheduledAt: DateTime.now().toUtc().subtract(
          const Duration(hours: 3),
        ),
      );
      expect(pastUser.daysUntilDeletion, 0);

      final farFutureUser = AppUser(
        uid: 'uid-future',
        fullName: 'Future',
        email: 'future@example.com',
        accountStatus: 'banned_grace',
        deletionScheduledAt: DateTime.now().toUtc().add(
          const Duration(days: 30),
        ),
      );
      expect(farFutureUser.daysUntilDeletion, 14);

      final midGraceUser = AppUser(
        uid: 'uid-mid',
        fullName: 'Mid',
        email: 'mid@example.com',
        accountStatus: 'banned_grace',
        deletionScheduledAt: DateTime.now().toUtc().add(
          const Duration(days: 5),
        ),
      );
      expect(midGraceUser.daysUntilDeletion, 5);
    });

    test('toRow never writes server-managed ban or deletion fields', () {
      final user = AppUser(
        uid: 'uid-banned-2',
        fullName: 'Test User',
        email: 'test@example.com',
        accountStatus: 'banned_grace',
        banReason: 'Spam',
        bannedAt: DateTime.utc(2026, 12, 1),
        deletionScheduledAt: DateTime.utc(2026, 12, 15),
      );

      final row = user.toRow();

      expect(row.containsKey('account_status'), isFalse);
      expect(row.containsKey('ban_reason'), isFalse);
      expect(row.containsKey('banned_at'), isFalse);
      expect(row.containsKey('deletion_scheduled_at'), isFalse);
    });
  });
}
