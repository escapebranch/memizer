import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memizer/features/library/application/library_backup.dart';
import 'package:memizer/features/library/application/meme_library.dart';
import 'package:path/path.dart' as p;

import '../../support/test_vault.dart';

void main() {
  late TestVault source;
  late TestVault target;

  setUp(() async {
    source = await TestVault.create();
    target = await TestVault.create();
  });
  tearDown(() async {
    await source.dispose();
    await target.dispose();
  });

  LibraryBackup backupOf(TestVault vault) =>
      LibraryBackup(vault.repository, vault.media);

  MemeLibrary libraryOf(TestVault vault) =>
      MemeLibrary(vault.repository, vault.media, FakeVideoThumbnailer());

  /// Fills [source] with a filed, tagged video and an unfiled sound.
  Future<void> seedSource() async {
    final library = libraryOf(source);
    final board = await library.createBoard('Movies');
    final result = await library.importFiles([
      await source.sourceFile('clip.mp4', content: 'video-bytes'),
      await source.sourceFile('line.mp3', content: 'audio-bytes'),
    ]);
    await library.update(
      result.imported.first.copyWith(
        tags: ['villain'],
        boardId: () => board.id,
      ),
    );
  }

  /// Writes a zip with the given manifest and media entries.
  Future<String> writeZip(
    Object? manifest, {
    Map<String, String> media = const {},
  }) async {
    final path = p.join(source.root.path, 'crafted.zip');
    final encoder = ZipFileEncoder()..create(path);
    if (manifest != null) {
      encoder.addArchiveFile(
        ArchiveFile.string('manifest.json', jsonEncode(manifest)),
      );
    }
    for (final MapEntry(key: name, value: content) in media.entries) {
      encoder.addArchiveFile(ArchiveFile.string(name, content));
    }
    await encoder.close();
    return path;
  }

  test(
    'a backup restores memes, boards and media into an empty vault',
    () async {
      await seedSource();
      final zip = await backupOf(source).export(source.root);

      final added = await backupOf(target).restore(zip.path);

      expect(added, 2);
      final original = await source.repository.watchMemes().first;
      final restored = await target.repository.watchMemes().first;
      expect(restored, original);
      expect(
        await target.repository.watchBoards().first,
        await source.repository.watchBoards().first,
      );
      for (final meme in restored) {
        expect(
          await target.media.file(meme.fileName).readAsString(),
          await source.media.file(meme.fileName).readAsString(),
        );
      }
      final video = restored.firstWhere((meme) => meme.thumbnailName != null);
      expect(target.media.file(video.thumbnailName!).existsSync(), isTrue);
    },
  );

  test(
    'restoring the same backup twice adds nothing the second time',
    () async {
      await seedSource();
      final zip = await backupOf(source).export(source.root);

      await backupOf(target).restore(zip.path);
      final addedAgain = await backupOf(target).restore(zip.path);

      expect(addedAgain, 0);
      expect(await target.repository.watchMemes().first, hasLength(2));
    },
  );

  test('a backup does not carry where originals sat', () async {
    final file = await source.sourceFile('a.png');
    await libraryOf(
      source,
    ).importFiles([file], originals: {file: 'content://a'});
    final zip = await backupOf(source).export(source.root);

    await backupOf(target).restore(zip.path);

    final restored = await target.repository.watchMemes().first;
    expect(restored.single.originalLocation, isNull);
  });

  test('restoring keeps local edits to memes already in the vault', () async {
    await seedSource();
    final zip = await backupOf(source).export(source.root);
    await backupOf(target).restore(zip.path);
    final local = (await target.repository.watchMemes().first).first;
    await target.repository.saveMeme(local.copyWith(title: 'Edited here'));

    await backupOf(target).restore(zip.path);

    final memes = await target.repository.watchMemes().first;
    expect(memes.firstWhere((m) => m.id == local.id).title, 'Edited here');
  });

  test('exporting replaces the previous backup in the directory', () async {
    await seedSource();
    final stale = File(p.join(source.root.path, 'memizer-backup-old.zip'));
    await stale.writeAsString('stale');

    final zip = await backupOf(source).export(source.root);

    expect(stale.existsSync(), isFalse);
    expect(zip.existsSync(), isTrue);
  });

  group('rejects', () {
    test('a file that is not a zip', () async {
      final notZip = await source.sourceFile('backup.zip', content: 'nope');

      expect(
        () => backupOf(target).restore(notZip),
        throwsA(isA<BackupFormatException>()),
      );
    });

    test('a zip without a manifest', () async {
      final zip = await writeZip(null, media: {'media/a.png': 'x'});

      expect(
        () => backupOf(target).restore(zip),
        throwsA(isA<BackupFormatException>()),
      );
    });

    test('a manifest from an unknown version', () async {
      final zip = await writeZip({
        'version': 99,
        'memes': <Object?>[],
        'boards': <Object?>[],
      });

      expect(
        () => backupOf(target).restore(zip),
        throwsA(isA<BackupFormatException>()),
      );
    });
  });

  group('untrusted contents', () {
    Map<String, Object?> manifestWith(Map<String, Object?> meme) => {
      'version': 1,
      'memes': [meme],
      'boards': <Object?>[],
    };

    Map<String, Object?> memeJson({
      String fileName = 'a.png',
      String? boardId,
    }) => {
      'id': 'a',
      'type': 'image',
      'title': 'A',
      'file_name': fileName,
      'thumbnail_name': null,
      'tags': <String>[],
      'board_id': boardId,
      'created_at': 0,
    };

    test('a file name that escapes the media directory is skipped', () async {
      final zip = await writeZip(
        manifestWith(memeJson(fileName: '../escaped.png')),
        media: {'media/../escaped.png': 'x'},
      );

      final added = await backupOf(target).restore(zip);

      expect(added, 0);
      expect(
        File(p.join(target.root.path, 'escaped.png')).existsSync(),
        isFalse,
      );
    });

    test('a meme whose media is missing from the zip is skipped', () async {
      final zip = await writeZip(manifestWith(memeJson()));

      expect(await backupOf(target).restore(zip), 0);
    });

    test('a meme filed under an unknown board is restored unfiled', () async {
      final zip = await writeZip(
        manifestWith(memeJson(boardId: 'ghost')),
        media: {'media/a.png': 'x'},
      );

      expect(await backupOf(target).restore(zip), 1);
      final memes = await target.repository.watchMemes().first;
      expect(memes.single.boardId, isNull);
    });
  });
}
