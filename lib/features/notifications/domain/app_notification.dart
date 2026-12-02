class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.isRead,
    this.reportId,
    this.data = const {},
  });

  final String id;
  final String type;
  final String title;
  final String body;
  final DateTime? createdAt;
  final bool isRead;
  final String? reportId;
  final Map<String, dynamic> data;

  factory AppNotification.fromRow(Map<String, dynamic> d) {
    return AppNotification(
      id: d['id']?.toString() ?? '',
      type: d['type']?.toString() ?? 'system',
      title: d['title']?.toString() ?? '',
      body: d['body']?.toString() ?? '',
      createdAt: d['created_at'] == null
          ? null
          : DateTime.tryParse(d['created_at']?.toString() ?? ''),
      isRead: d['is_read'] == true,
      reportId: d['report_id']?.toString(),
      data: d['data'] is Map
          ? Map<String, dynamic>.from(d['data'] as Map)
          : const {},
    );
  }
}
