import 'package:sqflite/sqflite.dart';

/// Opens the vault database at [path], creating the schema on first run.
///
/// [factory] is a parameter so tests can open an in-memory database through
/// `sqflite_common_ffi`; the app passes sqflite's global `databaseFactory`.
Future<Database> openAppDatabase(DatabaseFactory factory, String path) {
  return factory.openDatabase(
    path,
    options: OpenDatabaseOptions(
      version: 3,
      // Off by default in SQLite; `memes.board_id` relies on it.
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE boards (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            created_at INTEGER NOT NULL
          )
        ''');
        // `tags` holds a JSON array of strings. Search runs in memory over
        // the whole library, so tags do not need their own table.
        await db.execute('''
          CREATE TABLE memes (
            id TEXT PRIMARY KEY,
            type TEXT NOT NULL,
            title TEXT NOT NULL,
            file_name TEXT NOT NULL,
            thumbnail_name TEXT,
            tags TEXT NOT NULL,
            board_id TEXT REFERENCES boards (id) ON DELETE SET NULL,
            created_at INTEGER NOT NULL,
            content_hash TEXT,
            original_location TEXT
          )
        ''');
      },
      onUpgrade: (db, oldVersion, _) async {
        if (oldVersion < 2) {
          // Left null here; `MemeLibrary.indexContent` fills it in.
          await db.execute('ALTER TABLE memes ADD COLUMN content_hash TEXT');
        }
        if (oldVersion < 3) {
          await db.execute(
            'ALTER TABLE memes ADD COLUMN original_location TEXT',
          );
        }
      },
    ),
  );
}
