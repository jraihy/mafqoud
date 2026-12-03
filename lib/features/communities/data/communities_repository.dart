import 'package:mafqud/features/communities/domain/community.dart';
import 'package:mafqud/features/communities/domain/community_member.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class CommunitiesRepository {
  CommunitiesRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Stream<List<Community>> watchAll() {
    return _client
        .from('communities')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map((rows) => rows.map(Community.fromRow).toList());
  }

  Stream<Community?> watchById(String id) {
    return _client
        .from('communities')
        .stream(primaryKey: ['id'])
        .eq('id', id)
        .map((rows) => rows.isEmpty ? null : Community.fromRow(rows.first));
  }

  Future<Community?> fetchByIdOnce(String id) async {
    final row = await _client
        .from('communities')
        .select()
        .eq('id', id)
        .maybeSingle();
    if (row == null) return null;
    return Community.fromRow(row);
  }

  Stream<Set<String>> watchJoinedCommunityIds(String uid) {
    return _client
        .from('community_members')
        .stream(primaryKey: ['community_id', 'uid'])
        .eq('uid', uid)
        .map(
          (rows) => rows
              .map((row) => row['community_id']?.toString())
              .whereType<String>()
              .toSet(),
        );
  }

  Stream<List<CommunityMember>> watchMembers(String communityId) {
    return _client
        .from('community_members')
        .stream(primaryKey: ['community_id', 'uid'])
        .eq('community_id', communityId)
        .order('joined_at')
        .map((rows) => rows.map(CommunityMember.fromRow).toList());
  }

  String newCommunityId() => const Uuid().v4();

  Future<List<CommunityMember>> fetchMembersOnce(String communityId) async {
    final rows = await _client
        .from('community_members')
        .select()
        .eq('community_id', communityId)
        .order('joined_at');
    return rows.map(CommunityMember.fromRow).toList();
  }

  Future<void> create(Community community) async {
    final row = community.toRow()..remove('admin_uids');
    await _client.from('communities').insert(row);
  }

  Future<void> delete(String communityId) async {
    await _client.from('communities').delete().eq('id', communityId);
  }

  Future<void> updateImage(String communityId, String imageUrl) async {
    await _client
        .from('communities')
        .update({'image_url': imageUrl})
        .eq('id', communityId);
  }

  Future<void> join(String communityId, CommunityMember member) async {
    await _client
        .from('community_members')
        .upsert(
          member.toRow(communityId),
          onConflict: 'community_id,uid',
          ignoreDuplicates: true,
        );
  }

  Future<void> leave(String communityId, String uid) async {
    if (_client.auth.currentUser?.id != uid) {
      throw StateError('Cannot leave a community on behalf of another user.');
    }
    await _client
        .from('community_members')
        .delete()
        .eq('community_id', communityId)
        .eq('uid', uid);
  }

  Future<void> removeMember(String communityId, String targetUid) async {
    await _client
        .from('community_members')
        .delete()
        .eq('community_id', communityId)
        .eq('uid', targetUid);
  }

  Future<void> promoteToAdmin(String communityId, String uid) async {
    await _client.rpc(
      'promote_community_admin',
      params: {'p_community_id': communityId, 'p_user_id': uid},
    );
  }

  Future<void> demoteAdmin(String communityId, String uid) async {
    await _client.rpc(
      'demote_community_admin',
      params: {'p_community_id': communityId, 'p_user_id': uid},
    );
  }

  Future<void> updateRules(String communityId, List<String> rules) async {
    await _client
        .from('communities')
        .update({'rules': rules})
        .eq('id', communityId);
  }

  Future<void> updateCommunity(
    String communityId, {
    String? name,
    String? description,
    List<String>? rules,
  }) async {
    final data = <String, dynamic>{};
    if (name != null) data['name'] = name;
    if (description != null) data['description'] = description;
    if (rules != null) data['rules'] = rules;
    if (data.isEmpty) return;
    await _client.from('communities').update(data).eq('id', communityId);
  }
}
