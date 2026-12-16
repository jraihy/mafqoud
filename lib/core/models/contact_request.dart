enum ContactRequestStatus {
  none('none'),
  pending('pending'),
  approved('approved'),
  rejected('rejected');

  const ContactRequestStatus(this.storageValue);
  final String storageValue;

  static ContactRequestStatus fromStorage(String? raw) {
    if (raw == null) return ContactRequestStatus.none;
    return ContactRequestStatus.values.firstWhere(
      (s) => s.storageValue == raw.trim().toLowerCase(),
      orElse: () => ContactRequestStatus.none,
    );
  }

  bool get isPending => this == ContactRequestStatus.pending;
  bool get isApproved => this == ContactRequestStatus.approved;
  bool get isRejected => this == ContactRequestStatus.rejected;
}

class ContactRequest {
  const ContactRequest({
    required this.id,
    required this.postId,
    required this.requesterUid,
    required this.ownerUid,
    required this.status,
    required this.createdAt,
    this.requesterName = '',
    this.requesterPhotoUrl,
  });

  final String id;
  final String postId;
  final String requesterUid;
  final String ownerUid;
  final ContactRequestStatus status;
  final DateTime createdAt;
  final String requesterName;
  final String? requesterPhotoUrl;

  factory ContactRequest.fromRow(Map<String, dynamic> data) {
    return ContactRequest(
      id: data['id']?.toString() ?? '',
      postId: data['post_id']?.toString() ?? '',
      requesterUid: data['requester_uid']?.toString() ?? '',
      ownerUid: data['owner_uid']?.toString() ?? '',
      status: ContactRequestStatus.fromStorage(data['status']?.toString()),
      createdAt:
          DateTime.tryParse(data['created_at']?.toString() ?? '') ??
          DateTime.now(),
      requesterName: data['requester_name']?.toString() ?? '',
      requesterPhotoUrl: data['requester_photo_url']?.toString(),
    );
  }

  Map<String, dynamic> toRow() {
    return {
      'id': id,
      'post_id': postId,
      'requester_uid': requesterUid,
      'owner_uid': ownerUid,
      'status': status.storageValue,
    };
  }
}
