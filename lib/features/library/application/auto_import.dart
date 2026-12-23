import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/meme.dart';
import '../domain/watched_folder.dart';
import 'library_providers.dart';
import 'watched_folder_access.dart';

/// What auto-import is set to do.
@immutable
class AutoImportSettings {
  const AutoImportSettings({
    this.folders = const [],
    this.removeOriginals = false,
  });

  final List<WatchedFolder> folders;

  /// Delete each file from its folder once it is in the vault. Off unless
  /// asked for: it happens without the user picking the files.
  final bool removeOriginals;

  AutoImportSettings copyWith({
    List<WatchedFolder>? folders,
    bool? removeOriginals,
  }) => AutoImportSettings(
    folders: folders ?? this.folders,
    removeOriginals: removeOriginals ?? this.removeOriginals,
  );
}

/// Where [AutoImportSettings] are kept between launches.
abstract interface class AutoImportStore {
  AutoImportSettings read();
  Future<void> write(AutoImportSettings settings);
}

/// What one round of auto-import did.
typedef AutoImportResult = ({
  int imported,

  /// Folders that could not be looked into.
  List<WatchedFolder> lost,
});

/// Brings new files in the folders the user chose into the vault.
///
/// It looks when told to, which is each time the app is opened or returned
/// to; nothing runs while the app is closed.
class AutoImport extends Notifier<AutoImportSettings> {
  Future<AutoImportResult>? _running;

  @override
  AutoImportSettings build() => ref.watch(autoImportStoreProvider).read();

  /// Starts watching [folder]. What it holds now is left alone.
  /// Throws [FolderLostException] when it cannot be looked into.
  Future<void> watch(WatchedFolder folder) async {
    final files = await ref.read(watchedFolderAccessProvider).files(folder);
    await _update(
      state.copyWith(
        folders: [
          for (final other in state.folders)
            if (other.id != folder.id) other,
          folder.copyWith(seen: {for (final file in files) file.key}),
        ],
      ),
    );
  }

  Future<void> unwatch(WatchedFolder folder) => _update(
    state.copyWith(
      folders: [
        for (final other in state.folders)
          if (other.id != folder.id) other,
      ],
    ),
  );

  Future<void> setRemoveOriginals(bool value) =>
      _update(state.copyWith(removeOriginals: value));

  /// Imports whatever is new. Asking again while it runs waits for the
  /// round already under way.
  Future<AutoImportResult> run() =>
      _running ??= _run().whenComplete(() => _running = null);

  Future<AutoImportResult> _run() async {
    var imported = 0;
    final lost = <WatchedFolder>[];
    for (final folder in state.folders) {
      try {
        imported += await _import(folder);
      } on FolderLostException {
        lost.add(folder);
      }
    }
    return (imported: imported, lost: lost);
  }

  Future<int> _import(WatchedFolder folder) async {
    final access = ref.read(watchedFolderAccessProvider);
    final library = ref.read(memeLibraryProvider);
    final handled = <String>{};
    final safe = <WatchedFile>[];

    try {
      for (final file in await access.files(folder)) {
        if (folder.seen.contains(file.key)) continue;
        if (MemeType.fromPath(file.name) == null) {
          handled.add(file.key);
          continue;
        }
        // One that cannot be read now, say half downloaded, is tried again
        // next time.
        final copy = await access.copy(file);
        if (copy == null) continue;
        try {
          final result = await library.importFiles([
            copy,
          ], skipDuplicates: true);
          if (result.imported.isNotEmpty) safe.add(file);
          handled.add(file.key);
        } finally {
          await File(copy).delete();
        }
      }
    } finally {
      if (handled.isNotEmpty) await _markSeen(folder, handled);
    }

    // Only files whose copy is confirmed in the vault.
    if (safe.isNotEmpty && state.removeOriginals) {
      await access.delete(folder, safe);
    }
    return safe.length;
  }

  Future<void> _markSeen(WatchedFolder folder, Set<String> keys) => _update(
    // Built on the state as it is now: the user may have changed it while
    // files were being copied.
    state.copyWith(
      folders: [
        for (final other in state.folders)
          other.id == folder.id
              ? other.copyWith(seen: {...other.seen, ...keys})
              : other,
      ],
    ),
  );

  Future<void> _update(AutoImportSettings settings) {
    state = settings;
    return ref.read(autoImportStoreProvider).write(settings);
  }
}

/// What auto-import is set to do; its notifier changes that and runs it.
final autoImportProvider = NotifierProvider<AutoImport, AutoImportSettings>(
  AutoImport.new,
);
