import 'package:flutter_test/flutter_test.dart';
import 'package:mafqud/core/models/report_post.dart';
import 'package:mafqud/core/models/report_issue.dart';
import 'package:mafqud/features/posts/domain/post_comment.dart';

void main() {
  group('PostResolution lifecycle & labels', () {
    test('fromStorage parses correctly with fallback to open', () {
      expect(PostResolution.fromStorage('open'), PostResolution.open);
      expect(
        PostResolution.fromStorage('underReview'),
        PostResolution.underReview,
      );
      expect(PostResolution.fromStorage('found'), PostResolution.found);
      expect(PostResolution.fromStorage('delivered'), PostResolution.delivered);
      expect(PostResolution.fromStorage('resolved'), PostResolution.resolved);
      expect(PostResolution.fromStorage('closed'), PostResolution.closed);
      expect(PostResolution.fromStorage('unknown_state'), PostResolution.open);
      expect(PostResolution.fromStorage(null), PostResolution.open);
    });

    test('isClosed flag correctly identifies closed states', () {
      expect(PostResolution.open.isClosed, isFalse);
      expect(PostResolution.underReview.isClosed, isFalse);
      expect(PostResolution.found.isClosed, isFalse);
      expect(PostResolution.delivered.isClosed, isTrue);
      expect(PostResolution.resolved.isClosed, isTrue);
      expect(PostResolution.closed.isClosed, isTrue);
    });

    test('bilingual labels return appropriate Arabic and English strings', () {
      expect(PostResolution.open.label(true), 'منشور نشط');
      expect(PostResolution.open.label(false), 'Active report');

      expect(PostResolution.underReview.label(true), 'قيد المراجعة');
      expect(PostResolution.underReview.label(false), 'Under review');

      expect(PostResolution.found.label(true), 'تم العثور عليه');
      expect(PostResolution.found.label(false), 'Found');

      expect(PostResolution.delivered.label(true), 'تم التسليم');
      expect(PostResolution.delivered.label(false), 'Delivered');

      expect(PostResolution.resolved.label(true), 'تمت استعادته');
      expect(PostResolution.resolved.label(false), 'Resolved');

      expect(PostResolution.closed.label(true), 'مغلق');
      expect(PostResolution.closed.label(false), 'Closed');
    });
  });

  group('ReportIssue model', () {
    test('toRow serializes Supabase columns', () {
      final now = DateTime(2026, 9, 10, 10, 0, 0);
      final issue = ReportIssue(
        id: 'rep-1',
        reporterUid: 'user-123',
        targetType: ReportTargetType.post,
        targetId: 'post-456',
        reason: 'spam',
        details: 'Spam post details',
        status: 'pending',
        createdAt: now,
      );

      final map = issue.toRow();
      expect(map['reporter_uid'], 'user-123');
      expect(map['target_type'], 'post');
      expect(map['target_id'], 'post-456');
      expect(map['reason'], 'spam');
      expect(map['details'], 'Spam post details');
      expect(map['status'], 'pending');
    });

    test('ReportTargetType fromStorage defaults to post', () {
      expect(ReportTargetType.fromStorage('user'), ReportTargetType.user);
      expect(ReportTargetType.fromStorage('post'), ReportTargetType.post);
      expect(ReportTargetType.fromStorage('other'), ReportTargetType.post);
      expect(ReportTargetType.fromStorage(null), ReportTargetType.post);
    });
  });

  group('PostComment clues & leads', () {
    test(
      'toRow uses Supabase column names and leaves server-owned pin state out',
      () {
        final now = DateTime(2026, 9, 10, 10, 0, 0);
        final comment = PostComment(
          id: 'c-1',
          authorUid: 'user-789',
          authorName: 'أحمد',
          text: 'شاهدت الشخص قرب محطة الحافلات',
          createdAt: now,
          isClue: true,
          isPinned: true,
        );

        final map = comment.toRow(postId: 'post-123');
        expect(map['post_id'], 'post-123');
        expect(map['author_uid'], 'user-789');
        expect(map['author_name'], 'أحمد');
        expect(map['is_clue'], isTrue);
        expect(map.containsKey('is_pinned'), isFalse);
      },
    );

    test('comment sorting puts pinned first then clue then createdAt', () {
      final t1 = DateTime(2026, 9, 10, 10, 0);
      final t2 = DateTime(2026, 9, 10, 11, 0);
      final t3 = DateTime(2026, 9, 10, 12, 0);

      final normalNew = PostComment(
        id: '1',
        authorUid: 'u1',
        authorName: 'A',
        text: 'normal',
        createdAt: t3,
      );
      final clueOld = PostComment(
        id: '2',
        authorUid: 'u2',
        authorName: 'B',
        text: 'clue',
        createdAt: t1,
        isClue: true,
      );
      final pinnedOld = PostComment(
        id: '3',
        authorUid: 'u3',
        authorName: 'C',
        text: 'pinned',
        createdAt: t2,
        isPinned: true,
      );

      final list = [normalNew, clueOld, pinnedOld];
      list.sort((a, b) {
        if (a.isPinned && !b.isPinned) return -1;
        if (!a.isPinned && b.isPinned) return 1;
        if (a.isClue && !b.isClue) return -1;
        if (!a.isClue && b.isClue) return 1;
        return b.createdAt.compareTo(a.createdAt);
      });

      expect(list[0].id, '3'); // pinned first
      expect(list[1].id, '2'); // clue second
      expect(list[2].id, '1'); // normal newest third
    });
  });
}
