// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a en locale. All the
// messages from the main program should be duplicated here with the same
// function name.

// Ignore issues from commonly used lints in this file.
// ignore_for_file:unnecessary_brace_in_string_interps, unnecessary_new
// ignore_for_file:prefer_single_quotes,comment_references, directives_ordering
// ignore_for_file:annotate_overrides,prefer_generic_function_type_aliases
// ignore_for_file:unused_import, file_names, avoid_escaping_inner_quotes
// ignore_for_file:unnecessary_string_interpolations, unnecessary_string_escapes

import 'package:intl/intl.dart';
import 'package:intl/message_lookup_by_library.dart';

final messages = new MessageLookup();

typedef String MessageIfAbsent(String messageStr, List<dynamic> args);

class MessageLookup extends MessageLookupByLibrary {
  String get localeName => 'en';

  static String m0(count) => "${count} attached";

  static String m1(category, timeAgo) => "${category} • ${timeAgo}";

  static String m2(count) => "${count} km";

  static String m3(current, total) => "${current}/${total}";

  static String m4(current, total) => "${current} / ${total}";

  static String m5(count) => "${count}";

  static String m6(count) => "${count} members";

  static String m7(count) => "${count}";

  static String m8(count) => "${count}";

  static String m9(count) => "${count}";

  static String m10(status) => "Status: ${status}";

  static String m11(status, category) => "${status} • ${category}";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
        "appName": MessageLookupByLibrary.simpleMessage("Mafqud"),
        "arabicLang": MessageLookupByLibrary.simpleMessage("Arabic"),
        "attachedPhotosCount": m0,
        "categoryWithTime": m1,
        "distanceKm": m2,
        "englishLang": MessageLookupByLibrary.simpleMessage("English"),
        "flagArabic": MessageLookupByLibrary.simpleMessage("🇸🇦"),
        "flagEnglish": MessageLookupByLibrary.simpleMessage("🇺🇸"),
        "google": MessageLookupByLibrary.simpleMessage("Google"),
        "imageIndexCompact": m3,
        "imageIndexCounter": m4,
        "likesCount": m5,
        "membersCount": m6,
        "photoCount": m7,
        "postsCount": m8,
        "selectedCount": m9,
        "statusLabel": m10,
        "statusWithCategory": m11,
      };
}
