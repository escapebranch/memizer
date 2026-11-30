import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_label.dart';
import '../application/library_providers.dart';
import '../domain/meme.dart';
import 'meme_detail_page.dart';
import 'widgets/meme_tile.dart';

/// Sets of memes whose files are byte-for-byte the same. Open any copy to
/// compare, or clear a whole set down to its oldest copy in one tap.
class DuplicatesPage extends ConsumerWidget {
  const DuplicatesPage({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (context) => const DuplicatesPage());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(duplicateGroupsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Duplicates')),
      body: groups.isEmpty
          ? const EmptyState(
              icon: Icons.check_rounded,
              title: 'No duplicates',
              message: 'No file is stored in your vault more than once.',
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              itemCount: groups.length,
              separatorBuilder: (context, _) =>
                  const Divider(height: AppSpacing.xl * 2),
              itemBuilder: (context, index) => _DuplicateSet(
                // Keyed by the hash the whole set shares.
                key: ValueKey(groups[index].first.contentHash),
                memes: groups[index],
              ),
            ),
    );
  }
}

class _DuplicateSet extends ConsumerWidget {
  const _DuplicateSet({super.key, required this.memes});

  /// At least two, oldest first.
  final List<Meme> memes;

  static const _tileSize = 104.0;

  Future<void> _keepOldest(BuildContext context, WidgetRef ref) async {
    final library = ref.read(memeLibraryProvider);
    final extras = memes.skip(1).toList();

    final confirmed = await confirm(
      context,
      title:
          'Delete ${extras.length == 1 ? '1 copy' : '${extras.length} copies'}?',
      message:
          'The oldest copy stays, with its title and tags. '
          'Titles and tags on the others are lost.',
      action: 'Delete',
    );
    if (!confirmed) return;

    for (final extra in extras) {
      await library.delete(extra);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
      child: Column(
        crossAxisAlignment: .start,
        spacing: AppSpacing.md,
        children: [
          SectionLabel('${memes.length} copies'),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final meme in memes)
                SizedBox.square(
                  key: ValueKey(meme.id),
                  dimension: _tileSize,
                  child: MemeTile(
                    meme: meme,
                    onTap: () => Navigator.push(
                      context,
                      MemeDetailPage.route(among: memes, open: meme),
                    ),
                  ),
                ),
            ],
          ),
          OutlinedButton(
            onPressed: () => _keepOldest(context, ref),
            child: const Text('Keep the oldest, delete the rest'),
          ),
        ],
      ),
    );
  }
}
