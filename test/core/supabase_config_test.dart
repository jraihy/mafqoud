import 'package:flutter_test/flutter_test.dart';
import 'package:mafqud/core/services/supabase_config.dart';

void main() {
  test('Supabase has a valid default client configuration', () {
    expect(SupabaseConfig.isConfigured, isTrue);
    expect(Uri.tryParse(SupabaseConfig.url)?.hasAuthority, isTrue);
    expect(SupabaseConfig.anonKey, isNotEmpty);
    expect(
      SupabaseConfig.googleWebClientId,
      endsWith('.apps.googleusercontent.com'),
    );
  });
}
