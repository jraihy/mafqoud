import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mafqud/core/services/app_feedback.dart';
import 'package:mafqud/core/services/app_settings_store.dart';

class AppNotificationItem {
  AppNotificationItem({
    required this.title,
    String? timeLabel,
    DateTime? createdAt,
    this.type = 'system',
    this.data = const {},
    this.isNew = true,
  }) : createdAt = createdAt ?? DateTime.now(),
       _legacyTimeLabel = timeLabel;

  final String title;
  final DateTime createdAt;
  final String? _legacyTimeLabel;
  final String type;
  final Map<String, dynamic> data;
  bool isNew;

  String get timeLabel {
    final diff = DateTime.now().difference(createdAt);
    final isAr = AppSettingsStore.instance.isArabic;
    if (diff.inSeconds < 60) {
      return isAr ? 'الآن' : 'Just now';
    }
    if (diff.inMinutes < 60) {
      final m = diff.inMinutes;
      return isAr ? 'منذ $m د' : '${m}m ago';
    }
    if (diff.inHours < 24) {
      final h = diff.inHours;
      return isAr ? 'منذ $h س' : '${h}h ago';
    }
    final d = diff.inDays;
    if (d < 30) {
      return isAr ? 'منذ $d ي' : '${d}d ago';
    }
    return _legacyTimeLabel ??
        '${createdAt.year}-${createdAt.month.toString().padLeft(2, '0')}-${createdAt.day.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'createdAt': createdAt.toIso8601String(),
    'timeLabel': timeLabel,
    'type': type,
    'data': data,
    'isNew': isNew,
  };

  factory AppNotificationItem.fromJson(Map<String, dynamic> json) =>
      AppNotificationItem(
        title: json['title']?.toString() ?? '',
        timeLabel: json['timeLabel']?.toString(),
        createdAt:
            DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
            DateTime.now(),
        type: json['type']?.toString() ?? 'system',
        data: json['data'] is Map
            ? Map<String, dynamic>.from(json['data'] as Map)
            : const {},
        isNew: json['isNew'] == true,
      );
}

class AppNotificationsStore extends ChangeNotifier {
  AppNotificationsStore._();
  static final AppNotificationsStore instance = AppNotificationsStore._();

  static const _key = 'local_notification_history';
  final List<AppNotificationItem> _items = [];
  bool _loaded = false;

  List<AppNotificationItem> get items => List.unmodifiable(_items);
  int get unreadCount => _items.where((item) => item.isNew).length;
  bool get isLoaded => _loaded;

  Future<void> load() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? const [];
    _items
      ..clear()
      ..addAll(raw.map((value) {
        try {
          return AppNotificationItem.fromJson(Map<String, dynamic>.from(jsonDecode(value) as Map));
        } catch (_) {
          return null;
        }
      }).whereType<AppNotificationItem>().take(50));
    _loaded = true;
    notifyListeners();
  }

  Future<void> push(String title, {String type = 'system', Map<String, dynamic> data = const {}}) async {
    if (!AppSettingsStore.instance.notificationsEnabled) return;
    await load();
    _items.insert(
      0,
      AppNotificationItem(
        title: title,
        createdAt: DateTime.now(),
        type: type,
        data: data,
      ),
    );
    if (_items.length > 50) _items.removeLast();
    AppFeedback.medium();
    notifyListeners();
    await _persist();
  }

  Future<void> markAllRead() async {
    for (final item in _items) {
      item.isNew = false;
    }
    notifyListeners();
    await _persist();
  }

  Future<void> clear() async {
    _items.clear();
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, _items.map((item) => jsonEncode(item.toJson())).toList());
  }
}
