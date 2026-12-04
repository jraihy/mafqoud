import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:mafqud/core/theme/app_color_tokens.dart';

/// Shown when the Supabase project URL or publishable key is not configured.
class SupabaseSetupRequiredPage extends StatelessWidget {
  const SupabaseSetupRequiredPage({super.key});

  static const _steps = [
    'Create a Supabase project and run its initial SQL migration.',
    'Set SUPABASE_URL and SUPABASE_ANON_KEY using --dart-define.',
    'Enable the required Auth providers and the mafqud-media storage bucket.',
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
                    'Supabase isn\'t configured yet',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: t.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Provide the Supabase project URL and publishable anon key at build time. '
                    'Never put a service-role key in the app:',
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
