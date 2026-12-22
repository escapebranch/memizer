import '../data/media_store.dart';
import '../domain/board.dart';
import '../domain/meme.dart';
import '../domain/sticker_pack.dart';
import 'sticker_exporter.dart';

/// How sending a board to WhatsApp as stickers ended.
enum BoardStickersOutcome {
  /// The pack is in WhatsApp.
  added,

  /// The user backed out; the pack was made but not added.
  cancelled,

  /// The board has fewer usable pictures than a pack needs.
  tooFewPictures,

  /// WhatsApp is not installed.
  whatsAppMissing,
}

/// Turns a board into a WhatsApp sticker pack: one pack per board, named
/// after it, holding the board's pictures.
class BoardStickers {
  BoardStickers(this._exporter, this._media);

  final StickerExporter _exporter;
  final MediaStore _media;

  /// Whether sticker packs can be made on this platform.
  bool get supported => _exporter.supported;

  /// Makes a pack from the pictures among [memes] — the memes on [board] —
  /// and offers it to WhatsApp. Sending a board again replaces its pack,
  /// which updates it in WhatsApp.
  ///
  /// Throws [StickerPackException] when the pack cannot be made or WhatsApp
  /// rejects it.
  Future<BoardStickersOutcome> send(Board board, List<Meme> memes) async {
    final pictures = stickerCandidates(memes);
    if (pictures.length < StickerPackRules.minStickers) {
      return BoardStickersOutcome.tooFewPictures;
    }

    final made = await _exporter.build(
      id: board.id,
      name: board.name,
      stickers: [
        for (final meme in pictures)
          (path: _media.file(meme.fileName).path, description: meme.title),
      ],
    );
    // Some pictures may not have survived the conversion; too few left is
    // the same to the user as too few to begin with.
    if (made < StickerPackRules.minStickers) {
      await _exporter.remove(board.id);
      return BoardStickersOutcome.tooFewPictures;
    }

    return switch (await _exporter.addToWhatsApp(
      id: board.id,
      name: board.name,
    )) {
      StickerAddResult.added => BoardStickersOutcome.added,
      StickerAddResult.cancelled => BoardStickersOutcome.cancelled,
      StickerAddResult.whatsAppMissing => BoardStickersOutcome.whatsAppMissing,
    };
  }

  /// Whether [board] has been made into a pack.
  Future<bool> hasPack(Board board) => _exporter.exists(board.id);

  /// Deletes [board]'s pack, if it has one. Call when the board is deleted.
  Future<void> remove(Board board) => _exporter.remove(board.id);
}
