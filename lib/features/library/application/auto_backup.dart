import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/application/settings_controller.dart';
import '../data/backup_folder_access.dart';
import '../domain/meme.dart';
import 'library_providers.dart';

/// What the automatic backup is doing right now.
@immutable
class BackupStatus {
  const BackupStatus({this.running = false, this.error});

  final bool running;

  /// Why the last attempt failed, worded for the user. Null after a success.
  final String? error;
}

/// Keeps one current backup of the vault in the folder the user chose.
///
/// Watches the vault and, a few seconds after it stops changing, writes a
/// fresh backup over the old one. Does nothing while no folder is chosen.
class AutoBackup extends Notifier<BackupStatus> {
  /// The single file kept in the backup folder.
  static const fileName = 'Memizer backup.zip';

  /// How long the vault must be quiet before a backup starts. An import of
  /// fifty files is fifty changes; this turns them into one backup.
  static const quietPeriod = Duration(seconds: 5);

  Timer? _pending;

  /// Set when the vault changes while a backup is being written, so one
  /// more runs straight after.
  bool _changedMeanwhile = false;

  @override
  BackupStatus build() {
    // `previous.hasValue` skips the first load, which is not a change.
    ref.listen(memesProvider, (previous, _) {
      if (previous?.hasValue ?? false) _schedule();
    });
    ref.listen(boardsProvider, (previous, _) {
      if (previous?.hasValue ?? false) _schedule();
    });
    ref.onDispose(() => _pending?.cancel());
    return const BackupStatus();
  }

  void _schedule() {
    if (ref.read(settingsProvider).backupFolder == null) return;
    _pending?.cancel();
    _pending = Timer(quietPeriod, run);
  }

  /// Writes a backup now. Safe to call at any time: without a folder it does
  /// nothing, and during a backup it queues exactly one more.
  Future<void> run() async {
    _pending?.cancel();
    if (state.running) {
      _changedMeanwhile = true;
      return;
    }

    state = const BackupStatus(running: true);
    try {
      do {
        _changedMeanwhile = false;
        final folder = ref.read(settingsProvider).backupFolder;
        if (folder == null) break;

        final takenAt = DateTime.now();
        final staging = await ref.read(temporaryDirectoryProvider.future);
        final file = await ref.read(libraryBackupProvider).export(staging);
        try {
          await ref
              .read(backupFolderAccessProvider)
              .write(folder, file, name: fileName);
        } finally {
          await _discard(file);
        }
        await ref.read(settingsProvider.notifier).recordBackup(takenAt);
      } while (_changedMeanwhile);
      state = const BackupStatus();
    } on BackupFolderLostException {
      state = const BackupStatus(
        error: 'Memizer can no longer reach this folder. Choose it again.',
      );
    } on Exception catch (error) {
      state = BackupStatus(error: 'The last backup failed. $error');
    }
  }

  /// The staged copy is as large as the vault; it must not linger.
  static Future<void> _discard(File file) async {
    try {
      await file.delete();
    } on FileSystemException {
      // Already gone.
    }
  }
}

/// Reading this starts the automatic backup; its state says how the last
/// one went.
final autoBackupProvider = NotifierProvider<AutoBackup, BackupStatus>(
  AutoBackup.new,
);

/// How many memes are in no backup: all of them without a backup folder or
/// before the first backup, otherwise those imported since the last one.
final unbackedCountProvider = Provider<int>((ref) {
  final memes = ref.watch(memesProvider).value ?? const <Meme>[];
  final settings = ref.watch(settingsProvider);
  final lastBackupAt = settings.lastBackupAt;
  if (settings.backupFolder == null || lastBackupAt == null) {
    return memes.length;
  }
  return memes.where((meme) => meme.createdAt.isAfter(lastBackupAt)).length;
});
