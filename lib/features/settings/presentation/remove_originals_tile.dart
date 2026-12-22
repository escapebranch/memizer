import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/duo_icon.dart';
import '../../../core/widgets/list_row.dart';
import '../../library/application/library_providers.dart';
import '../../library/data/media_management.dart';
import '../application/settings_controller.dart';

/// The switch for removing originals after import. Shared by onboarding and
/// Settings so both always say the same thing.
class RemoveOriginalsTile extends ConsumerWidget {
  const RemoveOriginalsTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(
      settingsProvider.select((settings) => settings.removeOriginals),
    );
    final toggle = ref.read(settingsProvider.notifier).setRemoveOriginals;

    final silent =
        ref.watch(silentDeleteProvider).value == SilentDelete.granted;

    return ListRow(
      icon: DuoIcons.moveOut,
      title: 'Remove originals',
      subtitle: silent
          ? 'After import, without asking.'
          : 'After import. Your phone asks first.',
      trailing: Switch(value: enabled, onChanged: toggle),
      onTap: () => toggle(!enabled),
    );
  }
}
