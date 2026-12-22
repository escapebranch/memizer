import 'meme.dart';

/// WhatsApp's limits on a sticker pack. It refuses a pack outside them.
abstract final class StickerPackRules {
  static const minStickers = 3;
  static const maxStickers = 30;
}

/// The memes among [memes] that can become stickers in a static pack, in
/// the order given, cut off at the most one pack holds.
///
/// Pictures only: a pack may not mix still and moving stickers, so GIFs
/// are left out along with videos and sounds.
List<Meme> stickerCandidates(Iterable<Meme> memes) => memes
    .where(
      (meme) =>
          meme.type == MemeType.image &&
          !meme.fileName.toLowerCase().endsWith('.gif'),
    )
    .take(StickerPackRules.maxStickers)
    .toList();
