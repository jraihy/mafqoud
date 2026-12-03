import 'dart:js_interop';

@JS('mafqudOneSignalInitialize')
external JSPromise<JSAny?> _initialize(JSString appId);

@JS('mafqudOneSignalLogin')
external JSPromise<JSAny?> _login(JSString externalId);

@JS('mafqudOneSignalLogout')
external JSPromise<JSAny?> _logout();

@JS('mafqudOneSignalSyncPreference')
external JSPromise<JSAny?> _syncPreference(JSBoolean enabled);

@JS('mafqudOneSignalSetEnabled')
external JSPromise<JSBoolean> _setEnabled(JSBoolean enabled);

Future<void> initialize(String appId) async {
  await _initialize(appId.toJS).toDart;
}

Future<void> login(String externalId) async {
  await _login(externalId.toJS).toDart;
}

Future<void> logout() async {
  await _logout().toDart;
}

Future<void> syncPreference(bool enabled) async {
  await _syncPreference(enabled.toJS).toDart;
}

Future<bool> setEnabled(bool enabled) async {
  return (await _setEnabled(enabled.toJS).toDart).toDart;
}
