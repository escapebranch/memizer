import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/empty_state.dart';
import '../application/library_providers.dart';
import '../domain/board.dart';
import '../domain/meme_filter.dart';
import 'library_flows.dart';
import 'widgets/import_button.dart';
import 'widgets/meme_grid.dart';

enum _BoardAction { rename, delete }

/// The memes filed under one board. Importing from here files new memes
/// under it directly.
class BoardPage extends ConsumerWidget {
  const BoardPage({super.key, required this.boardId});

  final String boardId;

  static Route<void> route(String boardId) =>
      MaterialPageRoute(builder: (context) => BoardPage(boardId: boardId));

  Future<void> _rename(BuildContext context, WidgetRef ref, Board board) async {
    final library = ref.read(memeLibraryProvider);
    final name = await promptForName(
      context,
      title: 'Rename board',
      initialValue: board.name,
    );
    if (name != null) await library.renameBoard(board, name);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Board board) async {
    final library = ref.read(memeLibraryProvider);
    final confirmed = await confirm(
      context,
      title: 'Delete "${board.name}"?',
      message: 'Only the board goes. Its memes stay in your vault.',
      action: 'Delete',
    );
    if (!confirmed || !context.mounted) return;

    Navigator.pop(context);
    await library.deleteBoard(board);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(boardProvider(boardId));
    // Null while the route animates out after a delete.
    if (board == null) return const Scaffold();

    return Scaffold(
      appBar: AppBar(
        title: Text(board.name),
        actions: [
          PopupMenuButton<_BoardAction>(
            onSelected: (action) => switch (action) {
              _BoardAction.rename => _rename(context, ref, board),
              _BoardAction.delete => _delete(context, ref, board),
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: _BoardAction.rename, child: Text('Rename')),
              PopupMenuItem(value: _BoardAction.delete, child: Text('Delete')),
            ],
          ),
        ],
      ),
      body: MemeGrid(
        filter: MemeFilter(boardId: boardId),
        selectionActions: [
          SelectionAction(
            label: 'Remove from board',
            run: (context, ref, memes) =>
                removeFromBoard(context, ref, memes, board),
          ),
          SelectionAction.toBoard,
          SelectionAction.delete,
        ],
        empty: const EmptyState(
          icon: Icons.folder_open_rounded,
          title: 'Nothing on this board',
          message:
              'Tap + to add memes from your vault, or to import new '
              'ones straight onto this board.',
        ),
      ),
      floatingActionButton: ImportButton(boardId: boardId),
    );
  }
}
