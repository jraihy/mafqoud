enum OwnershipClaimStatus {
  none('none'),
  pending('pending'),
  approved('approved'),
  rejected('rejected');

  const OwnershipClaimStatus(this.storageValue);
  final String storageValue;

  static OwnershipClaimStatus fromStorage(String? raw) {
    if (raw == null) return OwnershipClaimStatus.none;
    return OwnershipClaimStatus.values.firstWhere(
      (s) => s.storageValue == raw.trim().toLowerCase(),
      orElse: () => OwnershipClaimStatus.none,
    );
  }

  bool get isPending => this == OwnershipClaimStatus.pending;
  bool get isApproved => this == OwnershipClaimStatus.approved;
  bool get isRejected => this == OwnershipClaimStatus.rejected;
}

class OwnershipClaim {
  const OwnershipClaim({
    required this.id,
    required this.postId,
    required this.claimantUid,
    required this.ownerUid,
    required this.proofNote,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String postId;
  final String claimantUid;
  final String ownerUid;
  final String proofNote;
  final OwnershipClaimStatus status;
  final DateTime createdAt;

  factory OwnershipClaim.fromRow(Map<String, dynamic> data) {
    return OwnershipClaim(
      id: data['id']?.toString() ?? '',
      postId: data['post_id']?.toString() ?? '',
      claimantUid: data['claimant_uid']?.toString() ?? '',
      ownerUid: data['owner_uid']?.toString() ?? '',
      proofNote: data['proof_note']?.toString() ?? '',
      status: OwnershipClaimStatus.fromStorage(data['status']?.toString()),
      createdAt:
          DateTime.tryParse(data['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toRow() {
    return {
      'id': id,
      'post_id': postId,
      'claimant_uid': claimantUid,
      'owner_uid': ownerUid,
      'proof_note': proofNote,
      'status': status.storageValue,
    };
  }
}
