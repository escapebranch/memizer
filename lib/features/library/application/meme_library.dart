import 'dart:io';

import 'package:path/path.dart' as p;

import '../../../core/utils/id.dart';
import '../data/media_store.dart';
import '../domain/board.dart';
import '../domain/library_repository.dart';
import '../domain/meme.dart';
import '../domain/storage_usage.dart';
import 'originals_access.dart';
import 'video_thumbnailer.dart';

/// The outcome of [MemeLibrary.importFiles].
class ImportResult {
  const ImportResult({
    required this.imported,
    required this.importedPaths,
    required this.skipped,
    required this.duplicates,
  });

  final List<Meme> imported;

  /// The source paths that are now safely in the vault — the only ones whose
  /// originals may be removed.
  final Set<String> importedPaths;

  /// How many files are byte-identical to a meme that was already in
  /// the vault, or to an earlier file in the same import. Unless told to
  /// skip them, they are imported anyway; the Duplicates page is where the
  /// user decides what to keep.
  final int duplicates;

  /// How many files were left out because their type is not supported.
  final int skipped;
}

/// Everything the user can do to the vault's contents.
///
/// Keeps records and media files in step: a meme's record and its files are
/// created and removed together here, and nowhere else.
class MemeLibrary {
  MemeLibrary(
    this._repository,
    this._media,
    this._thumbnailer, {
    this._originals = const NoOriginalsAccess(),
  });

  final LibraryRepository _repository;
  final MediaStore _media;
  final VideoThumbnailer _thumbnailer;
  final OriginalsAccess _originals;

  /// Copies each supported file into the vault, optionally linking it to
  /// the board [boardId]. The source files are left untouched.
  ///
  /// [originals] maps a path to where its original can later be removed
  /// from; see [removeOriginals]. Paths without an entry have none.
  ///
  /// With [skipDuplicates], files the vault already has are left out.
  ///
  /// Each meme is saved as soon as its file is copied, so if a later file
  /// fails, the earlier ones are already safely in the vault.
  Future<ImportResult> importFiles(
    List<String> paths, {
    String? boardId,
    Map<String, String> originals = const {},
    bool skipDuplicates = false,
  }) async {
    final imported = <Meme>[];
    final importedPaths = <String>{};
    var skipped = 0;
    var duplicates = 0;
    final knownHashes = {
      for (final meme in await _repository.watchMemes().first)
        ?meme.contentHash,
    };

    for (final path in paths) {
      final type = MemeType.fromPath(path);
      if (type == null) {
        skipped++;
        continue;
      }

      final id = newId();
      final fileName = await _media.import(path, id: id);
      final contentHash = await _media.hash(fileName);
      if (contentHash != null && !knownHashes.add(contentHash)) {
        duplicates++;
        if (skipDuplicates) {
          await _media.delete(fileName);
          continue;
        }
      }

      final meme = Meme(
        id: id,
        type: type,
        title: _titleFor(path),
        fileName: fileName,
        createdAt: DateTime.now(),
        thumbnailName: type == MemeType.video
            ? await _createThumbnail(id, fileName)
            : null,
        boardIds: [?boardId],
        contentHash: contentHash,
        originalLocation: originals[path],
      );
      await _repository.saveMeme(meme);
      imported.add(meme);
      importedPaths.add(path);
    }

    return ImportResult(
      imported: imported,
      importedPaths: importedPaths,
      skipped: skipped,
      duplicates: duplicates,
    );
  }

  /// Computes the content hash of every meme that does not have one yet.
  ///
  /// Memes lack a hash when they predate hashing or came from an older
  /// backup. Safe to call at any time; it does nothing once all are indexed.
  Future<void> indexContent() async {
    for (final meme in await _repository.watchMemes().first) {
      if (meme.contentHash != null) continue;
      final contentHash = await _media.hash(meme.fileName);
      if (contentHash != null) {
        await _repository.setContentHash(meme.id, contentHash);
      }
    }
  }

  /// Measures what [memes] take on disk, read from the files themselves.
  Future<StorageUsage> measureStorage(List<Meme> memes) async {
    final bytes = <MemeType, int>{};
    final counts = <MemeType, int>{};
    for (final meme in memes) {
      var size = await _media.size(meme.fileName);
      if (meme.thumbnailName case final thumbnail?) {
        size += await _media.size(thumbnail);
      }
      bytes[meme.type] = (bytes[meme.type] ?? 0) + size;
      counts[meme.type] = (counts[meme.type] ?? 0) + 1;
    }
    return StorageUsage(bytesByType: bytes, countByType: counts);
  }

  /// Deletes, from where they were picked, the originals of [memes] that
  /// still have one. Returns how many are now gone; the rest were refused
  /// by their storage and stay on record, to be retried or kept.
  ///
  /// Only ever called with memes read from the vault, so each original has
  /// its copy safely here before it goes.
  Future<int> removeOriginals(List<Meme> memes) async {
    var removed = 0;
    for (final meme in memes) {
      final location = meme.originalLocation;
      if (location == null) continue;
      if (await _originals.delete(location)) {
        await _repository.setOriginalLocation(meme.id, null);
        removed++;
      }
    }
    return removed;
  }

  /// Leaves the originals of [memes] where they are, for good: the vault
  /// forgets them and gives up its permission to delete them.
  Future<void> keepOriginals(List<Meme> memes) async {
    for (final meme in memes) {
      final location = meme.originalLocation;
      if (location == null) continue;
      await _originals.release(location);
      await _repository.setOriginalLocation(meme.id, null);
    }
  }

  Future<void> update(Meme meme) => _repository.saveMeme(meme);

  /// Deletes the meme from the vault. An original still outside it is left
  /// alone.
  Future<void> delete(Meme meme) async {
    if (meme.originalLocation case final location?) {
      await _originals.release(location);
    }
    await _repository.deleteMeme(meme.id);
    await _media.delete(meme.fileName);
    if (meme.thumbnailName case final thumbnail?) {
      await _media.delete(thumbnail);
    }
  }

  Future<Board> createBoard(String name) async {
    final board = Board(id: newId(), name: name, createdAt: DateTime.now());
    await _repository.saveBoard(board);
    return board;
  }

  Future<void> renameBoard(Board board, String name) =>
      _repository.saveBoard(board.copyWith(name: name));

  /// Deletes the board. Its memes stay in the vault.
  Future<void> deleteBoard(Board board) => _repository.deleteBoard(board.id);

  /// Puts [memes] on [board]. Those already on it are left as they are.
  Future<void> addToBoard(List<Meme> memes, Board board) =>
      _repository.saveMemes([
        for (final meme in memes)
          if (!meme.boardIds.contains(board.id))
            meme.copyWith(boardIds: [...meme.boardIds, board.id]),
      ]);

  /// Takes [memes] off [board]. They stay in the vault.
  Future<void> removeFromBoard(List<Meme> memes, Board board) =>
      _repository.saveMemes([
        for (final meme in memes)
          if (meme.boardIds.contains(board.id))
            meme.copyWith(
              boardIds: [
                for (final id in meme.boardIds)
                  if (id != board.id) id,
              ],
            ),
      ]);

  /// Hands each meme's file to [save], and once that has succeeded deletes
  /// the meme from the vault. Returns the memes that left.
  ///
  /// A meme whose save throws stays exactly as it was: nothing is deleted
  /// here that has not been safely written somewhere else first.
  Future<List<Meme>> moveOut(
    List<Meme> memes,
    Future<void> Function(Meme meme, File file) save,
  ) async {
    final moved = <Meme>[];
    for (final meme in memes) {
      try {
        await save(meme, _media.file(meme.fileName));
      } on Exception {
        continue;
      }
      await delete(meme);
      moved.add(meme);
    }
    return moved;
  }

  Future<String?> _createThumbnail(String id, String videoName) async {
    final name = '${id}_thumb.jpg';
    final created = await _thumbnailer.create(
      videoPath: _media.file(videoName).path,
      thumbnailPath: _media.file(name).path,
    );
    return created ? name : null;
  }

  /// `some_file-name.mp4` → `some file name`.
  static String _titleFor(String path) => p
      .basenameWithoutExtension(path)
      .replaceAll(RegExp(r'[_\-\s]+'), ' ')
      .trim();
}
