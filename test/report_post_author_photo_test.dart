import 'package:flutter_test/flutter_test.dart';
import 'package:mafqud/core/models/post_category.dart';
import 'package:mafqud/core/models/post_status.dart';
import 'package:mafqud/core/models/report_post.dart';

void main() {
  test('author photo is presentation data and is not written to posts', () {
    final post = ReportPost(
      id: 'post-1',
      ownerUid: 'user-1',
      title: 'Lost keys',
      body: '',
      category: PostCategory.others,
      status: PostStatus.missing,
      location: '',
      imageUrls: const [],
      createdAt: DateTime(2026),
    ).copyWith(authorPhotoUrl: 'https://example.com/avatar.jpg');

    expect(post.authorPhotoUrl, 'https://example.com/avatar.jpg');
    expect(post.toRow().containsKey('author_photo_url'), isFalse);
  });
}
