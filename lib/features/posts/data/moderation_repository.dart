import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mafqud/core/models/report_issue.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ModerationRepository {
  ModerationRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<void> submitReport({
    required String reporterUid,
    required ReportTargetType targetType,
    required String targetId,
    required String reason,
    String details = '',
  }) async {
    if (_client.auth.currentUser?.id != reporterUid) {
      throw StateError('Cannot report on behalf of another user.');
    }
    await _client.from('reports').insert({
      'reporter_uid': reporterUid,
      'target_type': targetType.storageValue,
      'target_id': targetId,
      'reason': reason,
      'details': details,
    });
  }

  Future<void> blockUser({
    required String myUid,
    required String targetUid,
  }) async {
    if (myUid == targetUid) return;
    if (_client.auth.currentUser?.id != myUid) {
      throw StateError('Cannot block users on behalf of another user.');
    }
    await _client
        .from('blocked_users')
        .upsert(
          {'uid': myUid, 'blocked_uid': targetUid},
          onConflict: 'uid,blocked_uid',
          ignoreDuplicates: true,
        );
  }

  Future<void> unblockUser({
    required String myUid,
    required String targetUid,
  }) async {
    if (_client.auth.currentUser?.id != myUid) {
      throw StateError('Cannot unblock users on behalf of another user.');
    }
    await _client
        .from('blocked_users')
        .delete()
        .eq('uid', myUid)
        .eq('blocked_uid', targetUid);
  }

  Stream<Set<String>> watchBlockedUserIds(String myUid) {
    return _client
        .from('blocked_users')
        .stream(primaryKey: ['uid', 'blocked_uid'])
        .eq('uid', myUid)
        .map(
          (rows) => rows
              .map((row) => row['blocked_uid']?.toString())
              .whereType<String>()
              .toSet(),
        );
  }
}

final moderationRepositoryProvider = Provider<ModerationRepository>((ref) {
  return ModerationRepository();
});

final blockedUserIdsProvider = StreamProvider<Set<String>>((ref) {
  final uid = ref.watch(supabaseUserStreamProvider).value?.id;
  if (uid == null) return Stream.value(const <String>{});
  return ref.watch(moderationRepositoryProvider).watchBlockedUserIds(uid);
});
