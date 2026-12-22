import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/duo_icon.dart';
import '../../../core/widgets/list_row.dart';
import '../../../core/widgets/row_group.dart';
import '../../settings/application/settings_controller.dart';
import '../application/auto_backup.dart';
import 'library_flows.dart';

/// Keeping the vault safe outside the app: the automatic backup, and
/// exporting or restoring a backup by hand.
class BackupPage extends ConsumerWidget {
  const BackupPage({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (context) => const BackupPage());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colorTokens;
    final settings = ref.watch(settingsProvider);
    final status = ref.watch(autoBackupProvider);
    final folder = settings.backupFolder;

    return Scaffold(
      appBar: AppBar(title: const Text('Backup')),
      body: ListView(
        padding: AppSpacing.page,
        children: [
          Text(
            'Uninstalling Memizer deletes your vault. '
            'A backup outside the app survives it.',
            style: context.text.bodyMedium?.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: AppSpacing.xl),
          if (folder == null)
            RowGroup(
              label: 'Automatic',
              children: [
                ListRow(
                  icon: DuoIcons.board,
                  title: 'Choose backup folder',
                  subtitle: 'Kept up to date as your vault changes.',
                  onTap: () => chooseBackupFolder(context, ref),
                ),
              ],
            )
          else ...[
            RowGroup(
              label: 'Automatic',
              children: [
                ListRow(
                  icon: DuoIcons.board,
                  title: folder.label,
                  subtitle: AutoBackup.fileName,
                  value: 'Change',
                  onTap: () => chooseBackupFolder(context, ref),
                ),
                ListRow(
                  icon: DuoIcons.clock,
                  title: 'Last backup',
                  value: status.running
                      ? 'Backing up…'
                      : switch (settings.lastBackupAt) {
                          final time? => _formatDateTime(time),
                          null => 'Not yet',
                        },
                ),
              ],
            ),
            if (status.error case final error?) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                error,
                style: context.text.bodyMedium?.copyWith(
                  color: context.scheme.error,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Row(
              spacing: AppSpacing.sm,
              children: [
                FilledButton(
                  onPressed: status.running
                      ? null
                      : ref.read(autoBackupProvider.notifier).run,
                  child: const Text('Back up now'),
                ),
                TextButton(
                  onPressed: () =>
                      ref.read(settingsProvider.notifier).setBackupFolder(null),
                  child: const Text('Turn off'),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          RowGroup(
            label: 'Manual',
            children: [
              ListRow(
                icon: DuoIcons.upload,
                title: 'Export a backup',
                subtitle: 'One file, to save or send anywhere.',
                onTap: () => exportLibrary(context, ref),
              ),
              ListRow(
                icon: DuoIcons.download,
                title: 'Restore a backup',
                subtitle: 'Adds what a backup file holds.',
                onTap: () => restoreLibrary(context, ref),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// `30.11.2026, 10:04`
String _formatDateTime(DateTime time) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(time.day)}.${two(time.month)}.${time.year}, '
      '${two(time.hour)}:${two(time.minute)}';
}
