import 'dart:async';
import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../domain/board.dart';
import '../domain/library_repository.dart';
import '../domain/meme.dart';

/// [LibraryRepository] backed by the SQLite database that
/// `openAppDatabase` creates.
///
/// A meme's tags and board ids are stored as JSON text in its row: they are
/// only ever read and written whole, alongside the meme.
class SqliteLibraryRepository implements LibraryRepository {
  SqliteLibraryRepository(this._db);

  final Database _db;
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<List<Meme>> watchMemes() => _watch(_loadMemes);

  @override
  Stream<List<Board>> watchBoards() => _watch(_loadBoards);

  @override
  Future<void> saveMeme(Meme meme) => saveMemes([meme]);

  @override
  Future<void> saveMemes(List<Meme> memes) async {
    if (memes.isEmpty) return;
    final batch = _db.batch();
    for (final meme in memes) {
      batch.insert('memes', {
        ...meme.toJson(),
        'tags': jsonEncode(meme.tags),
        'board_ids': jsonEncode(meme.boardIds),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
    _changes.add(null);
  }

  @override
  Future<void> setContentHash(String id, String contentHash) async {
    await _db.update(
      'memes',
      {'content_hash': contentHash},
      where: 'id = ?',
      whereArgs: [id],
    );
    _changes.add(null);
  }

  @override
  Future<void> setOriginalLocation(String id, String? location) async {
    await _db.update(
      'memes',
      {'original_location': location},
      where: 'id = ?',
      whereArgs: [id],
    );
    _changes.add(null);
  }

  @override
  Future<void> deleteMeme(String id) async {
    await _db.delete('memes', where: 'id = ?', whereArgs: [id]);
    _changes.add(null);
  }

  @override
  Future<void> saveBoard(Board board) async {
    // Not `ConflictAlgorithm.replace`: that deletes the old row first, which
    // would unfile every meme on the board through the foreign key.
    await _db.rawInsert(
      'INSERT INTO boards (id, name, created_at) VALUES (?, ?, ?) '
      'ON CONFLICT (id) DO UPDATE SET name = excluded.name',
      [board.id, board.name, board.createdAt.millisecondsSinceEpoch],
    );
    _changes.add(null);
  }

  @override
  Future<void> deleteBoard(String id) async {
    await _db.transaction((txn) async {
      await txn.delete('boards', where: 'id = ?', whereArgs: [id]);
      // Unlink it from every meme. The LIKE narrows the scan; the decoded
      // list is what decides.
      final linked = await txn.query(
        'memes',
        columns: ['id', 'board_ids'],
        where: 'board_ids LIKE ?',
        whereArgs: ['%"$id"%'],
      );
      for (final row in linked) {
        final boardIds = (jsonDecode(row['board_ids']! as String) as List)
          ..remove(id);
        await txn.update(
          'memes',
          {'board_ids': jsonEncode(boardIds)},
          where: 'id = ?',
          whereArgs: [row['id']],
        );
      }
    });
    _changes.add(null);
  }

  Future<List<Meme>> _loadMemes() async {
    final rows = await _db.query('memes', orderBy: 'created_at DESC, id');
    return [
      for (final row in rows)
        Meme.fromJson({
          ...row,
          'tags': jsonDecode(row['tags']! as String),
          'board_ids': jsonDecode(row['board_ids']! as String),
        }),
    ];
  }

  Future<List<Board>> _loadBoards() async {
    final rows = await _db.query('boards', orderBy: 'name COLLATE NOCASE');
    return rows.map(Board.fromJson).toList();
  }

  /// A stream of [load]'s result: once on listen, then after every change.
  Stream<T> _watch<T>(Future<T> Function() load) {
    final controller = StreamController<T>();
    StreamSubscription<void>? changes;

    Future<void> emit() async {
      try {
        final value = await load();
        if (!controller.isClosed) controller.add(value);
      } on DatabaseException catch (error, stackTrace) {
        if (!controller.isClosed) controller.addError(error, stackTrace);
      }
    }

    controller.onListen = () {
      // Subscribe before the first load so no change can slip in between.
      changes = _changes.stream.listen((_) => emit());
      emit();
    };
    controller.onCancel = () async {
      await changes?.cancel();
      await controller.close();
    };
    return controller.stream;
  }
}
