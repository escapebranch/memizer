import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:memizer/features/library/application/meme_library.dart';
import 'package:memizer/features/library/data/media_store.dart';
import 'package:memizer/features/library/domain/meme.dart';

import '../../support/test_vault.dart';

void main() {
  late TestVault vault;

  setUp(() async => vault = await TestVault.create());
  tearDown(() => vault.dispose());

  MemeLibrary library({bool thumbnails = true}) => MemeLibrary(
    vault.repository,
    vault.media,
    FakeVideoThumbnailer(succeeds: thumbnails),
  );

  test('importing copies the file in and leaves the source alone', () async {
    final source = await vault.sourceFile('Surprised_Pikachu.PNG');

    final result = await library().importFiles([source]);

    final meme = result.imported.single;
    expect(meme.type, MemeType.image);
    expect(meme.title, 'Surprised Pikachu');
    expect(meme.fileName, '${meme.id}.png');
    expect(await vault.media.file(meme.fileName).readAsString(), 'data');
    expect(File(source).existsSync(), isTrue);
    final stored = await vault.repository.watchMemes().first;
    expect(stored.single.id, meme.id);
  });

  test('unsupported files are skipped and counted', () async {
    final result = await library().importFiles([
      await vault.sourceFile('line.mp3'),
      await vault.sourceFile('notes.pdf'),
    ]);

    expect(result.imported.single.type, MemeType.audio);
    expect(result.skipped, 1);
  });

  test('imports can be filed straight under a board', () async {
    final lib = library();
    final board = await lib.createBoard('Cats');

    final result = await lib.importFiles([
      await vault.sourceFile('cat.gif'),
    ], boardId: board.id);

    expect(result.imported.single.boardIds, [board.id]);
  });

  test('videos get a thumbnail when one can be made', () async {
    final result = await library().importFiles([
      await vault.sourceFile('clip.mp4'),
    ]);

    final thumbnail = result.imported.single.thumbnailName;
    expect(thumbnail, isNotNull);
    expect(vault.media.file(thumbnail!).existsSync(), isTrue);
  });

  test('a video without a thumbnail is still imported', () async {
    final result = await library(thumbnails: false)
        .importFiles([await vault.sourceFile('clip.mp4')]);

    expect(result.imported.single.thumbnailName, isNull);
  });

  test('importing the same bytes again is counted as a duplicate', () async {
    final lib = library();
    await lib.importFiles([await vault.sourceFile('a.png', content: 'same')]);

    final result = await lib.importFiles([
      await vault.sourceFile('b.png', content: 'same'),
      await vault.sourceFile('c.png', content: 'different'),
    ]);

    expect(result.imported, hasLength(2));
    expect(result.duplicates, 1);
    final memes = await vault.repository.watchMemes().first;
    expect(memes.map((m) => m.contentHash).toSet(), hasLength(2));
  });

  test('two identical files in one import count as one duplicate', () async {
    final result = await library().importFiles([
      await vault.sourceFile('a.png', content: 'same'),
      await vault.sourceFile('b.png', content: 'same'),
    ]);

    expect(result.duplicates, 1);
  });

  test(
    'indexContent hashes memes that have none, keeping their edits',
    () async {
      final lib = library();
      final imported = (await lib.importFiles([
        await vault.sourceFile('a.png'),
      ])).imported.single;
      // As a meme imported before hashing existed would look, later edited.
      await vault.repository.saveMeme(
        Meme(
          id: imported.id,
          type: imported.type,
          title: 'Edited',
          fileName: imported.fileName,
          createdAt: imported.createdAt,
        ),
      );

      await lib.indexContent();

      final stored = (await vault.repository.watchMemes().first).single;
      expect(stored.contentHash, imported.contentHash);
      expect(stored.title, 'Edited');
    },
  );

  test('storage is measured per type, thumbnails included', () async {
    final lib = library();
    await lib.importFiles([
      await vault.sourceFile('a.png', content: '12345'),
      await vault.sourceFile('b.gif', content: '123'),
      await vault.sourceFile('c.mp4', content: '1234567'),
    ]);

    final usage = await lib.measureStorage(
      await vault.repository.watchMemes().first,
    );

    expect(usage.bytesOf(MemeType.image), 8);
    expect(usage.countOf(MemeType.image), 2);
    // 7 bytes of video plus the fake 9-byte thumbnail.
    expect(usage.bytesOf(MemeType.video), 7 + 'thumbnail'.length);
    expect(usage.bytesOf(MemeType.audio), 0);
    expect(usage.totalBytes, 8 + 16);
    expect(usage.totalCount, 3);
  });

  test('deleting removes the record, the media and the thumbnail', () async {
    final lib = library();
    final meme = (await lib.importFiles([await vault.sourceFile('clip.mp4')]))
        .imported
        .single;

    await lib.delete(meme);

    expect(await vault.repository.watchMemes().first, isEmpty);
    expect(vault.media.file(meme.fileName).existsSync(), isFalse);
    expect(vault.media.file(meme.thumbnailName!).existsSync(), isFalse);
  });

  test('MediaStore.isSafeName rejects anything but a bare file name', () {
    expect(MediaStore.isSafeName('abc.png'), isTrue);
    expect(MediaStore.isSafeName('../abc.png'), isFalse);
    expect(MediaStore.isSafeName('/etc/passwd'), isFalse);
    expect(MediaStore.isSafeName('a/b.png'), isFalse);
    expect(MediaStore.isSafeName('..'), isFalse);
    expect(MediaStore.isSafeName(''), isFalse);
  });

  group('originals', () {
    test('an import records where each original sits', () async {
      final tracked = await vault.sourceFile('a.png', content: 'a');
      final untracked = await vault.sourceFile('b.png', content: 'b');

      final result = await library().importFiles(
        [tracked, untracked],
        originals: {tracked: 'content://a'},
      );

      expect(result.imported[0].originalLocation, 'content://a');
      expect(result.imported[1].originalLocation, isNull);
      final stored = await vault.repository.watchMemes().first;
      expect(stored.map((meme) => meme.originalLocation).nonNulls, [
        'content://a',
      ]);
    });

    test('removing deletes the originals and forgets them; refused ones '
        'stay on record', () async {
      final originals = FakeOriginalsAccess(refuses: {'content://b'});
      final memes = MemeLibrary(
        vault.repository,
        vault.media,
        FakeVideoThumbnailer(),
        originals: originals,
      );
      final a = await vault.sourceFile('a.png', content: 'a');
      final b = await vault.sourceFile('b.png', content: 'b');
      final imported = (await memes.importFiles(
        [a, b],
        originals: {a: 'content://a', b: 'content://b'},
      )).imported;

      final removed = await memes.removeOriginals(imported);

      expect(removed, 1);
      expect(originals.deleted, ['content://a']);
      final stored = await vault.repository.watchMemes().first;
      expect(stored.map((meme) => meme.originalLocation).nonNulls, [
        'content://b',
      ]);
      // The vault's own copies are untouched either way.
      for (final meme in stored) {
        expect(vault.media.file(meme.fileName).existsSync(), isTrue);
      }
    });

    test('keeping forgets the original without deleting it', () async {
      final originals = FakeOriginalsAccess();
      final memes = MemeLibrary(
        vault.repository,
        vault.media,
        FakeVideoThumbnailer(),
        originals: originals,
      );
      final a = await vault.sourceFile('a.png');
      final imported = (await memes.importFiles(
        [a],
        originals: {a: 'content://a'},
      )).imported;

      await memes.keepOriginals(imported);

      expect(originals.deleted, isEmpty);
      expect(originals.released, ['content://a']);
      final stored = await vault.repository.watchMemes().first;
      expect(stored.single.originalLocation, isNull);
    });

    test('clearing an original does not undo an edit made meanwhile', () async {
      final a = await vault.sourceFile('a.png');
      final meme = (await library().importFiles(
        [a],
        originals: {a: 'content://a'},
      )).imported.single;
      await library().update(meme.copyWith(title: 'Edited'));

      await vault.repository.setOriginalLocation(meme.id, null);

      final stored = (await vault.repository.watchMemes().first).single;
      expect(stored.title, 'Edited');
      expect(stored.originalLocation, isNull);
    });

    test('deleting a meme gives up its original without deleting it', () async {
      final originals = FakeOriginalsAccess();
      final memes = MemeLibrary(
        vault.repository,
        vault.media,
        FakeVideoThumbnailer(),
        originals: originals,
      );
      final a = await vault.sourceFile('a.png');
      final meme = (await memes.importFiles(
        [a],
        originals: {a: 'content://a'},
      )).imported.single;

      await memes.delete(meme);

      expect(originals.deleted, isEmpty);
      expect(originals.released, ['content://a']);
    });
  });

  group('boards', () {
    test('a meme can be linked to several boards, and unlinked', () async {
      final memes = library();
      final cats = await memes.createBoard('Cats');
      final dogs = await memes.createBoard('Dogs');
      final imported = (await memes.importFiles([
        await vault.sourceFile('a.png'),
      ])).imported;

      await memes.addToBoard(imported, cats);
      var stored = await vault.repository.watchMemes().first;
      await memes.addToBoard(stored, dogs);
      // Adding twice changes nothing.
      stored = await vault.repository.watchMemes().first;
      await memes.addToBoard(stored, dogs);

      stored = await vault.repository.watchMemes().first;
      expect(stored.single.boardIds, [cats.id, dogs.id]);

      await memes.removeFromBoard(stored, cats);
      stored = await vault.repository.watchMemes().first;
      expect(stored.single.boardIds, [dogs.id]);
      // Unlinking never touches the meme's file.
      expect(vault.media.file(stored.single.fileName).existsSync(), isTrue);
    });
  });

  group('moving out', () {
    test('a meme leaves the vault only after it was saved elsewhere', () async {
      final memes = library();
      final imported = (await memes.importFiles([
        await vault.sourceFile('a.png', content: 'a'),
        await vault.sourceFile('b.png', content: 'b'),
      ])).imported;
      final saved = <String>[];

      final moved = await memes.moveOut(imported, (meme, file) async {
        if (meme.id == imported[1].id) throw const FileSystemException('full');
        saved.add(await file.readAsString());
      });

      expect(saved, ['a']);
      expect(moved.map((meme) => meme.id), [imported[0].id]);
      final stored = await vault.repository.watchMemes().first;
      expect(stored.single.id, imported[1].id);
      expect(vault.media.file(imported[0].fileName).existsSync(), isFalse);
      expect(vault.media.file(imported[1].fileName).existsSync(), isTrue);
    });
  });
}
