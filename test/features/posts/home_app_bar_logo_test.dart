import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mafqud/core/theme/app_theme.dart';
import 'package:mafqud/features/notifications/application/notifications_providers.dart';
import 'package:mafqud/features/posts/presentation/widgets/home/home_app_bar.dart';

void main() {
  testWidgets('home app bar renders the transparent vector logo', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [unreadNotificationsCountProvider.overrideWith((ref) => 0)],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            appBar: HomeAppBar(
              isAr: true,
              onNotificationTap: () {},
              isProfileTab: true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SvgPicture), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
