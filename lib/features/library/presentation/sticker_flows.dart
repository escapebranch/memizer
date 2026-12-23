import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/duo_icon.dart';
import '../application/library_providers.dart';
import '../application/sticker_pack_store.dart';
import '../application/sticker_packs.dart';
import '../domain/board.dart';
import '../domain/meme.dart';
import '../domain/meme_filter.dart';
import '../domain/sticker_pack.dart';
import 'sticker_pack_page.dart';

// The ways into the sticker pack editor, and sending a single sticker.

/// Opens a new pack holding [memes]. Returns whether there was anything to
/// make stickers from.
Future<bool> makeStickerPack(
  BuildContext context,
  WidgetRef ref,
  List<Meme> memes,
) async {
  final usable = memes.where(canBeSticker).toList();
  if (usable.isEmpty) {
    showMessage(context, 'Stickers need a picture, GIF or video');
    return false;
  }
  await _open(context, usable);
  return true;
}

/// Opens [board]'s pack: the one made from it before, with whatever the
/// board has gained since, or a new one.
Future<void> openBoardStickers(
  BuildContext context,
  WidgetRef ref,
  Board board,
) async {
  final memes = MemeFilter(boardId: board.id)
      .apply(ref.read(memesProvider).value ?? const <Meme>[])
      .where(canBeSticker)
      .toList();
  final packs = await ref.read(stickerPacksProvider.future);
  if (!context.mounted) return;

  final existing = packs.where((pack) => pack.base == board.id).firstOrNull;
  if (existing == null && memes.isEmpty) {
    showMessage(context, 'Stickers need a picture, GIF or video');
    return;
  }
  await _open(
    context,
    memes,
    existing: existing,
    base: board.id,
    name: board.name,
  );
}

Future<void> _open(
  BuildContext context,
  List<Meme> memes, {
  StickerPack? existing,
  String? base,
  String name = '',
}) {
  final stickers = [
    // Stickers from version 1.0.4 do not say which meme they came from, so
    // the board's memes take their place rather than joining them.
    for (final sticker in existing?.stickers ?? const <Sticker>[])
      if (!sticker.source.startsWith('file-') || memes.isEmpty) sticker,
  ];
  final have = {for (final sticker in stickers) sticker.source};
  return Navigator.push(
    context,
    StickerPackPage.route(
      existing: existing,
      base: base,
      name: existing?.name ?? name,
      stickers: [
        ...stickers,
        for (final meme in memes)
          if (!have.contains(meme.id)) Sticker.of(meme),
      ],
    ),
  );
}

enum _StickerChoice { sendOnce, newPack }

/// Asks what to do with [meme] as a sticker: send it now, or put it in a
/// pack.
Future<void> useAsSticker(
  BuildContext context,
  WidgetRef ref,
  Meme meme,
) async {
  final notifier = ref.read(stickerPacksProvider.notifier);
  final packs = await ref.read(stickerPacksProvider.future);
  if (!context.mounted) return;

  final choice = await showModalBottomSheet<Object>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _StickerSheet(packs: packs),
  );
  if (choice == null || !context.mounted) return;

  if (choice is StickerPack) {
    await _open(context, [meme], existing: choice);
  } else if (choice == _StickerChoice.newPack) {
    await _open(context, [meme]);
  } else {
    showMessage(context, 'Making the sticker…');
    final answer = await notifier.sendOnce(meme);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    if (whatsAppProblem(answer) case final problem?) {
      showMessage(context, problem);
    }
  }
}

/// What went wrong between Memizer and WhatsApp, for the user; null when
/// nothing did.
String? whatsAppProblem(WhatsAppAnswer answer) => switch (answer) {
  .done || .cancelled => null,
  .missing => 'WhatsApp is not installed',
  .rejected => 'WhatsApp did not accept the pack',
  .unreadable => 'Could not make a sticker from this',
};

class _StickerSheet extends StatelessWidget {
  const _StickerSheet({required this.packs});

  final List<StickerPack> packs;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: .min,
          children: [
            ListTile(
              leading: const DuoIcon(DuoIcons.send),
              title: const Text('Send once'),
              subtitle: const Text('To a WhatsApp chat'),
              onTap: () => Navigator.pop(context, _StickerChoice.sendOnce),
            ),
            const Divider(),
            ListTile(
              leading: const DuoIcon(DuoIcons.add),
              title: const Text('New pack'),
              onTap: () => Navigator.pop(context, _StickerChoice.newPack),
            ),
            for (final pack in packs)
              if (pack.stickers.length < StickerPackRules.maxStickers) ...[
                const Divider(),
                ListTile(
                  leading: const DuoIcon(DuoIcons.sticker),
                  title: Text(pack.name),
                  subtitle: Text('${pack.stickers.length} stickers'),
                  onTap: () => Navigator.pop(context, pack),
                ),
              ],
          ],
        ),
      ),
    );
  }
}
