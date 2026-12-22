import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/duo_icon.dart';
import '../../../core/widgets/list_row.dart';
import '../../library/application/library_providers.dart';
import '../../library/data/media_management.dart';

/// Shows whether originals can be deleted without the phone asking, and
/// leads to the system screen that allows it. Only worth showing where
/// `silentDeleteOfferedProvider` says the phone has such a permission.
///
/// Shared by onboarding and Settings.
class SilentDeleteRow extends ConsumerStatefulWidget {
  const SilentDeleteRow({super.key});

  @override
  ConsumerState<SilentDeleteRow> createState() => _SilentDeleteRowState();
}

class _SilentDeleteRowState extends ConsumerState<SilentDeleteRow> {
  // The answer changes on a system screen, outside the app: read it again
  // each time the app comes back.
  late final _lifecycle = AppLifecycleListener(
    onResume: () => ref.invalidate(silentDeleteProvider),
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final granted =
        ref.watch(silentDeleteProvider).value == SilentDelete.granted;

    return ListRow(
      icon: DuoIcons.shield,
      title: 'Delete without asking',
      subtitle: granted
          ? 'Originals are removed silently.'
          : 'Allow once, instead of a prompt each time.',
      value: granted ? 'Allowed' : 'Off',
      onTap: ref.read(mediaManagementProvider).openSettings,
    );
  }
}
