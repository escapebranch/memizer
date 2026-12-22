import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../settings/application/settings_controller.dart';
import '../../application/auto_backup.dart';
import '../library_flows.dart';

/// Everything about the automatic backup: why it matters, where the backup
/// is kept, when it was last taken, and the controls to set it up.
///
/// Shared by onboarding, Settings and the Backup page so all three say the
/// same thing.
class BackupSection extends ConsumerWidget {
  const BackupSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colorTokens;
    final settings = ref.watch(settingsProvider);
    final status = ref.watch(autoBackupProvider);
    final folder = settings.backupFolder;
    final muted = context.text.bodyMedium?.copyWith(color: colors.textMuted);

    return Column(
      crossAxisAlignment: .start,
      spacing: AppSpacing.md,
      children: [
        Text('Automatic backup', style: context.text.titleMedium),
        Text(
          'Your memes live only inside Memizer. Uninstalling the app deletes '
          'them — unless a backup is kept somewhere else. Choose a folder '
          'and Memizer keeps one up-to-date backup file in it.',
          style: muted,
        ),
        if (folder == null)
          OutlinedButton(
            onPressed: () => chooseBackupFolder(context, ref),
            child: const Text('Choose backup folder'),
          )
        else ...[
          _Fact(label: 'Stored in', value: folder.label),
          const _Fact(label: 'File', value: AutoBackup.fileName),
          _Fact(
            label: 'Last backup',
            value: status.running
                ? 'Backing up…'
                : switch (settings.lastBackupAt) {
                    final time? => _formatDateTime(time),
                    null => 'Not yet',
                  },
          ),
          if (status.error case final error?)
            Text(
              error,
              style: context.text.bodyMedium?.copyWith(
                color: context.scheme.error,
              ),
            ),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              FilledButton(
                onPressed: status.running
                    ? null
                    : ref.read(autoBackupProvider.notifier).run,
                child: const Text('Back up now'),
              ),
              OutlinedButton(
                onPressed: () => chooseBackupFolder(context, ref),
                child: const Text('Change folder'),
              ),
              TextButton(
                onPressed: () =>
                    ref.read(settingsProvider.notifier).setBackupFolder(null),
                child: const Text('Turn off'),
              ),
            ],
          ),
          Text(
            'To get your memes back after reinstalling: ⋮ → Restore backup, '
            'then pick this file.',
            style: muted,
          ),
        ],
      ],
    );
  }
}

/// A caption and its value on one line, e.g. `STORED IN  Documents/Memes`.
class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorTokens;

    return Row(
      crossAxisAlignment: .start,
      spacing: AppSpacing.md,
      children: [
        SizedBox(
          width: 96,
          child: Text(
            label.toUpperCase(),
            style: context.text.labelMedium?.copyWith(color: colors.textMuted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: context.text.bodyMedium?.copyWith(
              color: colors.starkPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

/// `30.11.2026 at 10:04`
String _formatDateTime(DateTime time) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(time.day)}.${two(time.month)}.${time.year} '
      'at ${two(time.hour)}:${two(time.minute)}';
}
