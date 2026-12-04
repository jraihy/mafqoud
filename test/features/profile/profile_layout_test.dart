import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mafqud/core/providers/locale_controller.dart';
import 'package:mafqud/core/theme/app_theme.dart';
import 'package:mafqud/features/auth/application/auth_controller.dart';
import 'package:mafqud/features/auth/data/auth_repository.dart';
import 'package:mafqud/features/auth/domain/app_user.dart';
import 'package:mafqud/features/profile/presentation/widgets/profile_header.dart';
import 'package:mafqud/features/profile/presentation/widgets/profile_settings_sections.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
    final client = SupabaseClient(
      'http://localhost:54321',
      'test-anon-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isArabicProvider.overrideWith((ref) => true),
          authRepositoryProvider.overrideWith(
            (ref) => _EmailAuthRepository(client),
          ),
          supabaseUserStreamProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: ProfileAccountSecuritySection(isAr: true)),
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

class _EmailAuthRepository extends AuthRepository {
  _EmailAuthRepository(SupabaseClient client) : super(client: client);

  @override
  bool get hasPasswordLinked => true;
}
