import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/empty_state.dart';
import '../application/library_providers.dart';
import '../domain/board.dart';
import '../domain/meme.dart';
import 'board_page.dart';

/// Every board with its meme count, and a way to make a new one.
class BoardsPage extends ConsumerWidget {
  const BoardsPage({super.key});

  Future<void> _createBoard(BuildContext context, WidgetRef ref) async {
    final library = ref.read(memeLibraryProvider);
    final name = await promptForName(context, title: 'New board');
    if (name != null) await library.createBoard(name);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final boards = ref.watch(boardsProvider).value ?? const <Board>[];
    final memes = ref.watch(memesProvider).value ?? const <Meme>[];

    final counts = <String, int>{};
    for (final meme in memes) {
      for (final boardId in meme.boardIds) {
        counts[boardId] = (counts[boardId] ?? 0) + 1;
      }
    }

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.margin,
            vertical: AppSpacing.md,
          ),
          child: OutlinedButton.icon(
            onPressed: () => _createBoard(context, ref),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('New board'),
          ),
        ),
        const Divider(),
        Expanded(
          child: boards.isEmpty
              ? const EmptyState(
                  icon: Icons.folder_open_rounded,
                  title: 'No boards yet',
                  message:
                      'Boards group memes your way — reactions, movie '
                      'lines, that one friend. A meme can be on several.',
                )
              : ListView.separated(
                  itemCount: boards.length,
                  separatorBuilder: (context, _) => const Divider(),
                  itemBuilder: (context, index) {
                    final board = boards[index];
                    return ListTile(
                      title: Text(board.name),
                      trailing: Text('${counts[board.id] ?? 0}'),
                      onTap: () =>
                          Navigator.push(context, BoardPage.route(board.id)),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
