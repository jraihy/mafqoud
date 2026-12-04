// GENERATED CODE - DO NOT MODIFY BY HAND
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'intl/messages_all.dart';

// **************************************************************************
// Generator: Flutter Intl IDE plugin
// Made by Localizely
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, lines_longer_than_80_chars
// ignore_for_file: join_return_with_assignment, prefer_final_in_for_each
// ignore_for_file: avoid_redundant_argument_values, avoid_escaping_inner_quotes

class S {
  S();

  static S? _current;

  static S get current {
    assert(_current != null,
        'No instance of S was loaded. Try to initialize the S delegate before accessing S.current.');
    return _current!;
  }

  static const AppLocalizationDelegate delegate = AppLocalizationDelegate();

  static Future<S> load(Locale locale) {
    final name = (locale.countryCode?.isEmpty ?? false)
        ? locale.languageCode
        : locale.toString();
    final localeName = Intl.canonicalizedLocale(name);
    return initializeMessages(localeName).then((_) {
      Intl.defaultLocale = localeName;
      final instance = S();
      S._current = instance;

      return instance;
    });
  }

  static S of(BuildContext context) {
    final instance = S.maybeOf(context);
    assert(instance != null,
        'No instance of S present in the widget tree. Did you add S.delegate in localizationsDelegates?');
    return instance!;
  }

  static S? maybeOf(BuildContext context) {
    return Localizations.of<S>(context, S);
  }

  /// `Mafqud`
  String get appName {
    return Intl.message(
      'Mafqud',
      name: 'appName',
      desc: 'The name of the application',
      args: [],
    );
  }

  /// `Arabic`
  String get arabicLang {
    return Intl.message(
      'Arabic',
      name: 'arabicLang',
      desc: 'Arabic language option name',
      args: [],
    );
  }

  /// `English`
  String get englishLang {
    return Intl.message(
      'English',
      name: 'englishLang',
      desc: 'English language option name',
      args: [],
    );
  }

  /// `🇸🇦`
  String get flagArabic {
    return Intl.message(
      '🇸🇦',
      name: 'flagArabic',
      desc: 'Emoji flag for Arabic language',
      args: [],
    );
  }

  /// `🇺🇸`
  String get flagEnglish {
    return Intl.message(
      '🇺🇸',
      name: 'flagEnglish',
      desc: 'Emoji flag for English language',
      args: [],
    );
  }

  /// `Google`
  String get google {
    return Intl.message(
      'Google',
      name: 'google',
      desc: 'Google brand name',
      args: [],
    );
  }

  /// `{count} km`
  String distanceKm(int count) {
    return Intl.message(
      '$count km',
      name: 'distanceKm',
      desc: 'Distance in kilometers',
      args: [count],
    );
  }

  /// `{current} / {total}`
  String imageIndexCounter(int current, int total) {
    return Intl.message(
      '$current / $total',
      name: 'imageIndexCounter',
      desc: 'Current image index out of total images with spaces',
      args: [current, total],
    );
  }

  /// `{current}/{total}`
  String imageIndexCompact(int current, int total) {
    return Intl.message(
      '$current/$total',
      name: 'imageIndexCompact',
      desc: 'Compact current image index out of total',
      args: [current, total],
    );
  }

  /// `{count}`
  String selectedCount(int count) {
    return Intl.message(
      '$count',
      name: 'selectedCount',
      desc: 'Selected item count',
      args: [count],
    );
  }

  /// `{count}`
  String photoCount(int count) {
    return Intl.message(
      '$count',
      name: 'photoCount',
      desc: 'Photo count indicator',
      args: [count],
    );
  }

  /// `{status} • {category}`
  String statusWithCategory(String status, String category) {
    return Intl.message(
      '$status • $category',
      name: 'statusWithCategory',
      desc: 'Combined post status and category label',
      args: [status, category],
    );
  }

  /// `{count}`
  String postsCount(int count) {
    return Intl.message(
      '$count',
      name: 'postsCount',
      desc: 'Number of posts',
      args: [count],
    );
  }

  /// `Status: {status}`
  String statusLabel(String status) {
    return Intl.message(
      'Status: $status',
      name: 'statusLabel',
      desc: 'Status prefix and label',
      args: [status],
    );
  }

  /// `{category} • {timeAgo}`
  String categoryWithTime(String category, String timeAgo) {
    return Intl.message(
      '$category • $timeAgo',
      name: 'categoryWithTime',
      desc: 'Combined category and relative time label',
      args: [category, timeAgo],
    );
  }

  /// `{count}`
  String likesCount(int count) {
    return Intl.message(
      '$count',
      name: 'likesCount',
      desc: 'Number of likes received',
      args: [count],
    );
  }

  /// `{count} members`
  String membersCount(int count) {
    return Intl.message(
      '$count members',
      name: 'membersCount',
      desc: 'Number of community members',
      args: [count],
    );
  }

  /// `{count} attached`
  String attachedPhotosCount(int count) {
    return Intl.message(
      '$count attached',
      name: 'attachedPhotosCount',
      desc: 'Number of attached photos',
      args: [count],
    );
  }
}

class AppLocalizationDelegate extends LocalizationsDelegate<S> {
  const AppLocalizationDelegate();

  List<Locale> get supportedLocales {
    return const <Locale>[
      Locale.fromSubtags(languageCode: 'ar'),
      Locale.fromSubtags(languageCode: 'en'),
    ];
  }

  @override
  bool isSupported(Locale locale) => _isSupported(locale);
  @override
  Future<S> load(Locale locale) => S.load(locale);
  @override
  bool shouldReload(AppLocalizationDelegate old) => false;

  bool _isSupported(Locale locale) {
    for (var supportedLocale in supportedLocales) {
      if (supportedLocale.languageCode == locale.languageCode) {
        return true;
      }
    }
    return false;
  }
}
