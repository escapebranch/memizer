/// A single audio channel: playing a new file replaces whatever is playing.
abstract interface class SoundOutput {
  Future<void> play(String filePath);

  Future<void> stop();

  /// Fires when a sound plays through to its end. Not fired by [stop], nor
  /// when [play] replaces a sound that is still playing.
  Stream<void> get onComplete;

  Future<void> dispose();
}
