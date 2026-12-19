import 'package:mafqud/core/models/admin_dashboard_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminRepository {
  AdminRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<int> fetchRegisteredMemberCount() async {
    final result = await _client.rpc('admin_registered_member_count');
    final row = (result as List).first as Map<String, dynamic>;
    return (row['registered_count'] as num).toInt();
  }

  Future<List<AdminReportItem>> fetchReports(String status) async {
    final rows = await _client.rpc(
      'admin_list_reports',
      params: {'p_status': status},
    );
    return (rows as List)
        .whereType<Map<String, dynamic>>()
        .map(AdminReportItem.fromRow)
        .toList();
  }

  Future<List<AdminMember>> fetchAdmins() async {
    final rows = await _client.rpc('admin_list_members');
    return (rows as List)
        .whereType<Map<String, dynamic>>()
        .map(AdminMember.fromRow)
        .toList();
  }

  Future<List<AdminMember>> searchMembers(String query) async {
    final rows = await _client.rpc(
      'admin_search_members',
      params: {'p_query': query},
    );
    return (rows as List)
        .whereType<Map<String, dynamic>>()
        .map(AdminMember.fromRow)
        .toList();
  }

  Future<List<String>> moderateReport({
    required String reportId,
    required String action,
    String reason = '',
  }) async {
    final result = await _client.rpc(
      'admin_moderate_report',
      params: {
        'p_report_id': reportId,
        'p_action': action,
        'p_reason': reason,
      },
    );
    return (result as List?)?.whereType<String>().toList() ?? const [];
  }

  Future<void> setMemberAdmin({
    required String email,
    required bool enabled,
  }) async {
    await _client.rpc(
      'admin_set_member_admin',
      params: {'p_email': email, 'p_enabled': enabled},
    );
  }
}
