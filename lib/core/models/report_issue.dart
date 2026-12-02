enum ReportTargetType {
  post,
  user;

  String get storageValue => name;

  static ReportTargetType fromStorage(String? val) {
    return val == 'user' ? ReportTargetType.user : ReportTargetType.post;
  }
}

class ReportIssue {
  const ReportIssue({
    required this.id,
    required this.reporterUid,
    required this.targetType,
    required this.targetId,
    required this.reason,
    this.details = '',
    this.status = 'pending',
    required this.createdAt,
  });

  final String id;
  final String reporterUid;
  final ReportTargetType targetType;
  final String targetId;
  final String reason;
  final String details;
  final String status;
  final DateTime createdAt;

  factory ReportIssue.fromRow(Map<String, dynamic> data) {
    return ReportIssue(
      id: data['id']?.toString() ?? '',
      reporterUid: data['reporter_uid']?.toString() ?? '',
      targetType: ReportTargetType.fromStorage(data['target_type']?.toString()),
      targetId: data['target_id']?.toString() ?? '',
      reason: data['reason']?.toString() ?? '',
      details: data['details']?.toString() ?? '',
      status: data['status']?.toString() ?? 'pending',
      createdAt:
          DateTime.tryParse(data['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toRow() {
    return {
      'reporter_uid': reporterUid,
      'target_type': targetType.storageValue,
      'target_id': targetId,
      'reason': reason,
      'details': details,
      'status': status,
    };
  }
}
