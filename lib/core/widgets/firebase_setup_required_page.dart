import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';

/// Shown instead of crashing when `Firebase.initializeApp()` fails —
/// almost always because `lib/firebase_options.dart` still has the
/// default configuration values and `flutterfire configure` hasn't been run yet.
class FirebaseSetupRequiredPage extends StatelessWidget {
  const FirebaseSetupRequiredPage({required this.error, super.key});

  final Object error;

  static const _steps = [
    'npm install -g firebase-tools && firebase login',
    'dart pub global activate flutterfire_cli',
    'flutterfire configure   (run from the project root)',
  ];

  @override
  Widget build(BuildContext context) {
    const t = darkAppColorTokens;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, brightness: Brightness.dark),
      home: Scaffold(
        backgroundColor: t.surfaceBase,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.cloud_off_rounded,
                    color: t.brandPrimary,
                    size: 56,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Firebase isn\'t configured yet',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: t.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'lib/firebase_options.dart still has placeholder values. '
                    'Run the FlutterFire CLI once to connect this app to your own Firebase project:',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: t.textMuted,
                      fontSize: 14,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ..._steps.map(
                    (step) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: t.surfaceCard,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: t.borderStrong),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              step,
                              style: TextStyle(
                                color: t.textPrimary,
                                fontFamily: 'monospace',
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              Icons.copy_rounded,
                              size: 16,
                              color: t.textMuted,
                            ),
                            onPressed: () =>
                                Clipboard.setData(ClipboardData(text: step)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ExpansionTile(
                    collapsedIconColor: t.textMuted,
                    iconColor: t.textMuted,
                    title: Text(
                      'Technical error details',
                      style: TextStyle(color: t.textMuted, fontSize: 12.5),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          '$error',
                          style: TextStyle(color: t.textMuted, fontSize: 11.5),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
