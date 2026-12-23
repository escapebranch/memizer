import 'package:flutter/foundation.dart';

import 'meme.dart';

/// WhatsApp's limits on sticker packs. It refuses a pack outside them.
abstract final class StickerPackRules {
  static const minStickers = 3;
  static const maxStickers = 30;

  /// How many packs one app may offer.
  static const maxPacks = 10;

  static const maxNameLength = 128;
}

/// One sticker: a meme's picture, and optionally a sound to go with it.
@immutable
class Sticker {
  const Sticker({
    required this.source,
    this.path,
    this.emoji = defaultEmoji,
    this.text = '',
    this.soundSource,
  });

  factory Sticker.of(Meme meme) => Sticker(source: meme.id, text: meme.title);

  static const defaultEmoji = '😂';

  /// The meme it is made from. The sticker outlives it: a pack keeps its
  /// own converted copy. Packs from version 1.0.4 have a made-up value.
  final String source;

  /// The converted image, once the pack has been saved with it.
  final String? path;

  /// What WhatsApp files the sticker under in its sticker search.
  final String emoji;

  /// Read out by screen readers.
  final String text;

  /// The meme whose sound plays when the sticker is tapped, or null. Equal
  /// to [source] when a video keeps its own sound.
  final String? soundSource;

  /// [soundSource] takes a getter so it can be cleared.
  Sticker copyWith({String? emoji, ValueGetter<String?>? soundSource}) =>
      Sticker(
        source: source,
        path: path,
        emoji: emoji ?? this.emoji,
        text: text,
        soundSource: soundSource == null ? this.soundSource : soundSource(),
      );
}

/// A named set of stickers for WhatsApp.
@immutable
class StickerPack {
  const StickerPack({
    required this.id,
    required this.name,
    required this.animated,
    required this.stickers,
  });

  /// See [idFor].
  final String id;
  final String name;

  /// Whether its stickers move. WhatsApp allows no mixing, so in an
  /// animated pack even a plain picture is stored as an animation.
  final bool animated;

  final List<Sticker> stickers;

  /// Whether WhatsApp would take it. Until then it waits in Memizer.
  bool get isComplete => stickers.length >= StickerPackRules.minStickers;

  /// [id] without the part that [idFor] adds.
  String get base => id.endsWith(_animatedSuffix)
      ? id.substring(0, id.length - _animatedSuffix.length)
      : id;

  /// The id for a pack known as [base]. A pack that starts to move gets a
  /// new id, because WhatsApp fixes the kind of a pack when it is added.
  static String idFor(String base, {required bool animated}) =>
      animated ? '$base$_animatedSuffix' : base;

  static const _animatedSuffix = '-animated';
}

/// Whether [meme] can become a sticker: anything that can be seen can. A
/// sound can only accompany one.
bool canBeSticker(Meme meme) => meme.type != MemeType.audio;
