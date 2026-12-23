import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memizer/features/library/application/auto_import.dart';
import 'package:memizer/features/library/application/library_providers.dart';
import 'package:memizer/features/library/application/watched_folder_access.dart';
import 'package:memizer/features/library/data/json_auto_import_store.dart';
import 'package:memizer/features/library/domain/watched_folder.dart';
import 'package:path/path.dart' as p;

import '../../support/test_vault.dart';

/// Folders held in memory: file name to contents. A null content cannot be
/// read.
class FakeFolders extends NoWatchedFolderAccess {
  FakeFolders(this._temporary);

  final Directory _temporary;
  final contents = <String, String?>{};
  final deleted = <String>[];
  bool lost = false;

  @override
  Future<List<WatchedFile>> files(WatchedFolder folder) async {
    if (lost) throw const FolderLostException();
    return [
      for (final name in contents.keys) (key: name, name: name, location: name),
    ];
  }

  @override
  Future<String?> copy(WatchedFile file) async {
    final content = contents[file.key];
    if (content == null) return null;
    final copy = File(p.join(_temporary.path, file.name));
    await copy.writeAsString(content);
    return copy.path;
  }

  @override
  Future<void> delete(WatchedFolder folder, List<WatchedFile> files) async =>
      deleted.addAll([for (final file in files) file.key]);
}

void main() {
  const downloads = WatchedFolder(id: 'd', label: 'Download', isAlbum: true);
  late TestVault vault;
  late FakeFolders folders;
  late File saved;
  late ProviderContainer container;
  late AutoImport autoImport;

  ProviderContainer start() => ProviderContainer(
    overrides: [
      libraryRepositoryProvider.overrideWithValue(vault.repository),
      mediaStoreProvider.overrideWithValue(vault.media),
      videoThumbnailerProvider.overrideWithValue(FakeVideoThumbnailer()),
      watchedFolderAccessProvider.overrideWithValue(folders),
      autoImportStoreProvider.overrideWithValue(JsonAutoImportStore(saved)),
    ],
  );

  Future<List<String>> titles() async =>
      [for (final meme in await vault.repository.watchMemes().first) meme.title]
        ..sort();

  setUp(() async {
    vault = await TestVault.create();
    folders = FakeFolders(vault.root);
    saved = File(p.join(vault.root.path, 'auto_import.json'));
    container = start();
    autoImport = container.read(autoImportProvider.notifier);
  });
  tearDown(() async {
    container.dispose();
    await vault.dispose();
  });

  test('imports what arrives later, once, and nothing from before', () async {
    folders.contents['holiday.jpg'] = 'old photo';
    await autoImport.watch(downloads);
    expect((await autoImport.run()).imported, 0);

    folders.contents['funny cat.jpg'] = 'cat';
    folders.contents['invoice.pdf'] = 'not a meme';
    expect((await autoImport.run()).imported, 1);
    expect((await autoImport.run()).imported, 0);
    expect(await titles(), ['funny cat']);
    expect(
      File(p.join(vault.root.path, 'funny cat.jpg')).existsSync(),
      isFalse,
      reason: 'the temporary copy is gone',
    );
  });

  test('leaves out files the vault already has', () async {
    await autoImport.watch(downloads);
    folders.contents['a.jpg'] = 'same';
    folders.contents['copy of a.jpg'] = 'same';
    expect((await autoImport.run()).imported, 1);
    expect(vault.media.file('.').parent.listSync().whereType<File>().length, 1);
  });

  test('tries a file that could not be read again next time', () async {
    await autoImport.watch(downloads);
    folders.contents['slow.jpg'] = null;
    expect((await autoImport.run()).imported, 0);
    folders.contents['slow.jpg'] = 'arrived';
    expect((await autoImport.run()).imported, 1);
  });

  test('originals stay unless told otherwise', () async {
    await autoImport.watch(downloads);
    folders.contents['a.jpg'] = 'a';
    await autoImport.run();
    expect(folders.deleted, isEmpty);

    await autoImport.setRemoveOriginals(true);
    folders.contents['b.jpg'] = 'b';
    folders.contents['a again.jpg'] = 'a';
    await autoImport.run();
    expect(folders.deleted, ['b.jpg'], reason: 'only what was imported');
  });

  test('a folder that is gone is reported, not forgotten', () async {
    await autoImport.watch(downloads);
    folders.lost = true;
    final result = await autoImport.run();
    expect(result.lost.single.label, 'Download');
    expect(container.read(autoImportProvider).folders, hasLength(1));
  });

  test('remembers what it has seen after a restart', () async {
    await autoImport.watch(downloads);
    await autoImport.setRemoveOriginals(true);
    folders.contents['a.jpg'] = 'a';
    await autoImport.run();

    final restarted = start();
    addTearDown(restarted.dispose);
    expect(restarted.read(autoImportProvider).removeOriginals, isTrue);
    final again = await restarted.read(autoImportProvider.notifier).run();
    expect(again.imported, 0);
  });

  test('a damaged file turns it off rather than crashing', () async {
    await saved.writeAsString('{"folders": [{"id": 1}], "remove_originals"');
    expect(JsonAutoImportStore(saved).read().folders, isEmpty);
    await saved.writeAsString('{"folders": [3], "remove_originals": true}');
    expect(JsonAutoImportStore(saved).read().removeOriginals, isFalse);
  });

  test('stops watching when asked', () async {
    await autoImport.watch(downloads);
    await autoImport.unwatch(downloads);
    folders.contents['a.jpg'] = 'a';
    expect((await autoImport.run()).imported, 0);
  });
}
