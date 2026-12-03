/// A community persisted in Supabase's `communities` table.
///
/// `adminUids`/`creatorUid` are real Supabase Auth UUIDs — the old
/// implementation let anyone type an arbitrary name into an "Add
/// Admin" box with zero link to an actual account, which meant the
/// "Admin" badge was purely cosmetic and enforced nothing. Here,
/// admin status is a real uid check and is enforced by database policies.
class Community {
  const Community({
    required this.id,
    required this.name,
    required this.description,
    required this.creatorUid,
    required this.adminUids,
    required this.memberCount,
    required this.createdAt,
    this.imageUrl,
    this.rules = const [],
  });

  final String id;
  final String name;
  final String description;
  final String creatorUid;
  final List<String> adminUids;
  final int memberCount;
  final DateTime createdAt;
  final String? imageUrl;
  final List<String> rules;

  bool get hasImage => imageUrl != null && imageUrl!.isNotEmpty;
  bool isAdmin(String? uid) =>
      uid != null && (uid == creatorUid || adminUids.contains(uid));

  static List<String> defaultRules(bool isAr) => isAr
      ? const [
          'الاحترام المتبادل وعدم نشر تعليقات أو محتوى مسيء.',
          'الدقة في نشر تفاصيل المفقودات والموجودات لدعم لم الشمل.',
          'يمنع منعًا باتًا نشر الإعلانات والمحتوى التجاري أو المضلل.',
          'الحفاظ على الخصوصية وعدم نشر أرقام بطاقات أو وثائق رسمية حساسة.',
        ]
      : const [
          'Mutual respect and no abusive or inappropriate content.',
          'Accuracy when reporting lost and found items to help reunions.',
          'Commercial advertising and spam are strictly prohibited.',
          'Protect privacy: never post full IDs or sensitive personal documents.',
        ];

  factory Community.fromRow(Map<String, dynamic> data) {
    return Community(
      id: data['id']?.toString() ?? '',
      name: (data['name'] as String?) ?? '',
      description: (data['description'] as String?) ?? '',
      creatorUid: (data['creator_uid'] as String?) ?? '',
      adminUids:
          (data['admin_uids'] as List?)?.whereType<String>().toList() ??
          const [],
      memberCount: (data['member_count'] as num?)?.toInt() ?? 0,
      createdAt:
          DateTime.tryParse(data['created_at']?.toString() ?? '') ??
          DateTime.now(),
      imageUrl: data['image_url'] as String?,
      rules:
          (data['rules'] as List?)?.whereType<String>().toList() ?? const [],
    );
  }

  Map<String, dynamic> toRow() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'creator_uid': creatorUid,
      'admin_uids': adminUids,
      if (imageUrl != null) 'image_url': imageUrl,
      if (rules.isNotEmpty) 'rules': rules,
    };
  }

  Community copyWith({
    String? name,
    String? description,
    String? creatorUid,
    List<String>? adminUids,
    int? memberCount,
    DateTime? createdAt,
    String? imageUrl,
    List<String>? rules,
  }) {
    return Community(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      creatorUid: creatorUid ?? this.creatorUid,
      adminUids: adminUids ?? this.adminUids,
      memberCount: memberCount ?? this.memberCount,
      createdAt: createdAt ?? this.createdAt,
      imageUrl: imageUrl ?? this.imageUrl,
      rules: rules ?? this.rules,
    );
  }
}
