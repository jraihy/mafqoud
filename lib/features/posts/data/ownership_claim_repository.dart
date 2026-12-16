import 'package:flutter/foundation.dart';
import 'package:mafqud/core/models/ownership_claim.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class OwnershipClaimRepository {
  OwnershipClaimRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// Stream current claim status for a given post and claimant.
  Stream<OwnershipClaimStatus> watchClaimStatus({
    required String postId,
    required String claimantUid,
  }) {
    if (claimantUid.isEmpty || postId.isEmpty) {
      return Stream.value(OwnershipClaimStatus.none);
    }
    return _client
        .from('ownership_claims')
        .stream(primaryKey: ['id'])
        .eq('post_id', postId)
        .eq('claimant_uid', claimantUid)
        .map((rows) {
          if (rows.isEmpty) return OwnershipClaimStatus.none;
          return OwnershipClaimStatus.fromStorage(rows.first['status']?.toString());
        });
  }

  /// Watch all claims for a post owned by the logged-in publisher.
  Stream<List<OwnershipClaim>> watchPostClaims(String postId) {
    return _client
        .from('ownership_claims')
        .stream(primaryKey: ['id'])
        .eq('post_id', postId)
        .order('created_at', ascending: false)
        .map((rows) => rows.map(OwnershipClaim.fromRow).toList());
  }

  /// Submit an "It's Mine" claim request to the post publisher.
  Future<bool> submitClaim({
    required String postId,
    required String ownerUid,
    required String claimantUid,
    String proofNote = '',
  }) async {
    try {
      await _client.from('ownership_claims').upsert({
        'post_id': postId,
        'owner_uid': ownerUid,
        'claimant_uid': claimantUid,
        'proof_note': proofNote.trim(),
        'status': 'pending',
      }, onConflict: 'post_id,claimant_uid');
      return true;
    } catch (e) {
      debugPrint('OwnershipClaimRepository.submitClaim error: $e');
      return false;
    }
  }

  /// Approve claim, update post resolution to 'delivered' / 'resolved', and record real success outcome.
  Future<bool> approveClaimAndHandover(OwnershipClaim claim) async {
    try {
      final nowIso = DateTime.now().toUtc().toIso8601String();

      // 1. Update claim status to approved
      await _client
          .from('ownership_claims')
          .update({'status': 'approved', 'updated_at': nowIso})
          .eq('id', claim.id);

      // 2. Update post resolution to 'delivered'
      await _client
          .from('posts')
          .update({
            'resolution': 'delivered',
            'resolved_at': nowIso,
            'closing_reason': 'تم تأكيد المالك والتسليم بنجاح',
          })
          .eq('id', claim.postId);

      // 3. Record verified successful handover
      await _client.from('successful_handovers').insert({
        'post_id': claim.postId,
        'claim_id': claim.id,
        'owner_uid': claim.ownerUid,
        'claimant_uid': claim.claimantUid,
        'handed_over_at': nowIso,
      });

      return true;
    } catch (e) {
      debugPrint('OwnershipClaimRepository.approveClaimAndHandover error: $e');
      return false;
    }
  }

  /// Reject an ownership claim.
  Future<bool> rejectClaim(String claimId) async {
    try {
      await _client
          .from('ownership_claims')
          .update({
            'status': 'rejected',
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', claimId);
      return true;
    } catch (e) {
      debugPrint('OwnershipClaimRepository.rejectClaim error: $e');
      return false;
    }
  }

  /// Stream total count of verified successful handovers (real success metrics).
  Stream<int> watchRealSuccessCount() {
    return _client
        .from('successful_handovers')
        .stream(primaryKey: ['id'])
        .map((rows) => rows.length);
  }
}
