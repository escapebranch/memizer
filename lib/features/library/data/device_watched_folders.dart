import 'dart:io';

import 'package:flutter/services.dart';

import '../application/originals_access.dart';
import '../application/watched_folder_access.dart';
import '../domain/watched_folder.dart';
import 'device_gallery.dart';

/// [WatchedFolderAccess] on Android, over the app's own platform channel;
/// see `WatchedFoldersChannel.kt`. iOS gives apps no folders to watch.
class DeviceWatchedFolders implements WatchedFolderAccess {
  DeviceWatchedFolders(this._gallery, this._originals);

  final DeviceGallery _gallery;
  final OriginalsAccess _originals;

  static const _channel = MethodChannel('memizer/watched_folders');

  @override
  bool get supported => Platform.isAndroid;

  @override
  Future<bool> requestAlbumAccess() => _gallery.requestFullAccess();

  @override
  Future<List<Album>> albums() async {
    final albums = await _channel.invokeListMethod<Map<Object?, Object?>>(
      'albums',
    );
    return [
      for (final album in albums ?? const <Map<Object?, Object?>>[])
        (
          id: album['id']! as String,
          label: album['label']! as String,
          count: album['count']! as int,
        ),
    ];
  }

  @override
  Future<List<WatchedFile>> files(WatchedFolder folder) async {
    // With access to a few chosen photos only, the rest would look new on
    // the day full access is given, and all be imported.
    if (folder.isAlbum && !await _gallery.hasFullAccess()) {
      throw const FolderLostException();
    }
    try {
      final files = await _channel.invokeListMethod<Map<Object?, Object?>>(
        'files',
        {'id': folder.id, 'isAlbum': folder.isAlbum},
      );
      return [
        for (final file in files ?? const <Map<Object?, Object?>>[])
          (
            key: file['key']! as String,
            name: file['name']! as String,
            location: file['location']! as String,
          ),
      ];
    } on PlatformException catch (error) {
      if (error.code == 'access_lost') throw const FolderLostException();
      rethrow;
    }
  }

  @override
  Future<String?> copy(WatchedFile file) => _channel.invokeMethod<String>(
    'copy',
    {'location': file.location, 'name': file.name},
  );

  @override
  Future<void> delete(WatchedFolder folder, List<WatchedFile> files) async {
    if (folder.isAlbum) {
      await _gallery.deleteIds([for (final file in files) file.key]);
      return;
    }
    for (final file in files) {
      await _originals.delete(file.location);
    }
  }
}
