import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/duo_icon.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/menu_line.dart';
import '../application/library_providers.dart';
import '../domain/board.dart';
import '../domain/meme_filter.dart';
import 'library_flows.dart';
import 'widgets/import_button.dart';
import 'widgets/meme_grid.dart';

enum _BoardAction { stickers, removeStickers, rename, delete }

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

    final stickers = ref.read(boardStickersProvider);
    Navigator.pop(context);
    await library.deleteBoard(board);
    // A pack with no board behind it could never be updated or removed.
    await stickers.remove(board);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(boardProvider(boardId));
    // Null while the route animates out after a delete.
    if (board == null) return const Scaffold();

    final canMakeStickers = ref.watch(boardStickersProvider).supported;
    final hasStickers =
        ref.watch(boardHasStickersProvider(boardId)).value ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Text(board.name),
        actions: [
          PopupMenuButton<_BoardAction>(
            tooltip: 'More',
            icon: const DuoIcon(DuoIcons.more),
            onSelected: (action) => switch (action) {
              _BoardAction.stickers => sendBoardAsStickers(context, ref, board),
              _BoardAction.removeStickers => removeBoardStickers(
                context,
                ref,
                board,
              ),
              _BoardAction.rename => _rename(context, ref, board),
              _BoardAction.delete => _delete(context, ref, board),
            },
            itemBuilder: (context) => [
              if (canMakeStickers)
                PopupMenuItem(
                  value: _BoardAction.stickers,
                  child: MenuLine(
                    DuoIcons.sticker,
                    hasStickers ? 'Update stickers' : 'WhatsApp stickers',
                  ),
                ),
              if (hasStickers)
                const PopupMenuItem(
                  value: _BoardAction.removeStickers,
                  child: MenuLine(DuoIcons.close, 'Remove stickers'),
                ),
              const PopupMenuItem(
                value: _BoardAction.rename,
                child: MenuLine(DuoIcons.edit, 'Rename'),
              ),
              const PopupMenuItem(
                value: _BoardAction.delete,
                child: MenuLine(DuoIcons.trash, 'Delete'),
              ),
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
          icon: DuoIcons.board,
          title: 'Nothing on this board',
          message: 'Tap + to add from your vault or import.',
        ),
      ),
      floatingActionButton: ImportButton(boardId: boardId),
    );
  }
}
