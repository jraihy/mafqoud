/// Stored in Firestore as a plain lowercase string ('missing' / 'found'),
/// completely independent of display language.
///
/// The old implementation compared localized strings directly
/// (`status == 'مفقود'`) and then had to bolt on an alias-matching map
/// (`PostsStore._statusAliases`) just to make Arabic/English filters
/// agree with each other — a real bug source. An enum removes the
/// entire class of bug: there is only ever one canonical value.
enum PostStatus {
  missing,
  found,
  announcement;

  String get storageValue => name;

  static PostStatus fromStorage(String? value) {
    return PostStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => PostStatus.missing,
    );
  }

  String label(bool isArabic) => switch (this) {
    PostStatus.missing => isArabic ? 'مفقود' : 'Missing',
    PostStatus.found => isArabic ? 'موجود' : 'Found',
    PostStatus.announcement => isArabic ? 'منشور إداري' : 'Admin post',
  };
}
