import 'dart:io';

import 'package:memizer/features/library/application/originals_access.dart';
import 'package:memizer/features/library/application/video_thumbnailer.dart';
import 'package:memizer/features/library/data/app_database.dart';
import 'package:memizer/features/library/data/media_store.dart';
import 'package:memizer/features/library/data/sqlite_library_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// A real vault — SQLite database and media directory — in a throwaway
/// temporary directory. Create one per test and [dispose] it afterwards.
class TestVault {
  TestVault._(this.root, this._database, this.repository, this.media);

  final Directory root;
  final Database _database;
  final SqliteLibraryRepository repository;
  final MediaStore media;

  static Future<TestVault> create() async {
    sqfliteFfiInit();
    final root = await Directory.systemTemp.createTemp('memizer_test_');
    final mediaDirectory = await Directory(p.join(root.path, 'media')).create();
    final database = await openAppDatabase(
      databaseFactoryFfi,
      p.join(root.path, 'vault.db'),
    );
    return TestVault._(
      root,
      database,
      SqliteLibraryRepository(database),
      MediaStore(mediaDirectory),
    );
  }

  /// Writes a file outside the vault, standing in for one the user picked.
  Future<String> sourceFile(String name, {String content = 'data'}) async {
    final directory = await Directory(p.join(root.path, 'picked')).create();
    final file = File(p.join(directory.path, name));
    await file.writeAsString(content);
    return file.path;
  }

  Future<void> dispose() async {
    await _database.close();
    await root.delete(recursive: true);
  }
}

/// Originals that exist only as names. [refuses] stands in for files whose
/// storage will not let them be deleted.
class FakeOriginalsAccess implements OriginalsAccess {
  FakeOriginalsAccess({this.refuses = const {}});

  final Set<String> refuses;
  final deleted = <String>[];
  final released = <String>[];

  @override
  bool get canRemove => true;

  @override
  Future<bool> delete(String location) async {
    if (refuses.contains(location)) return false;
    deleted.add(location);
    return true;
  }

  @override
  Future<void> release(String location) async => released.add(location);
}

/// Writes a stand-in thumbnail, or reports failure when [succeeds] is false.
class FakeVideoThumbnailer implements VideoThumbnailer {
  FakeVideoThumbnailer({this.succeeds = true});

  final bool succeeds;

  @override
  Future<bool> create({
    required String videoPath,
    required String thumbnailPath,
  }) async {
    if (succeeds) await File(thumbnailPath).writeAsString('thumbnail');
    return succeeds;
  }
}
