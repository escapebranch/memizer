import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memizer/features/library/application/library_providers.dart';
import 'package:memizer/features/library/application/sound_output.dart';
import 'package:memizer/features/library/application/sound_player.dart';
import 'package:memizer/features/library/data/media_store.dart';
import 'package:memizer/features/library/domain/meme.dart';

class FakeSoundOutput implements SoundOutput {
  final played = <String>[];
  var stops = 0;
  var failsToPlay = false;
  final _completions = StreamController<void>.broadcast();

  void finishPlaying() => _completions.add(null);

  @override
  Future<void> play(String filePath) async {
    if (failsToPlay) throw Exception('undecodable');
    played.add(filePath);
  }

  @override
  Future<void> stop() async => stops++;

  @override
  Stream<void> get onComplete => _completions.stream;

  @override
  Future<void> dispose() => _completions.close();
}

Meme sound(String id) => Meme(
  id: id,
  type: MemeType.audio,
  title: id,
  fileName: '$id.mp3',
  createdAt: DateTime(2026),
);

void main() {
  final media = MediaStore(Directory('/media'));

  late FakeSoundOutput output;
  late ProviderContainer container;

  setUp(() {
    output = FakeSoundOutput();
    container = ProviderContainer(
      overrides: [
        soundOutputProvider.overrideWithValue(output),
        mediaStoreProvider.overrideWithValue(media),
      ],
    );
    addTearDown(container.dispose);
  });

  SoundPlayer player() => container.read(soundPlayerProvider.notifier);
  String? playing() => container.read(soundPlayerProvider);

  test('toggling a sound plays its file', () async {
    await player().toggle(sound('a'));

    expect(playing(), 'a');
    expect(output.played, [media.file('a.mp3').path]);
  });

  test('toggling the playing sound stops it', () async {
    await player().toggle(sound('a'));
    await player().toggle(sound('a'));

    expect(playing(), isNull);
    expect(output.stops, 1);
  });

  test('toggling another sound switches to it', () async {
    await player().toggle(sound('a'));
    await player().toggle(sound('b'));

    expect(playing(), 'b');
    expect(output.played, [media.file('a.mp3').path, media.file('b.mp3').path]);
  });

  test('nothing is playing once the sound finishes', () async {
    await player().toggle(sound('a'));

    output.finishPlaying();
    await pumpEventQueue();

    expect(playing(), isNull);
  });

  test('a sound that cannot be played is not shown as playing', () async {
    output.failsToPlay = true;

    await player().toggle(sound('a'));

    expect(playing(), isNull);
  });
}
