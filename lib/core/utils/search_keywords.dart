import 'package:mafqud/core/models/post_category.dart';
import 'package:mafqud/core/models/post_status.dart';

/// Firestore has no native full-text search — `arrayContainsAny` over a
/// pre-computed keyword array is the standard, well-documented way to
/// get real server-side search without a separate search service
/// (Algolia/Typesense/Meilisearch). This is genuinely more limited
/// than those — whole-word matching, no typo tolerance, no relevance
/// ranking beyond "how many words matched" — but it searches the
/// *entire* collection server-side instead of only whatever posts
/// happen to already be loaded on the client, which is what the old
/// substring-filter-over-the-loaded-feed approach was actually doing.
///
/// If search quality becomes a real problem at scale, the clean
/// upgrade path is a Cloud Function that mirrors new/updated posts
/// into a proper search service — this keyword array is deliberately
/// kept simple enough that swapping it out later doesn't require
/// touching every screen that searches.
class SearchKeywords {
  const SearchKeywords._();

  static const int maxKeywords = 40;
  static const int maxQueryTerms = 10; // Firestore's arrayContainsAny hard limit

  /// Builds the keyword set stored on a post document at write time.
  /// Includes both Arabic AND English category labels regardless of
  /// the author's current language, so switching app language never
  /// makes older posts unsearchable.
  static List<String> forPost({
    required String title,
    required String body,
    required String location,
    required PostCategory category,
    required PostStatus status,
  }) {
    final words = <String>{};

    void addText(String text) => words.addAll(_tokenize(text));

    addText(title);
    addText(body);
    addText(location);
    words.addAll(_tokenize(category.label(true)));
    words.addAll(_tokenize(category.label(false)));
    words.addAll(_tokenize(status.label(true)));
    words.addAll(_tokenize(status.label(false)));

    return words.take(maxKeywords).toList();
  }

  /// Tokenizes a search query typed by the user into the same
  /// normalized form used at write time, capped to Firestore's
  /// 10-term `arrayContainsAny` limit.
  static List<String> forQuery(String query) {
    return _tokenize(query).take(maxQueryTerms).toList();
  }

  static Iterable<String> _tokenize(String text) {
    final normalized = text.trim().toLowerCase();
    if (normalized.isEmpty) return const [];
    return normalized
        .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
        .where((word) => word.length >= 2);
  }
}
