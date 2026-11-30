import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../library/application/library_providers.dart';
import '../application/settings_controller.dart';

/// The switch for removing originals from the gallery after import. Shared
/// by onboarding and the settings page so both always say the same thing.
class RemoveOriginalsTile extends ConsumerWidget {
  const RemoveOriginalsTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filesToo = ref.watch(originalsAccessProvider).canRemove;

    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text('Remove originals after import'),
      subtitle: Text(
        'Photos and videos leave your gallery once they are safely in the '
        'vault. Your phone asks you to confirm each time. '
        '${filesToo ? 'Files you pick from Files are removed too, after you '
                  'confirm; any that cannot be are listed on the Vault.' : 'Files you pick from Files are always left where they are.'}',
      ),
      value: ref.watch(settingsProvider).removeOriginals,
      onChanged: ref.read(settingsProvider.notifier).setRemoveOriginals,
    );
  }
}
