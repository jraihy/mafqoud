import 'package:cloud_firestore/cloud_firestore.dart';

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

  factory ReportIssue.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    final timestamp = data['createdAt'];
    return ReportIssue(
      id: doc.id,
      reporterUid: (data['reporterUid'] as String?) ?? '',
      targetType: ReportTargetType.fromStorage(data['targetType'] as String?),
      targetId: (data['targetId'] as String?) ?? '',
      reason: (data['reason'] as String?) ?? '',
      details: (data['details'] as String?) ?? '',
      status: (data['status'] as String?) ?? 'pending',
      createdAt: timestamp is Timestamp ? timestamp.toDate() : DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'reporterUid': reporterUid,
      'targetType': targetType.storageValue,
      'targetId': targetId,
      'reason': reason,
      'details': details,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
