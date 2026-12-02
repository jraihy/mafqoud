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
      id: data['id'] as String,
      reporterUid: (data['reporter_uid'] as String?) ?? '',
      targetType: ReportTargetType.fromStorage(data['target_type'] as String?),
      targetId: (data['target_id'] as String?) ?? '',
      reason: (data['reason'] as String?) ?? '',
      details: (data['details'] as String?) ?? '',
      status: (data['status'] as String?) ?? 'pending',
      createdAt: data['created_at'] == null
          ? DateTime.now()
          : DateTime.parse(data['created_at'] as String),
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
