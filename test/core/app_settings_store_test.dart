import 'package:flutter_test/flutter_test.dart';
import 'package:mafqud/core/services/app_settings_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('push notifications default on and retain an explicit opt-out', () async {
    SharedPreferences.setMockInitialValues({});

    final settings = AppSettingsStore.instance;
    await settings.load();
    expect(settings.notificationsEnabled, isTrue);

    await settings.setNotifications(false);
    await settings.load();
    expect(settings.notificationsEnabled, isFalse);
  });
}
