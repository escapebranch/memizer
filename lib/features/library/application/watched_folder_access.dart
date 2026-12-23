import '../domain/watched_folder.dart';

/// Thrown when a watched folder can no longer be looked into: it is gone,
/// or the permission to read it is.
class FolderLostException implements Exception {
  const FolderLostException();
}

/// Looks into folders outside the app.
abstract interface class WatchedFolderAccess {
  /// Whether this platform lets an app watch folders at all.
  bool get supported;

  /// Asks for access to all photos and videos, if it is not given yet.
  Future<bool> requestAlbumAccess();

  /// The gallery's albums, fullest first.
  Future<List<Album>> albums();

  /// Every file in [folder]. Throws [FolderLostException].
  Future<List<WatchedFile>> files(WatchedFolder folder);

  /// A temporary copy of [file] that can be imported, or null when it
  /// cannot be read. The caller deletes it.
  Future<String?> copy(WatchedFile file);

  /// Deletes [files] from [folder]. The phone may ask the user first.
  Future<void> delete(WatchedFolder folder, List<WatchedFile> files);
}

/// For platforms, and tests, that cannot watch folders.
class NoWatchedFolderAccess implements WatchedFolderAccess {
  const NoWatchedFolderAccess();

  @override
  bool get supported => false;

  @override
  Future<bool> requestAlbumAccess() async => false;

  @override
  Future<List<Album>> albums() async => const [];

  @override
  Future<List<WatchedFile>> files(WatchedFolder folder) async => const [];

  @override
  Future<String?> copy(WatchedFile file) async => null;

  @override
  Future<void> delete(WatchedFolder folder, List<WatchedFile> files) async {}
}
