import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memizer/features/library/presentation/library_flows.dart';

import '../core/theme/app_theme.dart';
import '../core/widgets/logo_mark.dart';
import '../features/library/application/library_providers.dart';
import '../features/library/presentation/widgets/backup_section.dart';
import '../features/settings/application/settings_controller.dart';
import '../features/settings/presentation/remove_originals_tile.dart';

/// Shown once, on first launch: what the vault is, the one choice worth
/// making up front, and — if that choice needs it — the photo access prompt.
class OnboardingPage extends ConsumerWidget {
  const OnboardingPage({super.key});

  Future<void> _start(WidgetRef ref) async {
    final gallery = ref.read(deviceGalleryProvider);
    final removeOriginals = ref.read(settingsProvider).removeOriginals;

    // Onboarding is finished first, so nothing about the permission prompt
    // can leave the user stuck on this screen.
    await ref.read(settingsProvider.notifier).completeOnboarding();

    // Asked now, right after the explanation, rather than cold on the first
    // import. Refusing is fine: imports then leave originals in place.
    if (removeOriginals) await gallery.requestAccess();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colorTokens;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: AppSpacing.allXl,
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: .start,
                    children: [
                      const SizedBox(height: AppSpacing.xl * 2),
                      const LogoMark(height: 40),
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        'Your memes,\nout of your gallery.',
                        style: context.text.displaySmall?.copyWith(
                          color: colors.starkPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl * 2),
                      const _Point(
                        icon: Icons.grid_view_rounded,
                        title: 'One vault',
                        body:
                            'Photos, videos, GIFs and sounds live here, '
                            'not scattered across your camera roll.',
                      ),
                      const _Point(
                        icon: Icons.search_rounded,
                        title: 'Found in seconds',
                        body:
                            'Tag them, file them on boards, and search '
                            'by anything you remember.',
                      ),
                      const _Point(
                        icon: Icons.lock_outline_rounded,
                        title: 'Private',
                        body:
                            'Everything stays on this phone. '
                            'Back it up to one file whenever you like.',
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      const Divider(),
                      const SizedBox(height: AppSpacing.sm),
                      const RemoveOriginalsTile(),
                      const SizedBox(height: AppSpacing.sm),
                      const Divider(),
                      const SizedBox(height: AppSpacing.lg),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: AppSpacing.md,
                        children: [
                          Text(
                            "Restore Backup",
                            style: context.text.titleMedium,
                          ),
                          Text(
                            "Select a backup file to restore. Once a valid backup file is selected, the import will begin in the background. You can import multiple files.",
                            style: context.text.bodyMedium?.copyWith(color: colors.textMuted),
                          ),
                          FilledButton(
                            onPressed: () => restoreLibrary(context, ref),
                            child: const Text("Choose backup file")
                          )
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      const Divider(),
                      const SizedBox(height: AppSpacing.sm),
                      const BackupSection(),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: () => _start(ref),
                child: const Text('Get started'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorTokens;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Row(
        crossAxisAlignment: .start,
        spacing: AppSpacing.lg,
        children: [
          Icon(icon, size: 20, color: colors.starkPrimary),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              spacing: AppSpacing.xs,
              children: [
                Text(title, style: context.text.titleMedium),
                Text(
                  body,
                  style: context.text.bodyMedium?.copyWith(
                    color: colors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
