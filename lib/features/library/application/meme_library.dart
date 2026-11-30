import 'package:path/path.dart' as p;

import '../../../core/utils/id.dart';
import '../data/media_store.dart';
import '../domain/board.dart';
import '../domain/library_repository.dart';
import '../domain/meme.dart';
import '../domain/storage_usage.dart';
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

  /// How many of [imported] are byte-identical to a meme that was already in
  /// the vault, or to an earlier file in the same import. They are imported
  /// anyway; the Duplicates page is where the user decides what to keep.
  final int duplicates;

  /// How many files were left out because their type is not supported.
  final int skipped;
}

/// Everything the user can do to the vault's contents.
///
/// Keeps records and media files in step: a meme's record and its files are
/// created and removed together here, and nowhere else.
class MemeLibrary {
  MemeLibrary(this._repository, this._media, this._thumbnailer);

  final LibraryRepository _repository;
  final MediaStore _media;
  final VideoThumbnailer _thumbnailer;

  /// Copies each supported file into the vault, optionally filing it under
  /// [boardId]. The source files are left untouched.
  ///
  /// Each meme is saved as soon as its file is copied, so if a later file
  /// fails, the earlier ones are already safely in the vault.
  Future<ImportResult> importFiles(
    List<String> paths, {
    String? boardId,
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
      if (contentHash != null && !knownHashes.add(contentHash)) duplicates++;

      final meme = Meme(
        id: id,
        type: type,
        title: _titleFor(path),
        fileName: fileName,
        createdAt: DateTime.now(),
        thumbnailName: type == MemeType.video
            ? await _createThumbnail(id, fileName)
            : null,
        boardId: boardId,
        contentHash: contentHash,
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

  Future<void> update(Meme meme) => _repository.saveMeme(meme);

  Future<void> delete(Meme meme) async {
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

  /// Deletes the board. Its memes stay in the vault, unfiled.
  Future<void> deleteBoard(Board board) => _repository.deleteBoard(board.id);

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
