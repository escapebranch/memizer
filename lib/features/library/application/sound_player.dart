import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/meme.dart';
import 'library_providers.dart';

/// Plays sound memes one at a time. The state is the id of the meme that is
/// playing, or null when silent.
///
/// Shared by the soundboard and the meme detail page, so a sound started in
/// one shows as playing in the other.
class SoundPlayer extends Notifier<String?> {
  @override
  String? build() {
    final finished = ref.watch(soundOutputProvider).onComplete.listen((_) {
      state = null;
    });
    ref.onDispose(finished.cancel);
    return null;
  }

  /// Plays [meme] from the start, or stops it if it is the one playing.
  Future<void> toggle(Meme meme) async {
    if (state == meme.id) return stop();

    state = meme.id;
    final file = ref.read(mediaStoreProvider).file(meme.fileName);
    try {
      await ref.read(soundOutputProvider).play(file.path);
    } on Exception {
      // The platform could not decode the file. Nothing is playing, so the
      // UI should not claim otherwise.
      if (state == meme.id) state = null;
    }
  }

  /// Silences whatever is playing.
  Future<void> stop() async {
    state = null;
    await ref.read(soundOutputProvider).stop();
  }
}

/// The id of the sound that is playing, or null.
final soundPlayerProvider = NotifierProvider<SoundPlayer, String?>(
  SoundPlayer.new,
);
