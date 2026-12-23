import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/duo_icon.dart';
import '../../../core/widgets/empty_state.dart';
import '../application/library_providers.dart';
import '../domain/meme.dart';
import '../domain/meme_filter.dart';
import 'library_flows.dart';
import 'widgets/meme_grid.dart';

/// Memes whose original file is still on the phone, outside the vault.
/// Remove the originals — all at once, or long-press to pick some — or keep
/// them, which clears them from this list.
class OriginalsPage extends ConsumerWidget {
  const OriginalsPage({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (context) => const OriginalsPage());

  static const _filter = MemeFilter(withOriginalOnly: true);

  static const _removeSelected = SelectionAction(
    icon: DuoIcons.moveOut,
    label: 'Remove originals',
    run: removeOriginalsOf,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final memes = _filter.apply(
      ref.watch(memesProvider).value ?? const <Meme>[],
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Originals')),
      body: Column(
        crossAxisAlignment: .stretch,
        children: [
          if (memes.isNotEmpty)
            Padding(
              padding: AppSpacing.page,
              child: Column(
                crossAxisAlignment: .start,
                spacing: AppSpacing.lg,
                children: [
                  Text(
                    'Already in your vault, and still on your phone. '
                    'Long-press to pick some.',
                    style: context.text.bodyMedium?.copyWith(
                      color: context.colorTokens.textMuted,
                    ),
                  ),
                  Row(
                    spacing: AppSpacing.sm,
                    children: [
                      FilledButton(
                        onPressed: () => removeOriginalsOf(context, ref, memes),
                        child: const Text('Remove all'),
                      ),
                      OutlinedButton(
                        onPressed: () => keepOriginalsOf(context, ref, memes),
                        child: const Text('Keep all'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          const Expanded(
            child: MemeGrid(
              filter: _filter,
              selectionActions: [_removeSelected],
              empty: EmptyState(
                icon: DuoIcons.check,
                title: 'No originals left',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
