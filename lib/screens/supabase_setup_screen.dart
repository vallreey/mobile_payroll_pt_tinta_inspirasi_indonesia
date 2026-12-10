import 'package:flutter/material.dart';

import '../core/app_colors.dart';

class SupabaseSetupScreen extends StatelessWidget {
  const SupabaseSetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off, size: 48, color: AppColors.cyan),
                  const SizedBox(height: 16),
                  Text(
                    'Hubungkan Supabase',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Isi SUPABASE_URL dan SUPABASE_ANON_KEY dari project '
                    'Supabase. Panduan lengkap tersedia di '
                    'docs/SUPABASE_SETUP.md.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  const SelectableText(
                    'flutter run --dart-define=SUPABASE_URL=https://'
                    '<project-ref>.supabase.co '
                    '--dart-define=SUPABASE_PUBLISHABLE_KEY=<publishable-key>',
                    textAlign: TextAlign.center,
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
