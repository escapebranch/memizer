import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_chip.dart';
import '../application/settings_controller.dart';
import '../domain/app_settings.dart';

/// Light, dark, or whatever the phone is set to.
class AppearancePicker extends ConsumerWidget {
  const AppearancePicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(
      settingsProvider.select((settings) => settings.appearance),
    );

    return Row(
      spacing: AppSpacing.sm,
      children: [
        for (final appearance in Appearance.values)
          AppChip(
            label: appearance.label,
            selected: appearance == current,
            onTap: () =>
                ref.read(settingsProvider.notifier).setAppearance(appearance),
          ),
      ],
    );
  }
}
