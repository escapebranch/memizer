import 'dart:async';
import 'dart:io';

import 'package:memizer/features/about/application/update_check.dart';
import 'package:memizer/features/about/domain/app_version.dart';
import 'package:memizer/features/about/domain/update_info.dart';
import 'package:memizer/features/library/application/auto_import.dart';
import 'package:memizer/features/library/data/media_store.dart';
import 'package:memizer/features/library/domain/board.dart';
import 'package:memizer/features/library/domain/library_repository.dart';
import 'package:memizer/features/library/domain/meme.dart';

// Stand-ins for the vault's storage and the update feed, shared by the
// widget tests and the screenshot generator (tool/screenshots).

/// Holds the library in memory. Widget tests run in fake time, where real
/// database I/O never completes.
class InMemoryLibraryRepository implements LibraryRepository {
  InMemoryLibraryRepository({
    List<Meme> memes = const [],
    List<Board> boards = const [],
  }) : _memes = [...memes],
       _boards = [...boards];

  final List<Meme> _memes;
  final List<Board> _boards;
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<List<Meme>> watchMemes() => _watch(() => [..._memes]);

  @override
  Stream<List<Board>> watchBoards() => _watch(() => [..._boards]);

  Stream<T> _watch<T>(T Function() read) async* {
    yield read();
    await for (final _ in _changes.stream) {
      yield read();
    }
  }

  @override
  Future<void> saveMeme(Meme meme) => saveMemes([meme]);

  @override
  Future<void> saveMemes(List<Meme> memes) async {
    for (final meme in memes) {
      _memes.removeWhere((existing) => existing.id == meme.id);
      _memes.add(meme);
    }
    _changes.add(null);
  }

  @override
  Future<void> setContentHash(String id, String contentHash) async {
    final index = _memes.indexWhere((meme) => meme.id == id);
    if (index == -1) return;
    _memes[index] = _memes[index].copyWith(contentHash: contentHash);
    _changes.add(null);
  }

  @override
  Future<void> setOriginalLocation(String id, String? location) async {
    final index = _memes.indexWhere((meme) => meme.id == id);
    if (index == -1) return;
    _memes[index] = _memes[index].copyWith(originalLocation: () => location);
    _changes.add(null);
  }

  @override
  Future<void> deleteMeme(String id) async {
    _memes.removeWhere((meme) => meme.id == id);
    _changes.add(null);
  }

  @override
  Future<void> saveBoard(Board board) async {
    _boards.removeWhere((existing) => existing.id == board.id);
    _boards.add(board);
    _changes.add(null);
  }

  @override
  Future<void> deleteBoard(String id) async {
    _boards.removeWhere((board) => board.id == id);
    for (final (index, meme) in _memes.indexed) {
      _memes[index] = meme.copyWith(
        boardIds: [
          for (final boardId in meme.boardIds)
            if (boardId != id) boardId,
        ],
      );
    }
    _changes.add(null);
  }
}

/// A media store that never touches the disk; like the repository above,
/// real file I/O would never complete in a widget test.
class NoDiskMediaStore extends MediaStore {
  NoDiskMediaStore() : super(Directory('/media'));

  @override
  Future<void> delete(String name) async {}
}

/// An update feed that announces [version] without touching the network.
class FakeUpdateFeed implements UpdateFeed {
  const FakeUpdateFeed(this.version);

  final String version;

  @override
  Future<UpdateInfo> latest() async => UpdateInfo(
    version: AppVersion.parse(version),
    download: Uri.parse('https://example.com/memizer.apk'),
  );
}

/// Auto-import settings that live only as long as the test.
class InMemoryAutoImportStore implements AutoImportStore {
  InMemoryAutoImportStore([this.settings = const AutoImportSettings()]);

  AutoImportSettings settings;

  @override
  AutoImportSettings read() => settings;

  @override
  Future<void> write(AutoImportSettings settings) async =>
      this.settings = settings;
}
