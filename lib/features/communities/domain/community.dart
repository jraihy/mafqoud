import 'package:cloud_firestore/cloud_firestore.dart';

/// A community. Persisted at `communities/{id}` in Firestore.
///
/// `adminUids`/`creatorUid` are real Firebase Auth uids — the old
/// implementation let anyone type an arbitrary name into an "Add
/// Admin" box with zero link to an actual account, which meant the
/// "Admin" badge was purely cosmetic and enforced nothing. Here,
/// admin status is a real uid check, so it can actually gate actions
/// (see `firestore.rules`).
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
  bool isAdmin(String? uid) => uid != null && (uid == creatorUid || adminUids.contains(uid));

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

  factory Community.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    final timestamp = data['createdAt'];
    return Community(
      id: doc.id,
      name: (data['name'] as String?) ?? '',
      description: (data['description'] as String?) ?? '',
      creatorUid: (data['creatorUid'] as String?) ?? '',
      adminUids: List<String>.from((data['adminUids'] as List?) ?? const []),
      memberCount: (data['memberCount'] as num?)?.toInt() ?? 0,
      createdAt: timestamp is Timestamp ? timestamp.toDate() : DateTime.now(),
      imageUrl: data['imageUrl'] as String?,
      rules: List<String>.from((data['rules'] as List?) ?? const []),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'creatorUid': creatorUid,
      'adminUids': adminUids,
      'memberCount': memberCount,
      'createdAt': Timestamp.fromDate(createdAt),
      if (imageUrl != null) 'imageUrl': imageUrl,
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
