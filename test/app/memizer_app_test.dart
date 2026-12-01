import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memizer/app/memizer_app.dart';
import 'package:memizer/core/widgets/logo_mark.dart';
import 'package:memizer/features/library/application/library_providers.dart';
import 'package:memizer/features/library/data/media_store.dart';
import 'package:memizer/features/library/domain/board.dart';
import 'package:memizer/features/library/domain/library_repository.dart';
import 'package:memizer/features/library/domain/meme.dart';
import 'package:memizer/features/settings/application/settings_controller.dart';
import 'package:memizer/features/settings/domain/app_settings.dart';

import '../support/in_memory_settings_store.dart';

/// Holds the library in memory. Widget tests run in fake time, where real
/// database I/O never completes.
class InMemoryLibraryRepository implements LibraryRepository {
  InMemoryLibraryRepository({List<Meme> memes = const []})
    : _memes = [...memes];

  final List<Meme> _memes;
  final _boards = <Board>[];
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

Meme sound(
  String id,
  String title, {
  List<String> tags = const [],
  String? contentHash,
  String? originalLocation,
}) => Meme(
  id: id,
  type: MemeType.audio,
  title: title,
  fileName: '$id.mp3',
  createdAt: DateTime(2026),
  tags: tags,
  contentHash: contentHash,
  originalLocation: originalLocation,
);

void main() {
  Future<InMemorySettingsStore> pumpApp(
    WidgetTester tester, {
    List<Meme> memes = const [],
    AppSettings settings = const AppSettings(onboarded: true),
  }) async {
    final settingsStore = InMemorySettingsStore(settings);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libraryRepositoryProvider.overrideWithValue(
            InMemoryLibraryRepository(memes: memes),
          ),
          mediaStoreProvider.overrideWithValue(NoDiskMediaStore()),
          settingsStoreProvider.overrideWithValue(settingsStore),
        ],
        // A plain theme: the real one fetches its fonts over the network.
        child: MemizerApp(theme: ThemeData()),
      ),
    );
    await tester.pumpAndSettle();
    return settingsStore;
  }

  testWidgets('an empty vault explains how to start', (tester) async {
    await pumpApp(tester);

    expect(find.byType(LogoMark), findsOneWidget);
    expect(find.text('Your vault is empty'), findsOneWidget);
  });

  testWidgets('the type filter narrows the vault', (tester) async {
    await pumpApp(tester, memes: [sound('a', 'Bruh')]);
    expect(find.text('BRUH'), findsOneWidget);

    await tester.tap(find.textContaining('VIDEOS', findRichText: true));
    await tester.pumpAndSettle();

    expect(find.text('BRUH'), findsNothing);
    expect(find.text('No videos yet'), findsOneWidget);
  });

  testWidgets('search finds memes by title and by tag', (tester) async {
    await pumpApp(
      tester,
      memes: [
        sound('a', 'Bruh', tags: ['reaction']),
        sound('b', 'Villain laugh', tags: ['movie']),
      ],
    );
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'laugh');
    await tester.pumpAndSettle();
    expect(find.text('VILLAIN LAUGH'), findsOneWidget);
    expect(find.text('BRUH'), findsNothing);
    expect(find.text('1 OF 2'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'reaction');
    await tester.pumpAndSettle();
    expect(find.text('BRUH'), findsOneWidget);
    expect(find.text('VILLAIN LAUGH'), findsNothing);
  });

  testWidgets('the Tags tab lists tags and opens the memes under one', (
    tester,
  ) async {
    await pumpApp(
      tester,
      memes: [
        sound('a', 'Bruh', tags: ['reaction']),
        sound('b', 'Villain laugh', tags: ['movie', 'reaction']),
        sound('c', 'Untagged'),
      ],
    );
    await tester.tap(find.text('TAGS'));
    await tester.pumpAndSettle();
    expect(find.text('#REACTION'), findsOneWidget);
    expect(find.text('#MOVIE'), findsOneWidget);
    expect(find.text('NO TAGS'), findsOneWidget);

    await tester.tap(find.text('#MOVIE'));
    await tester.pumpAndSettle();
    expect(find.text('1 OF 1'), findsOneWidget);
    expect(find.text('VILLAIN LAUGH'), findsWidgets);
    expect(find.text('Search in #movie'), findsOneWidget);
  });

  testWidgets('a search box lets go of focus on a tap elsewhere', (
    tester,
  ) async {
    await pumpApp(tester, memes: [sound('a', 'Bruh')]);
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.focusNode.hasFocus, isTrue);

    await tester.tap(find.text('1 OF 1'));
    await tester.pumpAndSettle();
    expect(field.focusNode.hasFocus, isFalse);
  });

  testWidgets('an open meme swipes to its neighbours and away', (tester) async {
    await pumpApp(
      tester,
      memes: [sound('a', 'Bruh'), sound('b', 'Villain laugh')],
    );
    await tester.tap(find.text('BRUH'));
    await tester.pumpAndSettle();
    expect(find.text('1 OF 2'), findsOneWidget);
    expect(find.text('Bruh'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('2 OF 2'), findsOneWidget);
    expect(find.text('Villain laugh'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();
    expect(find.byType(PageView), findsNothing);
    expect(find.text('Your vault is empty'), findsNothing);
    expect(find.byType(LogoMark), findsOneWidget);
  });

  testWidgets('deleting an open meme moves on to the next', (tester) async {
    await pumpApp(
      tester,
      memes: [sound('a', 'Bruh'), sound('b', 'Villain laugh')],
    );
    await tester.tap(find.text('BRUH'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Villain laugh'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Your vault is empty'), findsOneWidget);
  });

  testWidgets('the editor offers tags already in the vault', (tester) async {
    await pumpApp(
      tester,
      memes: [
        sound('a', 'Bruh'),
        sound('b', 'Villain laugh', tags: ['movie']),
      ],
    );
    await tester.tap(find.text('BRUH'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('#MOVIE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('#movie'), findsOneWidget);
  });

  testWidgets('appearance can be set to dark', (tester) async {
    final store = await pumpApp(tester);

    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('DARK'));
    await tester.pumpAndSettle();

    expect(store.settings.appearance, Appearance.dark);
  });

  testWidgets('the vault points at untagged memes and duplicates', (
    tester,
  ) async {
    await pumpApp(
      tester,
      memes: [
        sound('a', 'Bruh', contentHash: 'same'),
        sound('b', 'Bruh again', contentHash: 'same'),
        sound('c', 'Tagged', tags: ['ok']),
      ],
    );

    expect(find.text('MEMES HAVE NO TAGS'), findsOneWidget);
    expect(find.text('SET OF DUPLICATES'), findsOneWidget);

    await tester.tap(find.text('SET OF DUPLICATES'));
    await tester.pumpAndSettle();
    expect(find.text('2 COPIES'), findsOneWidget);

    await tester.tap(find.text('Keep the oldest, delete the rest'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('No duplicates'), findsOneWidget);
  });

  testWidgets('the vault warns that memes are in no backup', (tester) async {
    await pumpApp(
      tester,
      memes: [
        sound('a', 'Bruh', tags: ['ok']),
      ],
    );
    expect(find.text('MEME NOT BACKED UP'), findsOneWidget);

    await tester.tap(find.text('MEME NOT BACKED UP'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Uninstalling the app deletes'), findsOneWidget);
    expect(find.text('Choose backup folder'), findsOneWidget);
  });

  testWidgets('originals still on the phone are listed and can be kept', (
    tester,
  ) async {
    await pumpApp(
      tester,
      memes: [
        sound('a', 'Bruh', tags: ['x'], originalLocation: 'content://a'),
        sound('b', 'Villain laugh', tags: ['x']),
      ],
      settings: AppSettings(
        onboarded: true,
        backupFolder: const BackupFolder(id: 'id', label: 'Documents'),
        lastBackupAt: DateTime(2027),
      ),
    );
    expect(find.text('ORIGINAL STILL ON YOUR PHONE'), findsOneWidget);

    await tester.tap(find.text('ORIGINAL STILL ON YOUR PHONE'));
    await tester.pumpAndSettle();
    expect(find.text('BRUH'), findsOneWidget);
    expect(find.text('VILLAIN LAUGH'), findsNothing);

    await tester.tap(find.text('Keep all'));
    await tester.pumpAndSettle();
    expect(find.text('No originals left'), findsOneWidget);
  });

  testWidgets('a fully tagged vault shows no attention strip', (tester) async {
    await pumpApp(
      tester,
      memes: [
        sound('a', 'Bruh', tags: ['ok']),
      ],
    );

    expect(find.textContaining('NO TAGS'), findsNothing);
    expect(find.textContaining('DUPLICATES'), findsNothing);
  });

  testWidgets('the soundboard can be searched', (tester) async {
    await pumpApp(
      tester,
      memes: [
        sound('a', 'Bruh'),
        sound('b', 'Villain laugh', tags: ['movie']),
      ],
    );
    await tester.tap(find.text('SOUNDS').last);
    await tester.pumpAndSettle();
    expect(find.text('2 OF 2'), findsWidgets);

    await tester.enterText(
      find.widgetWithText(TextField, 'Search sounds'),
      'movie',
    );
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Play Villain laugh'), findsOneWidget);
    expect(find.bySemanticsLabel('Play Bruh'), findsNothing);
    expect(find.text('1 OF 2'), findsOneWidget);
  });

  testWidgets('long-pressing selects memes, which can then be deleted', (
    tester,
  ) async {
    await pumpApp(
      tester,
      memes: [
        sound('a', 'Bruh', tags: ['x']),
        sound('b', 'Villain laugh', tags: ['x']),
        sound('c', 'Keep me', tags: ['x']),
      ],
    );

    await tester.longPress(find.text('BRUH'));
    await tester.pumpAndSettle();
    expect(find.text('1 SELECTED'), findsOneWidget);

    // While selecting, a tap adds to the selection instead of opening.
    await tester.tap(find.text('VILLAIN LAUGH'));
    await tester.pumpAndSettle();
    expect(find.text('2 SELECTED'), findsOneWidget);

    await tester.tap(find.byTooltip('Actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete 2 memes?'), findsOneWidget);
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();

    expect(find.text('BRUH'), findsNothing);
    expect(find.text('VILLAIN LAUGH'), findsNothing);
    expect(find.text('KEEP ME'), findsOneWidget);
    expect(find.textContaining('SELECTED'), findsNothing);
  });

  testWidgets('first launch shows onboarding, with originals removed by '
      'default, and the choice can be switched off', (tester) async {
    final store = await pumpApp(
      tester,
      // Originals off before "Get started", so no photo access is requested.
      settings: const AppSettings(),
    );
    expect(find.text('Get started'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);

    await tester.ensureVisible(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(find.text('Your vault is empty'), findsOneWidget);
    expect(
      store.settings,
      const AppSettings(removeOriginals: false, onboarded: true),
    );
  });

  testWidgets('the setting can be changed later from Settings', (tester) async {
    final store = await pumpApp(tester);

    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(store.settings.removeOriginals, isFalse);
  });

  testWidgets('a board links memes from the vault, and unlinks them', (
    tester,
  ) async {
    await pumpApp(
      tester,
      memes: [sound('a', 'Bruh'), sound('b', 'Villain laugh')],
    );
    await tester.tap(find.text('BOARDS'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New board'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Reactions');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reactions'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing on this board'), findsOneWidget);

    // Add one from the vault.
    await tester.tap(find.bySemanticsLabel('Import memes').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('From your vault'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('BRUH').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add 1'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing on this board'), findsNothing);
    expect(find.text('VILLAIN LAUGH'), findsNothing);

    // Take it off again; it stays in the vault.
    await tester.longPress(find.text('BRUH').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove from board'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing on this board'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('VAULT'));
    await tester.pumpAndSettle();
    expect(find.text('BRUH'), findsWidgets);
  });

  testWidgets('a board can be created from the Boards tab', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('BOARDS'));
    await tester.pumpAndSettle();
    expect(find.text('No boards yet'), findsOneWidget);

    await tester.tap(find.text('New board'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Reactions');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Reactions'), findsOneWidget);
    expect(find.text('No boards yet'), findsNothing);
  });
}
