import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;

import '../data/media_store.dart';
import '../domain/board.dart';
import '../domain/library_repository.dart';
import '../domain/meme.dart';

/// Thrown when a file handed to [LibraryBackup.restore] is not a backup this
/// app can read. [message] is written for the user.
class BackupFormatException implements Exception {
  const BackupFormatException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Moves the whole vault in and out of the app as a single zip file:
///
/// ```
/// manifest.json      { "version": 1, "memes": [...], "boards": [...] }
/// media/<fileName>   one entry per media file and thumbnail
/// ```
class LibraryBackup {
  LibraryBackup(this._repository, this._media);

  final LibraryRepository _repository;
  final MediaStore _media;

  static const _version = 1;
  static const _filePrefix = 'memizer-backup-';
  static const _manifestName = 'manifest.json';
  static const _mediaDirectory = 'media';

  /// Writes a backup of the whole vault into [directory] and returns it.
  ///
  /// Earlier backups in [directory] are deleted first: the directory is a
  /// staging area for sharing, and a backup is as large as the vault itself.
  Future<File> export(Directory directory) async {
    await for (final entity in directory.list()) {
      final name = p.basename(entity.path);
      if (entity is File &&
          name.startsWith(_filePrefix) &&
          name.endsWith('.zip')) {
        await entity.delete();
      }
    }

    final memes = await _repository.watchMemes().first;
    final boards = await _repository.watchBoards().first;
    final file = File(
      p.join(directory.path, '$_filePrefix${_timestamp(DateTime.now())}.zip'),
    );

    // Stored, not deflated: media is already compressed, and storing lets the
    // encoder stream files from disk instead of holding them in memory.
    final encoder = ZipFileEncoder()
      ..create(file.path, level: ZipFileEncoder.store);
    try {
      encoder.addArchiveFile(
        ArchiveFile.string(
          _manifestName,
          jsonEncode({
            'version': _version,
            // Where an original sits means nothing on another device.
            'memes': [
              for (final meme in memes)
                meme.copyWith(originalLocation: () => null).toJson(),
            ],
            'boards': [for (final board in boards) board.toJson()],
          }),
        ),
      );
      for (final meme in memes) {
        for (final name in [meme.fileName, ?meme.thumbnailName]) {
          final source = _media.file(name);
          if (await source.exists()) {
            await encoder.addFile(source, '$_mediaDirectory/$name');
          }
        }
      }
    } finally {
      await encoder.close();
    }
    return file;
  }

  /// Adds the memes and boards from the backup at [zipPath] to the vault and
  /// returns how many memes were added.
  ///
  /// Restoring merges: anything already in the vault (matched by id) is left
  /// exactly as it is, so restoring the same backup twice adds nothing.
  ///
  /// Throws [BackupFormatException] when the file is not a readable backup.
  Future<int> restore(String zipPath) async {
    final input = InputFileStream(zipPath);
    try {
      final Archive archive;
      try {
        archive = ZipDecoder().decodeStream(input);
      } on ArchiveException {
        throw const BackupFormatException('That file is not a Memizer backup.');
      }
      final manifest = _readManifest(archive);

      final existingMemes = {
        for (final meme in await _repository.watchMemes().first) meme.id,
      };
      final knownBoards = {
        for (final board in await _repository.watchBoards().first) board.id,
      };
      for (final board in manifest.boards) {
        if (knownBoards.add(board.id)) await _repository.saveBoard(board);
      }

      final restored = <Meme>[];
      for (final meme in manifest.memes) {
        if (existingMemes.contains(meme.id)) continue;
        if (!await _extract(archive, meme.fileName)) continue;
        if (meme.thumbnailName case final thumbnail?) {
          await _extract(archive, thumbnail);
        }
        // Links to boards the backup does not actually contain are dropped.
        restored.add(
          meme.copyWith(
            boardIds: [
              for (final id in meme.boardIds)
                if (knownBoards.contains(id)) id,
            ],
          ),
        );
      }
      await _repository.saveMemes(restored);
      return restored.length;
    } finally {
      await input.close();
    }
  }

  ({List<Meme> memes, List<Board> boards}) _readManifest(Archive archive) {
    final entry = archive.find(_manifestName);
    if (entry == null) {
      throw const BackupFormatException('That file is not a Memizer backup.');
    }
    try {
      final manifest = jsonDecode(utf8.decode(entry.content));
      if (manifest case {
        'version': _version,
        'memes': final List<Object?> memes,
        'boards': final List<Object?> boards,
      }) {
        return (
          memes: [
            for (final meme in memes)
              Meme.fromJson(
                _asMap(meme),
              ).copyWith(originalLocation: () => null),
          ],
          boards: [for (final board in boards) Board.fromJson(_asMap(board))],
        );
      }
      throw const FormatException('Unexpected manifest shape');
    } on FormatException {
      throw const BackupFormatException(
        'This backup is damaged or from a newer version of Memizer.',
      );
    }
  }

  /// Copies the media entry [name] out of [archive] into the media store.
  /// Returns false when the entry is missing or [name] is not a safe file name.
  Future<bool> _extract(Archive archive, String name) async {
    if (!MediaStore.isSafeName(name)) return false;
    final entry = archive.find('$_mediaDirectory/$name');
    if (entry == null || !entry.isFile) return false;

    final output = OutputFileStream(_media.file(name).path);
    try {
      entry.writeContent(output);
    } finally {
      await output.close();
    }
    return true;
  }

  static Map<String, Object?> _asMap(Object? value) =>
      value is Map<String, Object?>
      ? value
      : throw const FormatException('Expected a JSON object');

  /// `2026-11-27 15:04` → `20261127-1504`.
  static String _timestamp(DateTime time) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${time.year}${two(time.month)}${two(time.day)}'
        '-${two(time.hour)}${two(time.minute)}';
  }
}
