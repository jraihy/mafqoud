import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mafqud/core/theme/app_theme.dart';
import 'package:mafqud/features/auth/domain/app_user.dart';
import 'package:mafqud/features/profile/presentation/widgets/profile_header.dart';
import 'package:mafqud/features/profile/presentation/widgets/profile_settings_sections.dart';

void main() {
  test('AppUser persists profession, address, and education', () {
    final user = AppUser.fromRow({
      'id': 'user-1',
      'email': 'user@example.com',
      'profession': 'Teacher',
      'address': 'Cairo',
      'education': 'Bachelor degree',
    });

    expect(user.profession, 'Teacher');
    expect(user.address, 'Cairo');
    expect(user.education, 'Bachelor degree');
    expect(user.nearbyAlertsEnabled, isTrue);
    expect(user.copyWith(address: 'Giza').toRow()['address'], 'Giza');
  });

  testWidgets('password change and account deletion have separate entries', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: ProfileAccountSecuritySection(isAr: true),
          ),
        ),
      ),
    );

    expect(find.text('تغيير كلمة المرور'), findsOneWidget);
    expect(find.text('حذف حسابي'), findsOneWidget);

    await tester.tap(find.text('تغيير كلمة المرور'));
    await tester.pumpAndSettle();
    expect(find.text('كلمة المرور الحالية'), findsOneWidget);
    expect(find.text('حذف حسابي نهائيًا'), findsNothing);
  });

  testWidgets('profile photo fills a rounded rectangular frame', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: ProfileHeader(
              isAr: true,
              name: 'أحمد محمد',
              photoUrl: 'https://example.com/avatar.jpg',
              isVerified: false,
              isSuperAdmin: false,
              onShowSnack: _ignoreSnack,
            ),
          ),
        ),
      ),
    );

    final image = find.byType(Image);
    expect(image, findsOneWidget);
    expect(tester.widget<Image>(image).fit, BoxFit.cover);
    expect(
      tester.widget<ClipRRect>(find.byType(ClipRRect)).borderRadius,
      BorderRadius.circular(18),
    );
    expect(
      tester.getTopLeft(find.text('أحمد محمد')).dy,
      greaterThan(tester.getBottomLeft(image).dy),
    );
  });
}

void _ignoreSnack(String message, {Color? color}) {}
