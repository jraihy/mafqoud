import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mafqud/core/models/geo_point.dart';
import 'package:mafqud/core/models/post_category.dart';
import 'package:mafqud/core/models/post_status.dart';
import 'package:mafqud/core/models/report_post.dart';

void main() {
  group('Feed Sorting Logic Tests', () {
    late ReportPost postOldClosed;
    late ReportPost postNewOpen;
    late ReportPost postInteractive;
    late ReportPost postNear;
    late ReportPost postFar;

    setUp(() {
      final t1 = DateTime(2026, 9, 1);
      final t2 = DateTime(2026, 9, 5);
      final t3 = DateTime(2026, 9, 10);

      postOldClosed = ReportPost(
        id: 'p1',
        ownerUid: 'u1',
        title: 'Old Closed Post',
        body: 'Body 1',
        category: PostCategory.electronics,
        status: PostStatus.missing,
        resolution: PostResolution.closed,
        location: 'Cairo',
        imageUrls: const [],
        createdAt: t1,
        likedBy: const ['u1'],
        commentsCount: 1,
      );

      postNewOpen = ReportPost(
        id: 'p2',
        ownerUid: 'u2',
        title: 'New Active Post',
        body: 'Body 2',
        category: PostCategory.documents,
        status: PostStatus.missing,
        resolution: PostResolution.open,
        location: 'Giza',
        imageUrls: const [],
        createdAt: t3,
        likedBy: const [],
        commentsCount: 0,
      );

      postInteractive = ReportPost(
        id: 'p3',
        ownerUid: 'u3',
        title: 'Highly Interactive Post',
        body: 'Body 3',
        category: PostCategory.people,
        status: PostStatus.missing,
        resolution: PostResolution.open,
        location: 'Alexandria',
        imageUrls: const [],
        createdAt: t2,
        likedBy: const ['u1', 'u2', 'u3', 'u4'],
        commentsCount: 15,
      );

      postNear = ReportPost(
        id: 'p4',
        ownerUid: 'u4',
        title: 'Near Post (Maadi)',
        body: 'Body 4',
        category: PostCategory.others,
        status: PostStatus.found,
        resolution: PostResolution.open,
        location: 'Maadi',
        imageUrls: const [],
        createdAt: t2,
        geoPoint: const GeoPoint(29.9602, 31.2569), // Maadi
      );

      postFar = ReportPost(
        id: 'p5',
        ownerUid: 'u5',
        title: 'Far Post (Alexandria)',
        body: 'Body 5',
        category: PostCategory.others,
        status: PostStatus.found,
        resolution: PostResolution.open,
        location: 'Alexandria',
        imageUrls: const [],
        createdAt: t2,
        geoPoint: const GeoPoint(31.2001, 29.9187), // Alexandria
      );
    });

    test(
      'activeFirst sort mode prioritizes open reports before closed reports',
      () {
        final list = [postOldClosed, postNewOpen, postInteractive];
        list.sort((a, b) {
          if (a.resolution.isClosed != b.resolution.isClosed) {
            return a.resolution.isClosed ? 1 : -1;
          }
          return b.createdAt.compareTo(a.createdAt);
        });

        expect(list.first.resolution.isClosed, isFalse);
        expect(list.last.id, postOldClosed.id);
      },
    );

    test('newest sort mode orders strictly by createdAt descending', () {
      final list = [postOldClosed, postInteractive, postNewOpen];
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      expect(list[0].id, postNewOpen.id);
      expect(list[1].id, postInteractive.id);
      expect(list[2].id, postOldClosed.id);
    });

    test('mostInteractive sort mode orders by sum of comments and likes', () {
      final list = [postNewOpen, postOldClosed, postInteractive];
      list.sort((a, b) {
        final scoreA = a.commentsCount + a.likedBy.length;
        final scoreB = b.commentsCount + b.likedBy.length;
        return scoreB.compareTo(scoreA);
      });

      expect(list.first.id, postInteractive.id);
      expect(list.last.id, postNewOpen.id);
    });

    test('nearest sort mode calculates geographical distance correctly', () {
      // User is in Maadi (29.9600, 31.2560)
      const userLat = 29.9600;
      const userLng = 31.2560;

      final list = [postFar, postNear];
      list.sort((a, b) {
        if (a.geoPoint == null) return 1;
        if (b.geoPoint == null) return -1;
        final distA = Geolocator.distanceBetween(
          userLat,
          userLng,
          a.geoPoint!.latitude,
          a.geoPoint!.longitude,
        );
        final distB = Geolocator.distanceBetween(
          userLat,
          userLng,
          b.geoPoint!.latitude,
          b.geoPoint!.longitude,
        );
        return distA.compareTo(distB);
      });

      expect(list.first.id, postNear.id);
      expect(list.last.id, postFar.id);
    });
  });
}
