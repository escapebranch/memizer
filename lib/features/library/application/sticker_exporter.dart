/// A picture to make a sticker from.
typedef StickerSource = ({String path, String description});

/// What became of asking WhatsApp to add a pack.
enum StickerAddResult {
  /// The user confirmed; the pack is in WhatsApp.
  added,

  /// The user backed out of WhatsApp's confirmation.
  cancelled,

  /// WhatsApp is not installed.
  whatsAppMissing,
}

/// Why a pack could not be made or added.
enum StickerFailure {
  /// WhatsApp lets one app offer ten packs, and ten exist already.
  tooManyPacks,

  /// WhatsApp looked at the pack and turned it down.
  rejected,

  /// Anything else: the pictures could not be read or written.
  failed,
}

class StickerPackException implements Exception {
  const StickerPackException(this.failure, [this.detail]);

  final StickerFailure failure;

  /// WhatsApp's own words, when it gave a reason. For logs, not for users.
  final String? detail;

  @override
  String toString() => 'StickerPackException(${failure.name}, $detail)';
}

/// Makes sticker packs a messaging app can read, and offers them to it.
///
/// A pack is known by an [id] of the caller's choosing; making a pack with
/// an id that exists replaces it, which is how a pack is updated.
abstract interface class StickerExporter {
  /// Whether this platform can export stickers at all.
  bool get supported;

  /// Makes the pack from [stickers] and returns how many of them made it:
  /// a picture that cannot be read, or cannot be made small enough, is left
  /// out. Throws [StickerPackException].
  Future<int> build({
    required String id,
    required String name,
    required List<StickerSource> stickers,
  });

  /// Asks WhatsApp to add the pack; WhatsApp asks the user to confirm.
  /// Throws [StickerPackException] when WhatsApp rejects the pack.
  Future<StickerAddResult> addToWhatsApp({
    required String id,
    required String name,
  });

  /// Whether a pack with [id] has been made and not removed.
  Future<bool> exists(String id);

  /// Deletes the pack. WhatsApp drops it from its sticker tray in turn.
  Future<void> remove(String id);
}

/// For platforms, and tests, that cannot export stickers.
class NoStickerExporter implements StickerExporter {
  const NoStickerExporter();

  @override
  bool get supported => false;

  @override
  Future<int> build({
    required String id,
    required String name,
    required List<StickerSource> stickers,
  }) async => 0;

  @override
  Future<StickerAddResult> addToWhatsApp({
    required String id,
    required String name,
  }) async => StickerAddResult.whatsAppMissing;

  @override
  Future<bool> exists(String id) async => false;

  @override
  Future<void> remove(String id) async {}
}
