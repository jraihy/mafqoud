// File generated for Mafqud.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Example:
/// ```dart
/// import 'firebase_options.dart';
/// // ...
/// await Firebase.initializeApp(
///   options: DefaultFirebaseOptions.currentPlatform,
/// );
/// ```
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCi0sE6aS79KKCukXdWzCpwlr0zeODKyog',
    appId: '1:932617820589:web:75c09cf0f18417199d6924',
    messagingSenderId: '932617820589',
    projectId: 'mafqud-app-2026',
    authDomain: 'mafqud-app-2026.firebaseapp.com',
    storageBucket: 'mafqud-app-2026.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAlvjWNaNpSHR8g5rl0HLOhbrMXREkTXAI',
    appId: '1:932617820589:android:6be0fcf75d962dae9d6924',
    messagingSenderId: '932617820589',
    projectId: 'mafqud-app-2026',
    storageBucket: 'mafqud-app-2026.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCSe-LSLAIQzlzLk3Vz5k4_4tnAzEzVIKs',
    appId: '1:932617820589:ios:f213ffdce2b9f6b49d6924',
    messagingSenderId: '932617820589',
    projectId: 'mafqud-app-2026',
    storageBucket: 'mafqud-app-2026.firebasestorage.app',
    iosBundleId: 'com.mafqud.app',
  );
}
