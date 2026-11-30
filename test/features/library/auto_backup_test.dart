import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memizer/features/library/application/auto_backup.dart';
import 'package:memizer/features/library/application/library_backup.dart';
import 'package:memizer/features/library/application/library_providers.dart';
import 'package:memizer/features/library/data/backup_folder_access.dart';
import 'package:memizer/features/settings/application/settings_controller.dart';
import 'package:memizer/features/settings/domain/app_settings.dart';
import 'package:path/path.dart' as p;

import '../../support/in_memory_settings_store.dart';
import '../../support/test_vault.dart';

/// Stands in for the user's folder with a plain directory on disk.
class FakeBackupFolderAccess implements BackupFolderAccess {
  FakeBackupFolderAccess(this.directory);

  final Directory directory;
  var lost = false;

  @override
  Future<BackupFolder?> pick() async => null;

  @override
  Future<void> write(
    BackupFolder folder,
    File file, {
    required String name,
  }) async {
    if (lost) throw const BackupFolderLostException();
    await file.copy(p.join(directory.path, name));
  }
}

void main() {
  const folder = BackupFolder(id: 'folder-id', label: 'Documents/Memes');

  late TestVault vault;
  late FakeBackupFolderAccess access;
  late InMemorySettingsStore settings;
  late ProviderContainer container;

  setUp(() async {
    vault = await TestVault.create();
    access = FakeBackupFolderAccess(
      await Directory(p.join(vault.root.path, 'user_folder')).create(),
    );
    settings = InMemorySettingsStore();
    final staging = await Directory(p.join(vault.root.path, 'tmp')).create();
    container = ProviderContainer(
      overrides: [
        libraryRepositoryProvider.overrideWithValue(vault.repository),
        mediaStoreProvider.overrideWithValue(vault.media),
        videoThumbnailerProvider.overrideWithValue(FakeVideoThumbnailer()),
        settingsStoreProvider.overrideWithValue(settings),
        backupFolderAccessProvider.overrideWithValue(access),
        temporaryDirectoryProvider.overrideWith((ref) => staging),
      ],
    );
    // As the Vault screen does in the app: a provider nobody listens to is
    // paused and would never deliver the vault's contents.
    container.listen(memesProvider, (_, _) {});
    container.listen(unbackedCountProvider, (_, _) {});
    await container.read(memesProvider.future);
  });
  tearDown(() async {
    container.dispose();
    await vault.dispose();
  });

  File backupFile() => File(p.join(access.directory.path, AutoBackup.fileName));

  Future<void> importOne(String name) async {
    await container.read(memeLibraryProvider).importFiles([
      await vault.sourceFile(name, content: name),
    ]);
    // Let the vault's change reach the providers that watch it.
    await pumpEventQueue();
  }

  test('without a backup folder, nothing is written', () async {
    await importOne('a.png');

    await container.read(autoBackupProvider.notifier).run();

    expect(access.directory.listSync(), isEmpty);
    expect(settings.settings.lastBackupAt, isNull);
  });

  test('with a folder, a restorable backup is written and timed', () async {
    await importOne('a.png');
    await container.read(settingsProvider.notifier).setBackupFolder(folder);

    await container.read(autoBackupProvider.notifier).run();

    expect(container.read(autoBackupProvider).error, isNull);
    expect(settings.settings.lastBackupAt, isNotNull);

    final fresh = await TestVault.create();
    addTearDown(fresh.dispose);
    final restored = await LibraryBackup(
      fresh.repository,
      fresh.media,
    ).restore(backupFile().path);
    expect(restored, 1);
  });

  test('the staged copy is removed once the backup is written', () async {
    await importOne('a.png');
    await container.read(settingsProvider.notifier).setBackupFolder(folder);

    await container.read(autoBackupProvider.notifier).run();

    final staging = await container.read(temporaryDirectoryProvider.future);
    expect(staging.listSync(), isEmpty);
  });

  test('a folder that has gone missing is reported, not recorded', () async {
    await container.read(settingsProvider.notifier).setBackupFolder(folder);
    access.lost = true;

    await container.read(autoBackupProvider.notifier).run();

    expect(
      container.read(autoBackupProvider).error,
      contains('Choose it again'),
    );
    expect(container.read(autoBackupProvider).running, isFalse);
    expect(settings.settings.lastBackupAt, isNull);
  });

  group('unbackedCount', () {
    test('counts every meme until a folder is chosen and backed up', () async {
      await importOne('a.png');
      await importOne('b.png');
      expect(container.read(unbackedCountProvider), 2);

      await container.read(settingsProvider.notifier).setBackupFolder(folder);
      expect(container.read(unbackedCountProvider), 2);

      await container.read(autoBackupProvider.notifier).run();
      expect(container.read(unbackedCountProvider), 0);
    });

    test('counts only memes imported since the last backup', () async {
      await importOne('a.png');
      await container.read(settingsProvider.notifier).setBackupFolder(folder);
      await container.read(autoBackupProvider.notifier).run();

      await importOne('b.png');

      expect(container.read(unbackedCountProvider), 1);
    });

    test('turning backups off makes every meme unbacked again', () async {
      await importOne('a.png');
      await container.read(settingsProvider.notifier).setBackupFolder(folder);
      await container.read(autoBackupProvider.notifier).run();

      await container.read(settingsProvider.notifier).setBackupFolder(null);

      expect(container.read(unbackedCountProvider), 1);
      expect(settings.settings.lastBackupAt, isNull);
    });
  });
}
