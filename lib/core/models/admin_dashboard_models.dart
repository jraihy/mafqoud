import 'package:mafqud/core/models/report_issue.dart';

class AdminReportItem {
  const AdminReportItem({
    required this.id,
    required this.reporterUid,
    required this.reporterName,
    required this.targetType,
    required this.targetId,
    required this.targetTitle,
    required this.reason,
    required this.details,
    required this.status,
    required this.createdAt,
    this.targetOwnerUid,
    this.targetImageUrls = const [],
  });

  final String id;
  final String reporterUid;
  final String reporterName;
  final ReportTargetType targetType;
  final String targetId;
  final String targetTitle;
  final String reason;
  final String details;
  final String status;
  final DateTime createdAt;
  final String? targetOwnerUid;
  final List<String> targetImageUrls;

  factory AdminReportItem.fromRow(Map<String, dynamic> row) {
    return AdminReportItem(
      id: row['id']?.toString() ?? '',
      reporterUid: row['reporter_uid']?.toString() ?? '',
      reporterName: row['reporter_name']?.toString() ?? '',
      targetType: ReportTargetType.fromStorage(row['target_type']?.toString()),
      targetId: row['target_id']?.toString() ?? '',
      targetTitle: row['target_title']?.toString() ?? '',
      reason: row['reason']?.toString() ?? '',
      details: row['details']?.toString() ?? '',
      status: row['status']?.toString() ?? 'pending',
      createdAt: DateTime.tryParse(row['created_at']?.toString() ?? '') ??
          DateTime.now(),
      targetOwnerUid: row['target_owner_uid']?.toString(),
      targetImageUrls:
          (row['target_image_urls'] as List?)?.whereType<String>().toList() ??
          const [],
    );
  }
}

class AdminMember {
  const AdminMember({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.isSuperAdmin,
    required this.accountStatus,
    this.photoUrl,
    this.createdAt,
  });

  final String id;
  final String fullName;
  final String email;
  final String role;
  final bool isSuperAdmin;
  final String accountStatus;
  final String? photoUrl;
  final DateTime? createdAt;

  bool get isAdmin => isSuperAdmin || role == 'admin' || role == 'super_admin';

  factory AdminMember.fromRow(Map<String, dynamic> row) {
    return AdminMember(
      id: row['id']?.toString() ?? '',
      fullName: row['full_name']?.toString() ?? '',
      email: row['email']?.toString() ?? '',
      photoUrl: row['photo_url']?.toString(),
      role: row['role']?.toString() ?? 'user',
      isSuperAdmin: row['is_super_admin'] as bool? ?? false,
      accountStatus: row['account_status']?.toString() ?? 'active',
      createdAt: DateTime.tryParse(row['created_at']?.toString() ?? ''),
    );
  }
}
