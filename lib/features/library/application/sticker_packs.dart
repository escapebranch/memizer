import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/id.dart';
import '../data/media_store.dart';
import '../domain/meme.dart';
import '../domain/sticker_pack.dart';
import 'library_providers.dart';
import 'sticker_pack_store.dart';

/// Thrown when saving one more pack than WhatsApp allows.
class TooManyPacksException implements Exception {
  const TooManyPacksException();
}

/// The user's sticker packs, and everything that can be done with them.
class StickerPacks extends AsyncNotifier<List<StickerPack>> {
  @override
  Future<List<StickerPack>> build() =>
      ref.watch(stickerPackStoreProvider).list();

  /// Saves [stickers] as a pack called [name].
  ///
  /// [existing] is the pack being changed, or null for a new one; a new one
  /// can be given a [base] to be found again by (a board's id). Returns the
  /// pack as saved, and what had to be left out of it.
  ///
  /// Throws [TooManyPacksException].
  Future<({StickerPack pack, StickerSaveReport report})> save({
    StickerPack? existing,
    String? base,
    required String name,
    required List<Sticker> stickers,
    void Function(int done)? onProgress,
  }) async {
    final store = ref.read(stickerPackStoreProvider);
    final media = ref.read(mediaStoreProvider);
    final memes = await ref.read(libraryRepositoryProvider).watchMemes().first;
    final vault = {for (final meme in memes) meme.id: meme};
    if (existing == null &&
        (await store.list()).length >= StickerPackRules.maxPacks) {
      throw const TooManyPacksException();
    }

    // Once animated, always animated: it never needs to go back, and
    // changing kind means adding the pack to WhatsApp afresh.
    var animated = existing?.animated ?? false;
    for (final sticker in stickers) {
      final meme = vault[sticker.source];
      animated = animated || (meme != null && await moves(meme, media));
    }

    String? pathOf(String? memeId) => switch (vault[memeId]) {
      final meme? => media.file(meme.fileName).path,
      null => null,
    };
    final id = StickerPack.idFor(
      existing?.base ?? base ?? newId(),
      animated: animated,
    );
    final report = await store.save(
      id: id,
      previous: existing?.id,
      name: name,
      animated: animated,
      stickers: [
        for (final sticker in stickers)
          (
            sticker: sticker,
            path: pathOf(sticker.source),
            soundPath: pathOf(sticker.soundSource),
          ),
      ],
      onProgress: onProgress,
    );

    final packs = await store.list();
    state = AsyncData(packs);
    return (pack: packs.firstWhere((pack) => pack.id == id), report: report);
  }

  Future<void> remove(StickerPack pack) async {
    final store = ref.read(stickerPackStoreProvider);
    await store.remove(pack.id);
    state = AsyncData(await store.list());
  }

  /// Sends [meme] to a chat as a single sticker, outside any pack.
  Future<WhatsAppAnswer> sendOnce(Meme meme) async {
    final media = ref.read(mediaStoreProvider);
    return ref
        .read(stickerPackStoreProvider)
        .sendOnce(
          media.file(meme.fileName).path,
          animated: await moves(meme, media),
        );
  }

  /// Whether [meme] is a moving picture: a video, a GIF, or an animated
  /// WebP (which is what stickers saved from WhatsApp are).
  static Future<bool> moves(Meme meme, MediaStore media) async {
    if (meme.type == MemeType.video) return true;
    final name = meme.fileName.toLowerCase();
    if (name.endsWith('.gif')) return true;
    return name.endsWith('.webp') && await media.isAnimatedWebp(meme.fileName);
  }
}

/// The user's sticker packs, by name; its notifier changes them.
final stickerPacksProvider =
    AsyncNotifierProvider<StickerPacks, List<StickerPack>>(StickerPacks.new);
