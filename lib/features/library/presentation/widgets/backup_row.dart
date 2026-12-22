import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/duo_icon.dart';
import '../../../../core/widgets/list_row.dart';
import '../../../settings/application/settings_controller.dart';
import '../backup_page.dart';

/// The way into the Backup page, showing at a glance whether the automatic
/// backup is on. Shared by onboarding and Settings.
class BackupRow extends ConsumerWidget {
  const BackupRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final folder = ref.watch(
      settingsProvider.select((settings) => settings.backupFolder),
    );

    return ListRow(
      icon: DuoIcons.cloud,
      title: 'Backup',
      subtitle: folder?.label ?? 'Uninstalling deletes your vault.',
      value: folder == null ? 'Off' : 'On',
      onTap: () => Navigator.push(context, BackupPage.route()),
    );
  }
}
