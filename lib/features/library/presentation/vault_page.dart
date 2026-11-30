import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/choice_bar.dart';
import '../../../core/widgets/empty_state.dart';
import '../application/library_providers.dart';
import '../domain/meme.dart';
import '../domain/meme_filter.dart';
import 'widgets/attention_strip.dart';
import 'widgets/meme_grid.dart';

/// Everything in the vault, newest first, narrowed by media type. Leads with
/// whatever needs the user's attention.
class VaultPage extends ConsumerStatefulWidget {
  const VaultPage({super.key});

  @override
  ConsumerState<VaultPage> createState() => _VaultPageState();
}

class _VaultPageState extends ConsumerState<VaultPage> {
  /// Null shows every type.
  MemeType? _type;

  @override
  Widget build(BuildContext context) {
    final type = _type;
    final memes = ref.watch(memesProvider).value ?? const <Meme>[];

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: ChoiceBar<MemeType?>(
            options: const [null, ...MemeType.values],
            labelOf: (type) => type?.label ?? 'All',
            countOf: (type) => MemeFilter(type: type).apply(memes).length,
            isSelected: (type) => type == _type,
            onTap: (type) => setState(() => _type = type),
          ),
        ),
        const AttentionStrip(),
        Expanded(
          child: MemeGrid(
            filter: MemeFilter(type: type),
            empty: type == null
                ? const EmptyState(
                    icon: Icons.grid_view_rounded,
                    title: 'Your vault is empty',
                    message:
                        'Tap + to import memes. They move in here, '
                        'out of your gallery.',
                  )
                : EmptyState(
                    icon: Icons.grid_view_rounded,
                    title: 'No ${type.label.toLowerCase()} yet',
                    message: 'Tap + to import some.',
                  ),
          ),
        ),
      ],
    );
  }
}
