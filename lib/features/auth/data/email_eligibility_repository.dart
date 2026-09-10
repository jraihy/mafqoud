import 'package:cloud_functions/cloud_functions.dart';

class EmailNotEligibleException implements Exception {
  const EmailNotEligibleException(this.reason);
  final String reason; // 'disposable-email' | 'invalid-domain' | 'unknown'
}

class EmailEligibilityRepository {
  EmailEligibilityRepository({FirebaseFunctions? functions}) : _functions = functions ?? FirebaseFunctions.instance;

  final FirebaseFunctions _functions;

  /// Throws [EmailNotEligibleException] if the email is a known
  /// disposable/temporary domain or has no mail server at all.
  /// Returns normally (no value needed) if eligible.
  Future<void> checkEligibility(String email) async {
    try {
      await _functions.httpsCallable('checkEmailEligibility').call({'email': email});
    } on FirebaseFunctionsException catch (e) {
      if (e.code == 'failed-precondition') {
        final reason = (e.details is Map) ? (e.details['reason'] as String? ?? 'unknown') : 'unknown';
        throw EmailNotEligibleException(reason);
      }
      // Any other failure (network, functions not deployed yet, etc.)
      // fails OPEN rather than blocking every signup if the backend
      // isn't reachable — see README_PHASE7.md.
      return;
    }
  }
}
