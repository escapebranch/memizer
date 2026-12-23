import '../domain/sticker_pack.dart';

/// A sticker to put in a pack, with the files to make it from. A path is
/// null when the meme is gone from the vault; the store then keeps what it
/// already has.
typedef StickerSource = ({Sticker sticker, String? path, String? soundPath});

/// What a save could not convert, by [Sticker.source].
typedef StickerSaveReport = ({List<String> failed, List<String> soundless});

/// What became of handing something to WhatsApp.
enum WhatsAppAnswer {
  done,

  /// The user backed out of WhatsApp's screen.
  cancelled,

  /// WhatsApp is not installed.
  missing,

  /// WhatsApp looked at the pack and turned it down.
  rejected,

  /// The media could not be converted.
  unreadable,
}

/// Keeps the user's sticker packs where WhatsApp can read them.
abstract interface class StickerPackStore {
  /// Whether this platform can make sticker packs at all.
  bool get supported;

  /// Every pack, by name.
  Future<List<StickerPack>> list();

  /// Makes the pack [id], replacing [previous] (which may have the same
  /// id). Stickers already converted there are not converted again.
  /// [onProgress] is told how many stickers are done.
  Future<StickerSaveReport> save({
    required String id,
    required String? previous,
    required String name,
    required bool animated,
    required List<StickerSource> stickers,
    void Function(int done)? onProgress,
  });

  /// Deletes the pack. WhatsApp drops it in turn.
  Future<void> remove(String id);

  /// Asks WhatsApp to add a saved pack; WhatsApp asks the user to confirm.
  Future<WhatsAppAnswer> addToWhatsApp(StickerPack pack);

  /// Opens WhatsApp's "send to" screen with one sticker made from [path].
  Future<WhatsAppAnswer> sendOnce(String path, {required bool animated});
}

/// For platforms, and tests, without sticker packs.
class NoStickerPackStore implements StickerPackStore {
  const NoStickerPackStore();

  @override
  bool get supported => false;

  @override
  Future<List<StickerPack>> list() async => const [];

  @override
  Future<StickerSaveReport> save({
    required String id,
    required String? previous,
    required String name,
    required bool animated,
    required List<StickerSource> stickers,
    void Function(int done)? onProgress,
  }) async => throw UnsupportedError('No sticker packs here');

  @override
  Future<void> remove(String id) async {}

  @override
  Future<WhatsAppAnswer> addToWhatsApp(StickerPack pack) async => .missing;

  @override
  Future<WhatsAppAnswer> sendOnce(
    String path, {
    required bool animated,
  }) async => .missing;
}
