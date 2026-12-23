import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:memizer/core/widgets/dialogs.dart';

import '../../../app/tutorial.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/duo_icon.dart';
import '../../../core/widgets/list_row.dart';
import '../../../core/widgets/row_group.dart';
import '../../../core/widgets/section_label.dart';
import '../../about/application/update_check.dart';
import '../../about/presentation/about_page.dart';
import '../../library/application/auto_import.dart';
import '../../library/application/library_providers.dart';
import '../../library/presentation/auto_import_page.dart';
import '../../library/presentation/storage_page.dart';
import '../../library/presentation/widgets/backup_row.dart';
import 'appearance_picker.dart';
import 'remove_originals_tile.dart';
import 'silent_delete_row.dart';

/// Everything that is not a meme: how the app looks and behaves, the
/// vault's upkeep, and the app itself.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (context) => const SettingsPage());

  static Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    Uri address,
  ) async {
    final opened = await ref.read(linkOpenerProvider).open(address);
    if (!opened && context.mounted) {
      showMessage(context, 'Could not open $address');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const gap = SizedBox(height: AppSpacing.xl);
    final status = ref.watch(updateCheckProvider);
    final check = ref.read(updateCheckProvider.notifier).run;
    final watched = ref.watch(
      autoImportProvider.select((settings) => settings.folders.length),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: AppSpacing.page,
        children: [
          const SectionLabel('Appearance'),
          const SizedBox(height: AppSpacing.sm),
          const AppearancePicker(),
          gap,
          RowGroup(
            label: 'Import',
            children: [
              const RemoveOriginalsTile(),
              if (ref.watch(silentDeleteOfferedProvider))
                const SilentDeleteRow(),
              if (ref.watch(watchedFolderAccessProvider).supported)
                ListRow(
                  icon: DuoIcons.sync,
                  title: 'Auto-import',
                  value: watched == 0 ? 'Off' : 'On',
                  onTap: () => Navigator.push(context, AutoImportPage.route()),
                ),
            ],
          ),
          gap,
          RowGroup(
            label: 'Vault',
            children: [
              const BackupRow(),
              ListRow(
                icon: DuoIcons.storage,
                title: 'Storage',
                onTap: () => Navigator.push(context, StoragePage.route()),
              ),
            ],
          ),
          gap,
          RowGroup(
            label: 'App',
            children: [
              ListRow(
                icon: DuoIcons.info,
                title: 'About',
                value: '${ref.watch(installedVersionProvider)}',
                onTap: () => Navigator.push(context, AboutPage.route()),
              ),
              ListRow(
                icon: DuoIcons.learn,
                title: 'Tutorial',
                onTap: () => Navigator.push(context, TutorialPage.route()),
              ),
              switch (status) {
                UpdateNotChecked() => ListRow(
                  icon: DuoIcons.sync,
                  title: 'Check for updates',
                  onTap: check,
                ),
                UpdateChecking() => const ListRow(
                  icon: DuoIcons.sync,
                  title: 'Checking…',
                ),
                UpToDate() => ListRow(
                  icon: DuoIcons.check,
                  title: 'Up to date',
                  onTap: check,
                ),
                UpdateCheckFailed() => ListRow(
                  icon: DuoIcons.cloudOff,
                  title: 'Could not check',
                  subtitle: 'Tap to try again.',
                  onTap: check,
                ),
                UpdateAvailable(:final update) => ListRow(
                  icon: DuoIcons.download,
                  title: 'Version ${update.version} is available',
                  subtitle: 'Tap to download.',
                  onTap: () =>
                      SettingsPage._open(context, ref, update.download),
                ),
              },
            ],
          ),
        ],
      ),
    );
  }
}
