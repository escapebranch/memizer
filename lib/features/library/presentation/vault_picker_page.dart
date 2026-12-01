import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/search_field.dart';
import '../application/library_providers.dart';
import '../domain/meme.dart';
import '../domain/meme_filter.dart';
import 'widgets/meme_tile.dart';

/// Lets the user pick memes that are already in the vault. Pops with the
/// picked memes, or null if the user backs out.
class VaultPickerPage extends ConsumerStatefulWidget {
  const VaultPickerPage({super.key, required this.title, this.hideBoardId});

  final String title;

  /// Memes already on this board are left out: there is nothing to add.
  final String? hideBoardId;

  static Route<List<Meme>> route({required String title, String? hideBoardId}) {
    return MaterialPageRoute(
      builder: (context) =>
          VaultPickerPage(title: title, hideBoardId: hideBoardId),
    );
  }

  @override
  ConsumerState<VaultPickerPage> createState() => _VaultPickerPageState();
}

class _VaultPickerPageState extends ConsumerState<VaultPickerPage> {
  final _picked = <String>{};
  String _query = '';

  static const _gap = 2.0;

  @override
  Widget build(BuildContext context) {
    final vault = ref.watch(memesProvider).value ?? const <Meme>[];
    final candidates = [
      for (final meme in vault)
        if (!meme.boardIds.contains(widget.hideBoardId)) meme,
    ];
    final shown = MemeFilter(query: _query).apply(candidates);
    // Picks stay picked while a search hides them.
    final picked = [
      for (final meme in candidates)
        if (_picked.contains(meme.id)) meme,
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          TextButton(
            onPressed: picked.isEmpty
                ? null
                : () => Navigator.pop(context, picked),
            child: Text(picked.isEmpty ? 'Add' : 'Add ${picked.length}'),
          ),
        ],
      ),
      body: candidates.isEmpty
          ? const EmptyState(
              icon: Icons.check_rounded,
              title: 'Nothing to add',
              message: 'Every meme in your vault is already here.',
            )
          : Column(
              crossAxisAlignment: .stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.margin),
                  child: SearchField(
                    hint: 'Search titles and tags',
                    onChanged: (query) => setState(() => _query = query),
                  ),
                ),
                Expanded(
                  child: shown.isEmpty
                      ? const EmptyState(
                          icon: Icons.search_off_rounded,
                          title: 'Nothing found',
                          message: 'Try fewer words.',
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.all(_gap),
                          keyboardDismissBehavior: .onDrag,
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 140,
                                mainAxisSpacing: _gap,
                                crossAxisSpacing: _gap,
                              ),
                          itemCount: shown.length,
                          itemBuilder: (context, index) {
                            final meme = shown[index];
                            return MemeTile(
                              key: ValueKey(meme.id),
                              meme: meme,
                              selected: _picked.contains(meme.id),
                              onTap: () => setState(() {
                                if (!_picked.remove(meme.id)) {
                                  _picked.add(meme.id);
                                }
                              }),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
