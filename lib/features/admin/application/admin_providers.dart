import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mafqud/core/models/admin_dashboard_models.dart';
import 'package:mafqud/features/admin/data/admin_repository.dart';
import 'package:mafqud/features/posts/application/posts_providers.dart';

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(),
);

final adminRegisteredMemberCountProvider = StreamProvider.autoDispose<int>((ref) {
  final client = Supabase.instance.client;
  if (client.auth.currentUser == null) {
    return Stream<int>.error(StateError('An authenticated admin session is required.'));
  }

  return client
      .from('admin_member_stats')
      .stream(primaryKey: ['id'])
      .eq('id', 'registered_members')
      .map((rows) {
        if (rows.isEmpty) {
          throw StateError('The registered-member statistic is not initialized.');
        }
        return (rows.first['registered_count'] as num).toInt();
      });
});

final adminReportsProvider =
    FutureProvider.autoDispose.family<List<AdminReportItem>, String>(
  (ref, status) => ref.watch(adminRepositoryProvider).fetchReports(status),
);

final adminMembersProvider =
    FutureProvider.autoDispose<List<AdminMember>>((ref) {
  return ref.watch(adminRepositoryProvider).fetchAdmins();
});

final adminMemberSearchProvider = FutureProvider.autoDispose
    .family<List<AdminMember>, String>((ref, query) {
      if (query.trim().length < 3) return const <AdminMember>[];
      return ref.watch(adminRepositoryProvider).searchMembers(query.trim());
    });

class AdminActionsController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> moderate({
    required AdminReportItem report,
    required String action,
    String reason = '',
  }) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      final imageUrls = await ref.read(adminRepositoryProvider).moderateReport(
        reportId: report.id,
        action: action,
        reason: reason,
      );
      if (action == 'delete_post' && imageUrls.isNotEmpty) {
        try {
          await ref.read(storageRepositoryProvider).deleteAll(imageUrls);
        } catch (error) {
          debugPrint('Admin post media cleanup failed: $error');
        }
      }
    });
    if (!ref.mounted) return false;
    state = result;
    if (!result.hasError) {
      ref.invalidate(adminReportsProvider);
      ref.invalidate(adminMembersProvider);
    }
    return !result.hasError;
  }

  Future<bool> setMemberAdmin({
    required String email,
    required bool enabled,
  }) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(
      () => ref.read(adminRepositoryProvider).setMemberAdmin(
            email: email,
            enabled: enabled,
          ),
    );
    if (!ref.mounted) return false;
    state = result;
    if (!result.hasError) {
      ref.invalidate(adminMembersProvider);
      ref.invalidate(adminMemberSearchProvider);
    }
    return !result.hasError;
  }
}

final adminActionsControllerProvider =
    AsyncNotifierProvider<AdminActionsController, void>(
      AdminActionsController.new,
    );
