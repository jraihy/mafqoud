import 'package:flutter_test/flutter_test.dart';
import 'package:mafqud/features/notifications/domain/app_notification.dart';

void main() {
  test('parses report link and read state from Supabase row', () {
    final notification = AppNotification.fromRow({
      'id': 'notification-1',
      'type': 'comment',
      'title': 'New comment',
      'body': 'A user commented on your report',
      'report_id': 'report-1',
      'is_read': true,
      'created_at': '2026-11-30T12:00:00Z',
      'data': {'commentId': 'comment-1'},
    });

    expect(notification.reportId, 'report-1');
    expect(notification.isRead, isTrue);
    expect(notification.data['commentId'], 'comment-1');
  });

  test('defaults unread notifications to unread', () {
    final notification = AppNotification.fromRow({
      'id': 'notification-2',
      'type': 'comment',
      'title': 'New comment',
      'body': 'A user commented on your report',
      'is_read': false,
    });

    expect(notification.isRead, isFalse);
    expect(notification.reportId, isNull);
  });
}
