import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memizer/features/library/application/library_providers.dart';
import 'package:memizer/features/library/application/sticker_packs.dart';
import 'package:memizer/features/library/domain/meme.dart';
import 'package:memizer/features/library/domain/sticker_pack.dart';

import '../../support/fake_sticker_pack_store.dart';
import '../../support/test_vault.dart';

void main() {
  late TestVault vault;
  late FakeStickerPackStore store;
  late ProviderContainer container;
  late StickerPacks packs;

  Meme meme(String fileName, [MemeType type = MemeType.image]) => Meme(
    id: fileName,
    type: type,
    title: 'Title of $fileName',
    fileName: fileName,
    createdAt: DateTime(2026),
  );
  final a = meme('a.jpg');
  final b = meme('b.png');
  final gif = meme('moving.GIF');
  final video = meme('clip.mp4', MemeType.video);
  final sound = meme('bruh.mp3', MemeType.audio);

  setUp(() async {
    vault = await TestVault.create();
    await vault.repository.saveMemes([a, b, gif, video, sound]);
    store = FakeStickerPackStore();
    container = ProviderContainer(
      overrides: [
        libraryRepositoryProvider.overrideWithValue(vault.repository),
        mediaStoreProvider.overrideWithValue(vault.media),
        stickerPackStoreProvider.overrideWithValue(store),
      ],
    );
    packs = container.read(stickerPacksProvider.notifier);
    await container.read(stickerPacksProvider.future);
  });
  tearDown(() async {
    container.dispose();
    await vault.dispose();
  });

  test('pictures make a still pack, under the name given', () async {
    final (:pack, report: _) = await packs.save(
      name: 'Work',
      stickers: [Sticker.of(a), Sticker.of(b)],
    );
    expect(pack.name, 'Work');
    expect(pack.animated, isFalse);
    expect(pack.isComplete, isFalse, reason: 'WhatsApp wants three');
    expect(store.lastSaved.first.path, vault.media.file('a.jpg').path);
    expect(container.read(stickerPacksProvider).value, [pack]);
  });

  test('one moving meme makes the whole pack animated', () async {
    for (final moving in [gif, video]) {
      final (:pack, report: _) = await packs.save(
        name: 'Mixed',
        stickers: [Sticker.of(a), Sticker.of(moving)],
      );
      expect(pack.animated, isTrue);
    }
  });

  test('a pack that starts to move replaces its still self', () async {
    final still = await packs.save(
      base: 'board',
      name: 'P',
      stickers: [Sticker.of(a)],
    );
    final moving = await packs.save(
      existing: still.pack,
      name: 'P',
      stickers: [...still.pack.stickers, Sticker.of(gif)],
    );
    expect(moving.pack.id, isNot(still.pack.id));
    expect(moving.pack.base, 'board', reason: 'the board still finds it');
    expect(store.packs, hasLength(1));

    // Taking the moving one out again leaves the kind, and the id, alone.
    final after = await packs.save(
      existing: moving.pack,
      name: 'P',
      stickers: [Sticker.of(a)],
    );
    expect(after.pack.id, moving.pack.id);
  });

  test('a sound comes from the vault, or from the video itself', () async {
    await packs.save(
      name: 'Loud',
      stickers: [
        Sticker.of(a).copyWith(soundSource: () => sound.id),
        Sticker.of(video).copyWith(soundSource: () => video.id),
        Sticker.of(b),
      ],
    );
    expect(store.lastSaved.map((source) => source.soundPath), [
      vault.media.file('bruh.mp3').path,
      vault.media.file('clip.mp4').path,
      null,
    ]);
  });

  test('a meme gone from the vault is left to the pack\'s own copy', () async {
    await packs.save(
      name: 'P',
      stickers: [const Sticker(source: 'gone')],
    );
    expect(store.lastSaved.single.path, isNull);
  });

  test('stops at the ten packs WhatsApp allows, but still edits', () async {
    late StickerPack last;
    for (var i = 0; i < StickerPackRules.maxPacks; i++) {
      last = (await packs.save(name: '$i', stickers: [Sticker.of(a)])).pack;
    }
    await expectLater(
      packs.save(name: 'One more', stickers: [Sticker.of(a)]),
      throwsA(isA<TooManyPacksException>()),
    );
    await packs.save(existing: last, name: 'Renamed', stickers: last.stickers);
    expect(store.packs[last.id]!.name, 'Renamed');
  });

  test('knows an animated WebP from a still one', () async {
    Future<void> webp(String name, int flags) =>
        vault.media.file(name).writeAsBytes([
          ...'RIFF----WEBPVP8X'.codeUnits,
          10, 0, 0, 0, flags, 0, 0, 0, 0, 0, 0, //
        ]);
    await webp('moving.webp', 0x12);
    await webp('still.webp', 0x10);
    expect(await StickerPacks.moves(meme('moving.webp'), vault.media), isTrue);
    expect(await StickerPacks.moves(meme('still.webp'), vault.media), isFalse);
    expect(await StickerPacks.moves(meme('none.webp'), vault.media), isFalse);
  });

  test('a single sticker is sent as what it is', () async {
    await packs.sendOnce(gif);
    await packs.sendOnce(a);
    expect(store.sentOnce.map((sent) => sent.animated), [true, false]);
  });
}
