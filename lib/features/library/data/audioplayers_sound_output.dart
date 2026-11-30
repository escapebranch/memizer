import 'package:audioplayers/audioplayers.dart';

import '../application/sound_output.dart';

/// [SoundOutput] backed by one `audioplayers` player.
class AudioplayersSoundOutput implements SoundOutput {
  final _player = AudioPlayer();

  @override
  Future<void> play(String filePath) =>
      _player.play(DeviceFileSource(filePath));

  @override
  Future<void> stop() => _player.stop();

  @override
  Stream<void> get onComplete => _player.onPlayerComplete;

  @override
  Future<void> dispose() => _player.dispose();
}
