import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/widgets/duo_icon.dart';
import '../core/widgets/list_row.dart';
import '../core/widgets/logo_mark.dart';
import '../core/widgets/row_group.dart';
import '../core/widgets/section_label.dart';
import '../features/library/application/library_providers.dart';
import '../features/library/presentation/library_flows.dart';
import '../features/library/presentation/widgets/backup_row.dart';
import '../features/settings/application/settings_controller.dart';
import '../features/settings/presentation/remove_originals_tile.dart';
import '../features/settings/presentation/silent_delete_row.dart';
import 'tutorial.dart';

/// Shown once, on first launch: the tutorial (why, what), then the choices
/// worth making up front and — if they need it — the photo access prompt.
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
    return Scaffold(
      body: SteppedPages(
        header: const LogoMark(height: 40),
        pages: const [...TutorialSlide.all, _SetUp()],
        doneLabel: 'Get started',
        onDone: () => _start(ref),
      ),
    );
  }
}

class _SetUp extends ConsumerWidget {
  const _SetUp();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: .start,
        children: [
          const SectionLabel('How'),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Set it up your way.',
            style: context.text.displaySmall?.copyWith(
              color: context.colorTokens.starkPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.xl * 2),
          RowGroup(
            children: [
              const RemoveOriginalsTile(),
              if (ref.watch(silentDeleteOfferedProvider))
                const SilentDeleteRow(),
              const BackupRow(),
              ListRow(
                icon: DuoIcons.download,
                title: 'Restore a backup',
                onTap: () => restoreLibrary(context, ref),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
