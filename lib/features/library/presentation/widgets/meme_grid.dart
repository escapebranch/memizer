import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/duo_icon.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/menu_line.dart';
import '../../application/library_providers.dart';
import '../../domain/meme.dart';
import '../../domain/meme_filter.dart';
import '../library_flows.dart';
import '../meme_detail_page.dart';
import '../sticker_flows.dart';
import 'meme_tile.dart';

/// What a grid's selection bar offers to do with the picked memes.
class SelectionAction {
  const SelectionAction({
    required this.icon,
    required this.label,
    required this.run,
  });

  static const delete = SelectionAction(
    icon: DuoIcons.trash,
    label: 'Delete',
    run: deleteMemes,
  );
  static const toBoard = SelectionAction(
    icon: DuoIcons.board,
    label: 'Add to board',
    run: addToBoard,
  );
  static const toStickers = SelectionAction(
    icon: DuoIcons.sticker,
    label: 'Make stickers',
    run: makeStickerPack,
  );
  static const moveOut = SelectionAction(
    icon: DuoIcons.moveOut,
    label: 'Move out',
    run: moveOutOfVault,
  );

  final DuoGlyph icon;

  final String label;

  /// Returns whether it went ahead, in which case the selection is cleared.
  final Future<bool> Function(BuildContext, WidgetRef, List<Meme>) run;
}

/// The memes matching [filter], as a grid — or [empty] when there are none.
///
/// Tap a tile to open it; from there, swiping moves through this same list.
/// Long-press a tile to start selecting; while selecting, taps add to or
/// remove from the selection, and a bar above the grid offers
/// [selectionActions] — by default: add to a board, make stickers, move out,
/// delete.
class MemeGrid extends ConsumerStatefulWidget {
  const MemeGrid({
    super.key,
    this.filter = const MemeFilter(),
    required this.empty,
    this.selectionActions,
  });

  final MemeFilter filter;
  final Widget empty;

  /// Null offers the usual set. A single action shows as a button, several
  /// as a menu.
  final List<SelectionAction>? selectionActions;

  @override
  ConsumerState<MemeGrid> createState() => _MemeGridState();
}

class _MemeGridState extends ConsumerState<MemeGrid> {
  /// Ids the user has picked. May briefly hold ids that are no longer shown
  /// (filtered out, or deleted elsewhere); only shown memes are ever acted on.
  final _picked = <String>{};

  static const _gap = AppSpacing.sm;

  /// Leaves the last row clear of the floating import button.
  static const _bottomInset = 96.0;

  void _toggle(Meme meme) {
    setState(() {
      if (!_picked.remove(meme.id)) _picked.add(meme.id);
    });
  }

  void _clear() => setState(_picked.clear);

  Future<void> _act(SelectionAction action, List<Meme> selected) async {
    final done = await action.run(context, ref, selected);
    if (done && mounted) _clear();
  }

  @override
  Widget build(BuildContext context) {
    switch (ref.watch(memesProvider)) {
      case AsyncData(:final value):
        final memes = widget.filter.apply(value);
        if (memes.isEmpty) return widget.empty;

        final selected = [
          for (final meme in memes)
            if (_picked.contains(meme.id)) meme,
        ];
        final selecting = selected.isNotEmpty;
        final actions =
            widget.selectionActions ??
            [
              SelectionAction.toBoard,
              if (ref.watch(stickerPackStoreProvider).supported)
                SelectionAction.toStickers,
              if (ref.watch(publicMediaProvider).supported)
                SelectionAction.moveOut,
              SelectionAction.delete,
            ];

        return PopScope(
          // While selecting, "back" leaves selection instead of the page.
          canPop: !selecting,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _clear();
          },
          child: Column(
            children: [
              if (selecting)
                _SelectionBar(
                  count: selected.length,
                  onCancel: _clear,
                  onSelectAll: () => setState(
                    () => _picked.addAll(memes.map((meme) => meme.id)),
                  ),
                  actions: actions,
                  onAction: (action) => _act(action, selected),
                ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    _gap,
                    _gap,
                    _gap,
                    _bottomInset,
                  ),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 140,
                    mainAxisSpacing: _gap,
                    crossAxisSpacing: _gap,
                  ),
                  // Scrolling the results puts a search keyboard away.
                  keyboardDismissBehavior: .onDrag,
                  itemCount: memes.length,
                  itemBuilder: (context, index) {
                    final meme = memes[index];
                    return MemeTile(
                      key: ValueKey(meme.id),
                      meme: meme,
                      selected: _picked.contains(meme.id),
                      onTap: selecting
                          ? () => _toggle(meme)
                          : () => Navigator.push(
                              context,
                              MemeDetailPage.route(among: memes, open: meme),
                            ),
                      onLongPress: () => _toggle(meme),
                    );
                  },
                ),
              ),
            ],
          ),
        );

      case AsyncError(:final error):
        return EmptyState(
          icon: DuoIcons.alert,
          title: 'Could not open the vault',
          message: '$error',
        );

      case AsyncLoading():
        // Reading the local database takes a frame or two; a spinner would
        // only flicker.
        return const SizedBox.shrink();
    }
  }
}

class _SelectionBar extends StatelessWidget {
  const _SelectionBar({
    required this.count,
    required this.onCancel,
    required this.onSelectAll,
    required this.actions,
    required this.onAction,
  });

  final int count;
  final VoidCallback onCancel;
  final VoidCallback onSelectAll;
  final List<SelectionAction> actions;
  final ValueChanged<SelectionAction> onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorTokens;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.symmetric(
          horizontal: BorderSide(color: colors.borderHairline),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        child: Row(
          children: [
            IconButton(
              onPressed: onCancel,
              tooltip: 'Cancel selection',
              icon: const DuoIcon(DuoIcons.close, size: 20),
            ),
            Expanded(
              child: Text(
                '$count SELECTED',
                style: context.text.labelMedium?.copyWith(
                  color: colors.starkPrimary,
                ),
              ),
            ),
            TextButton(onPressed: onSelectAll, child: const Text('All')),
            if (actions case [final only])
              TextButton(
                onPressed: () => onAction(only),
                child: Text(only.label),
              )
            else
              PopupMenuButton<SelectionAction>(
                tooltip: 'Actions',
                icon: const DuoIcon(DuoIcons.more),
                onSelected: onAction,
                itemBuilder: (context) => [
                  for (final action in actions)
                    PopupMenuItem(
                      value: action,
                      child: MenuLine(action.icon, action.label),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
