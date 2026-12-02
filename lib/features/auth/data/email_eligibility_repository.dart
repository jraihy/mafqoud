import 'package:mafqud/features/auth/domain/auth_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EmailNotEligibleException implements Exception {
  const EmailNotEligibleException(this.reason);
  final String reason;
}

class EmailEligibilityRepository {
  EmailEligibilityRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<void> checkEligibility(String email) async {
    try {
      final response = await _client.functions.invoke(
        'check-email-eligibility',
        body: {'email': email},
      );
      final data = response.data;
      if (data is! Map || data['eligible'] != true) {
        final reason = data is Map
            ? data['reason'] as String? ?? 'unknown'
            : 'unknown';
        throw EmailNotEligibleException(reason);
      }
    } on FunctionException catch (error) {
      throw AuthFailure(
        error.status == 0 ? 'network-request-failed' : 'unknown',
      );
    }
  }
}
