import 'dart:io';

import 'package:flutter/services.dart';

import '../../settings/domain/app_settings.dart';

/// Thrown when the chosen backup folder can no longer be reached: it was
/// deleted or moved, or the system withdrew the app's access to it.
class BackupFolderLostException implements Exception {
  const BackupFolderLostException();
}

/// Reaches a folder outside the app, chosen by the user, where backups are
/// kept so that they survive an uninstall.
///
/// There is no plugin for holding on to such a folder across launches, so
/// this goes through the app's own platform channel; see
/// `BackupFolderChannel.kt` and the "Backup folder" part of
/// `AppDelegate.swift`.
class BackupFolderAccess {
  static const _channel = MethodChannel('memizer/backup_folder');

  /// Opens the system folder picker. Returns null if the user cancels.
  ///
  /// Throws [BackupFolderLostException] when the picked folder does not
  /// allow lasting access.
  Future<BackupFolder?> pick() async {
    try {
      final picked = await _channel.invokeMapMethod<String, String>('pick');
      if (picked case {'id': final id, 'label': final label}) {
        return BackupFolder(id: id, label: label);
      }
      return null;
    } on PlatformException catch (error) {
      if (error.code == 'access_lost') throw const BackupFolderLostException();
      rethrow;
    }
  }

  /// Puts [file] in [folder] as [name], replacing the backup that was there.
  /// The old backup is only removed once the new one is fully written.
  ///
  /// Throws [BackupFolderLostException] when the folder cannot be reached.
  Future<void> write(
    BackupFolder folder,
    File file, {
    required String name,
  }) async {
    try {
      await _channel.invokeMethod<void>('write', {
        'folder': folder.id,
        'source': file.path,
        'name': name,
      });
    } on PlatformException catch (error) {
      if (error.code == 'access_lost') throw const BackupFolderLostException();
      rethrow;
    }
  }
}
