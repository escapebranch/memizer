// Renders the app's real screens, filled with the stand-in memes in
// samples/, and saves them as PNGs in docs/screenshots/. Run from the
// repository root:
//
//     flutter test tool/screenshots/screenshots_test.dart
//
// It is a widget test only so that it can run without a phone; it checks
// nothing. It lives outside test/, so a plain `flutter test` skips it.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:memizer/app/memizer_app.dart';
import 'package:memizer/core/theme/app_theme.dart';
import 'package:memizer/core/widgets/duo_icon.dart';
import 'package:memizer/features/about/application/update_check.dart';
import 'package:memizer/features/about/domain/app_version.dart';
import 'package:memizer/features/library/application/auto_import.dart';
import 'package:memizer/features/library/application/library_providers.dart';
import 'package:memizer/features/library/application/sound_output.dart';
import 'package:memizer/features/library/application/sticker_pack_store.dart';
import 'package:memizer/features/library/application/watched_folder_access.dart';
import 'package:memizer/features/library/data/file_sharer.dart';
import 'package:memizer/features/library/data/media_store.dart';
import 'package:memizer/features/library/data/public_media.dart';
import 'package:memizer/features/library/domain/board.dart';
import 'package:memizer/features/library/domain/meme.dart';
import 'package:memizer/features/library/domain/sticker_pack.dart';
import 'package:memizer/features/library/domain/watched_folder.dart';
import 'package:memizer/features/settings/application/settings_controller.dart';
import 'package:memizer/features/settings/domain/app_settings.dart';

import '../../test/support/in_memory_library.dart';
import '../../test/support/in_memory_settings_store.dart';

const _samples = 'tool/screenshots/samples';
const _output = 'docs/screenshots';

/// A common Android phone: 1080 × 2340 pixels at 2.625 pixels per point.
const _pixels = Size(1080, 2340);
const _pixelRatio = 2.625;

final _boundary = GlobalKey();

/// Reads from the samples folder, and never deletes from it.
class SampleMediaStore extends MediaStore {
  SampleMediaStore() : super(Directory(_samples).absolute);

  @override
  Future<void> delete(String name) async {}
}

/// Plays nothing: there is no audio device in a test.
class SilentSoundOutput implements SoundOutput {
  @override
  Future<void> play(String filePath) async {}

  @override
  Future<void> stop() async {}

  @override
  Stream<void> get onComplete => const Stream.empty();

  @override
  Future<void> dispose() async {}
}

/// Two packs, as if made from the sample memes.
class _SamplePacks extends NoStickerPackStore {
  const _SamplePacks();

  @override
  bool get supported => true;

  @override
  Future<List<StickerPack>> list() async => const [
    StickerPack(
      id: 'moods',
      name: 'Moods',
      animated: true,
      stickers: [
        Sticker(source: 'p05', emoji: '😎'),
        Sticker(source: 'v03', emoji: '😭', soundSource: 's3'),
        Sticker(source: 'p12', emoji: '😱'),
        Sticker(source: 'v08', emoji: '🙄', soundSource: 's6'),
        Sticker(source: 'p04', emoji: '😱'),
        Sticker(source: 'p09', emoji: '😍'),
        Sticker(source: 'p01', emoji: '🎉', soundSource: 's7'),
        Sticker(source: 'p11', emoji: '🤔'),
      ],
    ),
    StickerPack(
      id: 'work',
      name: 'Work chat',
      animated: false,
      stickers: [
        Sticker(source: 'p02'),
        Sticker(source: 'p06'),
      ],
    ),
  ];
}

class _WatchableFolders extends NoWatchedFolderAccess {
  const _WatchableFolders();

  @override
  bool get supported => true;
}

const _watched = AutoImportSettings(
  folders: [
    WatchedFolder(id: '1', label: 'Download', isAlbum: true),
    WatchedFolder(id: '2', label: 'WhatsApp Images', isAlbum: true),
    WatchedFolder(id: '3', label: 'Documents/Sounds', isAlbum: false),
  ],
);

class _AndroidSharer extends FileSharer {
  @override
  bool get canTargetWhatsApp => true;
}

class _AndroidMedia extends PublicMedia {
  @override
  bool get supported => true;
}

final _boards = [
  Board(id: 'work', name: 'Work chat', createdAt: DateTime(2026)),
  Board(id: 'family', name: 'Family group', createdAt: DateTime(2026)),
  Board(id: 'reactions', name: 'Reactions', createdAt: DateTime(2026)),
  Board(id: 'classics', name: 'Classics', createdAt: DateTime(2026)),
];

Meme _picture(int n, String title, List<String> tags, [List<String>? boards]) {
  final name = n.toString().padLeft(2, '0');
  return Meme(
    id: 'p$name',
    type: MemeType.image,
    title: title,
    fileName: '$name.png',
    // Later samples are newer, so they come first in the vault.
    createdAt: DateTime(2026, 6, 1, 12, n),
    tags: tags,
    boardIds: boards ?? const [],
  );
}

Meme _video(int n, String title, List<String> tags) {
  final name = n.toString().padLeft(2, '0');
  return Meme(
    id: 'v$name',
    type: MemeType.video,
    title: title,
    fileName: 'v$name.mp4',
    thumbnailName: '$name.png',
    createdAt: DateTime(2026, 6, 1, 12, n),
    tags: tags,
  );
}

Meme _sound(int n, String title, List<String> tags) => Meme(
  id: 's$n',
  type: MemeType.audio,
  title: title,
  fileName: 's$n.mp3',
  createdAt: DateTime(2026, 5, 1, 12, n),
  tags: tags,
  boardIds: const ['reactions'],
);

final _memes = [
  _picture(1, 'Build passes first try', ['work', 'wins'], ['work']),
  _picture(2, 'Works on my machine', ['work', 'reaction'], ['work']),
  _video(3, 'Monday again', ['mood', 'reaction']),
  _picture(4, 'One more episode', ['mood'], ['family']),
  _picture(5, 'No thoughts just vibes', ['mood', 'reaction'], ['reactions']),
  _picture(6, 'What deadline', ['work', 'reaction'], ['work', 'reactions']),
  _picture(7, 'Explaining my folders', ['work'], ['classics']),
  _video(8, 'Motivation not found', ['mood', 'reaction']),
  _picture(9, 'Send snacks', ['food', 'reaction'], ['family']),
  _picture(10, 'Friday deploy', ['work', 'classic'], ['work', 'classics']),
  _picture(11, 'I saved it somewhere', ['mood', 'classic'], ['classics']),
  _picture(12, 'Low battery high hopes', ['mood'], ['reactions']),
  _sound(1, 'Bruh', ['reaction']),
  _sound(2, 'Vine boom', ['reaction', 'classic']),
  _sound(3, 'Sad trombone', ['reaction']),
  _sound(4, 'Airhorn', ['wins']),
  _sound(5, 'Record scratch', ['reaction']),
  _sound(6, 'Crickets', ['mood']),
  _sound(7, 'Ta-da', ['wins']),
  _sound(8, 'Drum roll', ['classic']),
  _sound(9, 'Wow', ['reaction']),
];

/// Text is drawn as blocks in tests unless the fonts are loaded by hand.
Future<void> _loadFonts() async {
  Future<ByteData> read(String path) async =>
      ByteData.sublistView(await File(path).readAsBytes());

  final uncut = FontLoader('UncutSans')
    ..addFont(read('assets/fonts/UncutSans-Variable.ttf'));
  await uncut.load();

  final flutterRoot = Platform.environment['FLUTTER_ROOT']!;
  final icons = FontLoader('MaterialIcons')
    ..addFont(
      read(
        '$flutterRoot/bin/cache/artifacts/material_fonts/'
        'MaterialIcons-Regular.otf',
      ),
    );
  await icons.load();
}

void main() {
  setUpAll(() async {
    await _loadFonts();
    await Directory(_output).create(recursive: true);
  });

  /// Starts the app on a phone-sized screen with the sample vault.
  Future<void> launch(WidgetTester tester, Appearance appearance) async {
    tester.view.physicalSize = _pixels;
    tester.view.devicePixelRatio = _pixelRatio;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libraryRepositoryProvider.overrideWithValue(
            InMemoryLibraryRepository(memes: _memes, boards: _boards),
          ),
          mediaStoreProvider.overrideWithValue(SampleMediaStore()),
          // The app as it is on an Android phone, where every way of
          // sending is on offer; this test runs on a desktop.
          autoImportStoreProvider.overrideWithValue(
            InMemoryAutoImportStore(_watched),
          ),
          watchedFolderAccessProvider.overrideWithValue(
            const _WatchableFolders(),
          ),
          stickerPackStoreProvider.overrideWithValue(const _SamplePacks()),
          fileSharerProvider.overrideWithValue(_AndroidSharer()),
          publicMediaProvider.overrideWithValue(_AndroidMedia()),
          soundOutputProvider.overrideWithValue(SilentSoundOutput()),
          settingsStoreProvider.overrideWithValue(
            InMemorySettingsStore(
              AppSettings(
                onboarded: true,
                appearance: appearance,
                // Backed up a moment ago, so the Vault opens without its
                // "needs attention" rows.
                backupFolder: const BackupFolder(
                  id: 'folder',
                  label: 'Documents/Memizer',
                ),
                lastBackupAt: DateTime(2027),
              ),
            ),
          ),
          installedVersionProvider.overrideWithValue(
            const AppVersion([1, 1, 0]),
          ),
          updateFeedProvider.overrideWithValue(const FakeUpdateFeed('1.1.0')),
        ],
        child: RepaintBoundary(key: _boundary, child: const MemizerApp()),
      ),
    );
    await settle(tester);
  }

  /// Saves what is on screen as `docs/screenshots/<name>.png`.
  Future<void> capture(WidgetTester tester, String name) async {
    await settle(tester);
    await tester.runAsync(() async {
      final boundary =
          _boundary.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: _pixelRatio);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('$_output/$name.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
    });
  }

  // Every icon in the set with its name, light beside dark: docs/icons.png.
  testWidgets('icon specimen sheet', (tester) async {
    tester.view.physicalSize = const Size(2400, 1100);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    Widget sheet(ThemeData theme) => Expanded(
      child: Theme(
        data: theme,
        child: Builder(
          builder: (context) => ColoredBox(
            color: context.colorTokens.canvasWhite,
            child: Padding(
              padding: AppSpacing.allXl,
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.lg,
                children: [
                  for (final (name, glyph) in DuoIcons.all)
                    SizedBox(
                      width: 72,
                      child: Column(
                        spacing: AppSpacing.sm,
                        children: [
                          DuoIcon(
                            glyph,
                            size: 32,
                            color: context.colorTokens.starkPrimary,
                          ),
                          Text(
                            name,
                            style: context.text.bodySmall?.copyWith(
                              color: context.colorTokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          key: _boundary,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [sheet(AppTheme.light()), sheet(AppTheme.dark())],
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      final boundary =
          _boundary.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('docs/icons.png').writeAsBytes(bytes!.buffer.asUint8List());
    });
  });

  for (final appearance in [Appearance.light, Appearance.dark]) {
    final mode = appearance.name;

    testWidgets('screens, $mode', (tester) async {
      await launch(tester, appearance);
      await capture(tester, 'vault-$mode');

      await tester.tap(find.text('TAGS'));
      await capture(tester, 'tags-$mode');

      await tester.tap(find.text('SOUNDS'));
      await settle(tester);
      // One pad playing, to show what that looks like.
      await tester.tap(find.bySemanticsLabel('Play Vine boom'));
      await capture(tester, 'sounds-$mode');

      await tester.tap(find.text('BOARDS'));
      await capture(tester, 'boards-$mode');

      await tester.tap(find.text('Sticker packs'));
      await settle(tester);
      await tester.tap(find.text('Moods'));
      await capture(tester, 'stickers-$mode');
      await tester.pageBack();
      await settle(tester);
      await tester.pageBack();
      await settle(tester);

      await tester.tap(find.byTooltip('Settings'));
      await capture(tester, 'settings-$mode');
      await tester.tap(find.text('Auto-import'));
      await capture(tester, 'auto-import-$mode');
      await tester.pageBack();
      await settle(tester);
      await tester.pageBack();
      await settle(tester);

      await tester.tap(find.byTooltip('Search'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'work');
      await capture(tester, 'search-$mode');
      await tester.pageBack();
      await settle(tester);

      await tester.tap(find.text('VAULT'));
      await settle(tester);
      // Decoded ahead of time: the full-size picture on the meme page
      // takes longer to load than `settle` waits.
      final picture = FileImage(SampleMediaStore().file('05.png'));
      await tester.runAsync(
        () =>
            precacheImage(picture, tester.element(find.byType(Scaffold).first)),
      );
      await tester.tap(find.bySemanticsLabel('No thoughts just vibes'));
      await capture(tester, 'meme-$mode');
    });
  }
}

/// Lets real file reads (the sample pictures) finish, which a widget test's
/// fake clock never does on its own, then draws the result.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 120)),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }
}
