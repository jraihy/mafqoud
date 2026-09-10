import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mafqud/main.dart';

void main() {
  testWidgets('MafqudApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MafqudApp(),
      ),
    );
    expect(find.byType(MafqudApp), findsOneWidget);
  });
}
