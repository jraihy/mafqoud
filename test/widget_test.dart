import 'package:flutter_test/flutter_test.dart';
import 'package:mafqud/core/widgets/supabase_setup_required_page.dart';

void main() {
  testWidgets('Supabase setup screen renders without project configuration', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SupabaseSetupRequiredPage());
    expect(find.text('Supabase isn\'t configured yet'), findsOneWidget);
  });
}
