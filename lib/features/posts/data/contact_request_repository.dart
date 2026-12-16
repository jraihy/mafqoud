import 'package:flutter/foundation.dart';
import 'package:mafqud/core/models/contact_request.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ContactRequestRepository {
  ContactRequestRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// Stream current status of contact request for a given post and requester.
  Stream<ContactRequestStatus> watchRequestStatus({
    required String postId,
    required String requesterUid,
  }) {
    if (requesterUid.isEmpty || postId.isEmpty) {
      return Stream.value(ContactRequestStatus.none);
    }
    return _client
        .from('contact_requests')
        .stream(primaryKey: ['id'])
        .eq('post_id', postId)
        .eq('requester_uid', requesterUid)
        .map((rows) {
          if (rows.isEmpty) return ContactRequestStatus.none;
          return ContactRequestStatus.fromStorage(rows.first['status']?.toString());
        });
  }

  /// Watch all contact requests for a post owned by the logged-in author.
  Stream<List<ContactRequest>> watchPostContactRequests(String postId) {
    return _client
        .from('contact_requests')
        .stream(primaryKey: ['id'])
        .eq('post_id', postId)
        .order('created_at', ascending: false)
        .map((rows) => rows.map(ContactRequest.fromRow).toList());
  }

  /// Send a new contact request to the post owner.
  Future<bool> sendContactRequest({
    required String postId,
    required String ownerUid,
    required String requesterUid,
  }) async {
    try {
      await _client.from('contact_requests').upsert({
        'post_id': postId,
        'owner_uid': ownerUid,
        'requester_uid': requesterUid,
        'status': 'pending',
      }, onConflict: 'post_id,requester_uid');
      return true;
    } catch (e) {
      debugPrint('ContactRequestRepository.sendContactRequest error: $e');
      return false;
    }
  }

  /// Approve or reject a contact request.
  Future<bool> updateRequestStatus({
    required String requestId,
    required ContactRequestStatus status,
  }) async {
    try {
      await _client
          .from('contact_requests')
          .update({
            'status': status.storageValue,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', requestId);
      return true;
    } catch (e) {
      debugPrint('ContactRequestRepository.updateRequestStatus error: $e');
      return false;
    }
  }
}
