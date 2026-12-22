import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/duo_icon.dart';
import '../../settings/application/settings_controller.dart';
import '../application/auto_backup.dart';
import '../application/board_stickers.dart';
import '../application/library_backup.dart';
import '../application/library_providers.dart';
import '../application/meme_library.dart';
import '../application/sound_player.dart';
import '../application/sticker_exporter.dart';
import '../data/backup_folder_access.dart';
import '../data/device_gallery.dart';
import '../data/media_management.dart';
import '../data/public_media.dart';
import '../domain/board.dart';
import '../domain/meme.dart';
import '../domain/meme_filter.dart';
import '../domain/sticker_pack.dart';
import 'gallery_picker_page.dart';
import 'meme_detail_page.dart';
import 'vault_picker_page.dart';

// User-facing flows that span a picker or dialog, a use case, and feedback.
// Each reads what it needs from `ref` up front, because the widget that
// started the flow may be gone by the time an await returns.

/// Where an import can take its memes from; `vault` only when adding to a
/// board.
enum _ImportSource { gallery, files, vault }

/// Lets the user pick files and puts them in the vault, optionally linking
/// them to the board [boardId]. From a board, memes already in the vault
/// can be picked instead, which only links them. A single imported meme is opened right away so it
/// can be titled and tagged.
///
/// With "remove originals" on, gallery picks go through the in-app gallery
/// picker and their originals are then removed from the gallery. Otherwise —
/// setting off, or photo access refused — the system photo picker is used
/// and originals stay where they are.
///
/// Files picked through the file browser are tracked instead, where the
/// platform allows: the user is asked once whether to remove them, and any
/// that stay are listed on the Originals page.
Future<void> importMemes(
  BuildContext context,
  WidgetRef ref, {
  String? boardId,
}) async {
  final picker = ref.read(mediaPickerProvider);
  final gallery = ref.read(deviceGalleryProvider);
  final library = ref.read(memeLibraryProvider);
  final originals = ref.read(originalsAccessProvider);
  final removeOriginals = ref.read(settingsProvider).removeOriginals;
  final mediaManagement = ref.read(mediaManagementProvider);

  final source = await showModalBottomSheet<_ImportSource>(
    context: context,
    builder: (context) => _ImportSourceSheet(fromBoard: boardId != null),
  );
  if (source == null || !context.mounted) return;

  if (source == _ImportSource.vault) {
    final board = ref.read(boardProvider(boardId!));
    if (board == null) return;
    final picked = await Navigator.push(
      context,
      VaultPickerPage.route(
        title: 'Add to ${board.name}',
        hideBoardId: board.id,
      ),
    );
    if (picked == null || picked.isEmpty) return;
    await library.addToBoard(picked, board);
    if (context.mounted) {
      showMessage(context, '${_count(picked.length)} added to "${board.name}"');
    }
    return;
  }

  try {
    // Which gallery item each picked path came from; empty unless originals
    // are to be removed.
    var origins = <String, GalleryItem>{};
    // Where each file-browser pick can later be removed from.
    var locations = <String, String>{};
    final List<String> paths;
    if (source == _ImportSource.files) {
      final picked = await picker.pickFiles(trackOriginals: removeOriginals);
      paths = picked.keys.toList();
      locations = {
        for (final MapEntry(key: path, value: location) in picked.entries)
          path: ?location,
      };
    } else if (removeOriginals && await gallery.requestAccess()) {
      if (!context.mounted) return;
      origins = await _pickFromGallery(context, gallery);
      paths = origins.keys.toList();
    } else {
      paths = await picker.pickFromGallery();
    }
    if (paths.isEmpty) return;

    if (context.mounted) showMessage(context, 'Importing…');
    final result = await library.importFiles(
      paths,
      boardId: boardId,
      originals: locations,
    );
    // Picks that were not imported will never be removed; hand back the
    // permission taken for them.
    for (final MapEntry(key: path, value: location) in locations.entries) {
      if (!result.importedPaths.contains(path)) {
        await originals.release(location);
      }
    }

    // Only originals whose copy is confirmed in the vault are offered up.
    final removed = await gallery.delete([
      for (final MapEntry(key: path, value: item) in origins.entries)
        if (result.importedPaths.contains(path)) item,
    ]);
    await picker.discardTemporaryCopies(paths);

    if (!context.mounted) return;
    showMessage(
      context,
      [
        _describe(result),
        if (origins.isNotEmpty)
          removed == 0 ? 'originals kept' : 'removed from gallery',
      ].join(' · '),
    );
    final tracked = [
      for (final meme in result.imported)
        if (meme.originalLocation != null) meme,
    ];
    if (tracked.isNotEmpty) {
      // Having allowed deleting without asking, the user is not asked here
      // either.
      final silent = await mediaManagement.status() == SilentDelete.granted;
      if (!context.mounted) return;
      await removeOriginalsOf(context, ref, tracked, ask: !silent);
    }
    if (!context.mounted) return;

    if (result.imported case [final meme]) {
      await Navigator.push(
        context,
        MemeDetailPage.route(among: [meme], open: meme),
      );
    }
  } on Exception catch (error) {
    if (context.mounted) showMessage(context, 'Import failed. $error');
  }
}

/// Opens the in-app gallery picker and resolves each pick to a readable
/// file. Items that cannot be read are left out.
Future<Map<String, GalleryItem>> _pickFromGallery(
  BuildContext context,
  DeviceGallery gallery,
) async {
  final picked = await Navigator.push(context, GalleryPickerPage.route());
  return {
    for (final item in picked ?? const <GalleryItem>[])
      ?await gallery.filePath(item): item,
  };
}

/// What an import did, as one line for the user.
String _describe(ImportResult result) {
  final count = result.imported.length;
  return [
    switch (count) {
      0 => 'Nothing imported',
      1 => '1 meme imported',
      _ => '$count memes imported',
    },
    if (result.duplicates > 0) '${result.duplicates} already in your vault',
    if (result.skipped > 0) '${result.skipped} unsupported skipped',
  ].join(' · ');
}

/// Lets the user choose where automatic backups are kept, then takes the
/// first backup straight away so the folder is never left empty.
Future<void> chooseBackupFolder(BuildContext context, WidgetRef ref) async {
  final access = ref.read(backupFolderAccessProvider);
  final settings = ref.read(settingsProvider.notifier);
  final backup = ref.read(autoBackupProvider.notifier);

  try {
    final folder = await access.pick();
    if (folder == null) return;
    await settings.setBackupFolder(folder);
    await backup.run();
  } on BackupFolderLostException {
    if (context.mounted) {
      showMessage(context, 'That folder cannot be used. Choose another.');
    }
  } on Exception catch (error) {
    if (context.mounted) {
      showMessage(context, 'Could not use that folder. $error');
    }
  }
}

/// Packs the whole vault into a zip and opens the share sheet for it.
Future<void> exportLibrary(BuildContext context, WidgetRef ref) async {
  final backup = ref.read(libraryBackupProvider);
  final sharer = ref.read(fileSharerProvider);
  final origin = _globalRect(context);

  showMessage(context, 'Preparing backup…');
  try {
    final directory = await ref.read(temporaryDirectoryProvider.future);
    final file = await backup.export(directory);
    await sharer.share(file, origin: origin);
  } on Exception catch (error) {
    if (context.mounted) showMessage(context, 'Export failed. $error');
  }
}

/// Lets the user pick a backup zip and merges it into the vault.
Future<void> restoreLibrary(BuildContext context, WidgetRef ref) async {
  final picker = ref.read(mediaPickerProvider);
  final backup = ref.read(libraryBackupProvider);
  final library = ref.read(memeLibraryProvider);

  try {
    final path = await picker.pickBackup();
    if (path == null) return;

    if (context.mounted) showMessage(context, 'Restoring…');
    final added = await backup.restore(path);
    await picker.discardTemporaryCopies([path]);
    // Backups made before duplicate detection carry no content hashes.
    await library.indexContent();

    if (!context.mounted) return;
    showMessage(
      context,
      added == 0
          ? 'Already in your vault'
          : 'Restored $added ${added == 1 ? 'meme' : 'memes'}',
    );
  } on BackupFormatException catch (error) {
    if (context.mounted) showMessage(context, error.message);
  } on Exception catch (error) {
    if (context.mounted) showMessage(context, 'Restore failed. $error');
  }
}

/// Opens the share sheet for [meme]'s media file.
Future<void> shareMeme(BuildContext context, WidgetRef ref, Meme meme) async {
  final file = ref.read(mediaStoreProvider).file(meme.fileName);
  try {
    await ref
        .read(fileSharerProvider)
        .share(file, origin: _globalRect(context));
  } on Exception catch (error) {
    if (context.mounted) showMessage(context, 'Could not share. $error');
  }
}

/// Opens WhatsApp with [meme]'s media file attached.
Future<void> sendMemeToWhatsApp(
  BuildContext context,
  WidgetRef ref,
  Meme meme,
) async {
  final file = ref.read(mediaStoreProvider).file(meme.fileName);
  try {
    final opened = await ref.read(fileSharerProvider).shareToWhatsApp(file);
    if (!opened && context.mounted) {
      showMessage(context, 'WhatsApp is not installed');
    }
  } on Exception catch (error) {
    if (context.mounted) {
      showMessage(context, 'Could not open WhatsApp. $error');
    }
  }
}

/// Puts [meme]'s media file on the clipboard.
Future<void> copyMeme(BuildContext context, WidgetRef ref, Meme meme) async {
  final file = ref.read(mediaStoreProvider).file(meme.fileName);
  try {
    final confirmedBySystem = await ref.read(fileSharerProvider).copy(file);
    if (!confirmedBySystem && context.mounted) showMessage(context, 'Copied');
  } on Exception catch (error) {
    if (context.mounted) showMessage(context, 'Could not copy. $error');
  }
}

/// How long a meme shown in the gallery stays there.
const _galleryVisit = Duration(minutes: 5);

/// Puts a copy of [meme] in the phone's gallery for a few minutes, for apps
/// that can only attach what is in the gallery. The copy removes itself.
Future<void> showInGallery(
  BuildContext context,
  WidgetRef ref,
  Meme meme,
) async {
  final publicMedia = ref.read(publicMediaProvider);
  final file = ref.read(mediaStoreProvider).file(meme.fileName);
  try {
    final where = await publicMedia.saveToGallery(
      file,
      name: meme.exportName,
      keepFor: _galleryVisit,
    );
    if (!context.mounted) return;
    showMessage(
      context,
      'In your gallery for ${_galleryVisit.inMinutes} minutes · $where',
    );
  } on Exception catch (error) {
    if (context.mounted) showMessage(context, 'Could not do that. $error');
  }
}

/// Where memes moved out of the vault can go.
enum _MoveTarget { gallery, folder }

/// Moves [memes] out of the vault, to the gallery or a folder the user
/// picks: each is saved there first and only then deleted here. Returns
/// whether anything was attempted.
Future<bool> moveOutOfVault(
  BuildContext context,
  WidgetRef ref,
  List<Meme> memes,
) async {
  final library = ref.read(memeLibraryProvider);
  final publicMedia = ref.read(publicMediaProvider);
  final player = ref.read(soundPlayerProvider.notifier);
  final playingId = ref.read(soundPlayerProvider);

  final target = await showModalBottomSheet<_MoveTarget>(
    context: context,
    builder: (context) => const _MoveTargetSheet(),
  );
  if (target == null) return false;

  ExportFolder? folder;
  if (target == _MoveTarget.folder) {
    folder = await publicMedia.pickFolder();
    if (folder == null) return false;
  }
  if (!context.mounted) return false;

  final destination = folder?.label ?? 'your gallery';
  final confirmed = await confirm(
    context,
    title: memes.length == 1
        ? 'Move this meme out?'
        : 'Move ${memes.length} memes out?',
    message:
        'Saved to $destination, then removed here. '
        'Titles, tags and boards are not kept.',
    action: 'Move out',
  );
  if (!confirmed) return false;

  if (memes.any((meme) => meme.id == playingId)) await player.stop();
  final moved = await library.moveOut(
    memes,
    (meme, file) => folder == null
        ? publicMedia.saveToGallery(file, name: meme.exportName)
        : publicMedia.saveToFolder(folder, file, name: meme.exportName),
  );

  if (!context.mounted) return true;
  final stayed = memes.length - moved.length;
  showMessage(
    context,
    [
      if (moved.isNotEmpty) '${_count(moved.length)} moved to $destination',
      if (stayed > 0) '$stayed could not be saved',
    ].join(' · '),
  );
  return true;
}

/// Lets the user pick a board and puts [memes] on it. Returns whether they
/// were added.
Future<bool> addToBoard(
  BuildContext context,
  WidgetRef ref,
  List<Meme> memes,
) async {
  final library = ref.read(memeLibraryProvider);
  final boards = await ref.read(boardsProvider.future);
  if (!context.mounted) return false;
  if (boards.isEmpty) {
    showMessage(context, 'No boards yet. Make one on the Boards tab.');
    return false;
  }

  final board = await showModalBottomSheet<Board>(
    context: context,
    builder: (context) => _BoardSheet(boards: boards),
  );
  if (board == null) return false;

  await library.addToBoard(memes, board);
  if (context.mounted) {
    showMessage(context, '${_count(memes.length)} added to "${board.name}"');
  }
  return true;
}

/// Takes [memes] off [board]; they stay in the vault. No confirmation: it
/// loses nothing and is undone by adding them back.
Future<bool> removeFromBoard(
  BuildContext context,
  WidgetRef ref,
  List<Meme> memes,
  Board board,
) async {
  await ref.read(memeLibraryProvider).removeFromBoard(memes, board);
  if (context.mounted) {
    showMessage(
      context,
      '${_count(memes.length)} removed from "${board.name}"',
    );
  }
  return true;
}

/// `1 meme`, `3 memes`.
String _count(int memes) => memes == 1 ? '1 meme' : '$memes memes';

/// Deletes [memes] after confirmation. Returns whether they were deleted.
Future<bool> deleteMemes(
  BuildContext context,
  WidgetRef ref,
  List<Meme> memes,
) async {
  final library = ref.read(memeLibraryProvider);
  final player = ref.read(soundPlayerProvider.notifier);
  final playingId = ref.read(soundPlayerProvider);

  final confirmed = await confirm(
    context,
    title: memes.length == 1
        ? 'Delete this meme?'
        : 'Delete ${memes.length} memes?',
    message: 'This cannot be undone.',
    action: 'Delete',
  );
  if (!confirmed) return false;

  if (memes.any((meme) => meme.id == playingId)) await player.stop();
  for (final meme in memes) {
    await library.delete(meme);
  }
  return true;
}

/// Deletes the files [memes] were imported from, from wherever they were
/// picked — after asking, unless [ask] is false. Declining leaves them
/// listed on the Originals page. Returns whether the user went ahead.
Future<bool> removeOriginalsOf(
  BuildContext context,
  WidgetRef ref,
  List<Meme> memes, {
  bool ask = true,
}) async {
  final library = ref.read(memeLibraryProvider);
  final count = memes.length;

  final confirmed =
      !ask ||
      await confirm(
        context,
        title: count == 1 ? 'Remove the original?' : 'Remove $count originals?',
        message: count == 1
            ? 'Your vault keeps its copy. The file you picked is deleted.'
            : 'Your vault keeps its copies. The files you picked are deleted.',
        action: 'Remove',
      );
  if (!confirmed) return false;

  final removed = await library.removeOriginals(memes);
  if (!context.mounted) return true;
  final refused = count - removed;
  showMessage(
    context,
    [
      if (removed > 0)
        removed == 1 ? '1 original removed' : '$removed originals removed',
      if (refused > 0) '$refused could not be removed',
    ].join(' · '),
  );
  return true;
}

/// Stops tracking the originals of [memes]; the files stay where they are.
Future<void> keepOriginalsOf(
  BuildContext context,
  WidgetRef ref,
  List<Meme> memes,
) async {
  await ref.read(memeLibraryProvider).keepOriginals(memes);
  if (!context.mounted) return;
  showMessage(
    context,
    memes.length == 1 ? '1 original kept' : '${memes.length} originals kept',
  );
}

/// Where [context]'s widget sits on screen; anchors the share popover.
Rect? _globalRect(BuildContext context) {
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.hasSize) return null;
  return box.localToGlobal(Offset.zero) & box.size;
}

class _ImportSourceSheet extends StatelessWidget {
  const _ImportSourceSheet({required this.fromBoard});

  /// Adds the option to link memes that are already in the vault.
  final bool fromBoard;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: .min,
        children: [
          if (fromBoard) ...[
            ListTile(
              leading: const DuoIcon(DuoIcons.vault),
              title: const Text('From your vault'),
              subtitle: const Text('Add memes you already have'),
              onTap: () => Navigator.pop(context, _ImportSource.vault),
            ),
            const Divider(),
          ],
          ListTile(
            leading: const DuoIcon(DuoIcons.photos),
            title: const Text('Photos & videos'),
            subtitle: const Text('Pick from your gallery'),
            onTap: () => Navigator.pop(context, _ImportSource.gallery),
          ),
          const Divider(),
          ListTile(
            leading: const DuoIcon(DuoIcons.board),
            title: const Text('Files'),
            subtitle: const Text('Sounds, GIFs and anything in your files'),
            onTap: () => Navigator.pop(context, _ImportSource.files),
          ),
        ],
      ),
    );
  }
}

class _MoveTargetSheet extends StatelessWidget {
  const _MoveTargetSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: .min,
        children: [
          ListTile(
            leading: const DuoIcon(DuoIcons.photos),
            title: const Text('To your gallery'),
            subtitle: const Text('Photos, videos and music, under Memizer'),
            onTap: () => Navigator.pop(context, _MoveTarget.gallery),
          ),
          const Divider(),
          ListTile(
            leading: const DuoIcon(DuoIcons.board),
            title: const Text('To a folder'),
            subtitle: const Text('Anywhere you choose'),
            onTap: () => Navigator.pop(context, _MoveTarget.folder),
          ),
        ],
      ),
    );
  }
}

class _BoardSheet extends StatelessWidget {
  const _BoardSheet({required this.boards});

  final List<Board> boards;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: boards.length,
        separatorBuilder: (context, _) => const Divider(),
        itemBuilder: (context, index) => ListTile(
          leading: const DuoIcon(DuoIcons.board),
          title: Text(boards[index].name),
          onTap: () => Navigator.pop(context, boards[index]),
        ),
      ),
    );
  }
}

/// Makes [board]'s pictures into a WhatsApp sticker pack and hands it to
/// WhatsApp, which asks the user to confirm. Doing it again updates the
/// pack.
Future<void> sendBoardAsStickers(
  BuildContext context,
  WidgetRef ref,
  Board board,
) async {
  final stickers = ref.read(boardStickersProvider);
  final memes = MemeFilter(boardId: board.id)
      .apply(ref.read(memesProvider).value ?? const <Meme>[]);

  showMessage(context, 'Making stickers…');
  final String message;
  try {
    message = switch (await stickers.send(board, memes)) {
      BoardStickersOutcome.added => 'Added to WhatsApp',
      BoardStickersOutcome.cancelled => 'Not added',
      BoardStickersOutcome.tooFewPictures =>
        'A sticker pack needs ${StickerPackRules.minStickers} pictures '
            'or more',
      BoardStickersOutcome.whatsAppMissing => 'WhatsApp is not installed',
    };
  } on StickerPackException catch (error) {
    if (!context.mounted) return;
    showMessage(context, switch (error.failure) {
      StickerFailure.tooManyPacks =>
        'WhatsApp allows ten packs. Remove one first.',
      StickerFailure.rejected => 'WhatsApp did not accept the pack',
      StickerFailure.failed => 'Could not make the stickers',
    });
    return;
  }
  ref.invalidate(boardHasStickersProvider(board.id));
  if (context.mounted) showMessage(context, message);
}

/// Deletes the sticker pack made from [board]. WhatsApp then drops it too.
Future<void> removeBoardStickers(
  BuildContext context,
  WidgetRef ref,
  Board board,
) async {
  await ref.read(boardStickersProvider).remove(board);
  ref.invalidate(boardHasStickersProvider(board.id));
  if (context.mounted) showMessage(context, 'Sticker pack removed');
}

/// The board that single stickers are collected on. An ordinary board: it
/// can be renamed or emptied like any other, and a new one is started if it
/// is gone.
const _stickerBoardName = 'Stickers';

/// Adds one picture to WhatsApp's stickers. WhatsApp takes stickers only
/// as packs of three or more, so the picture joins a board called
/// "Stickers" and that board's pack is made or updated; until the board has
/// enough pictures, the message says how many are missing.
Future<void> sendMemeAsSticker(
  BuildContext context,
  WidgetRef ref,
  Meme meme,
) async {
  final library = ref.read(memeLibraryProvider);
  final stickers = ref.read(boardStickersProvider);
  final boards = await ref.read(boardsProvider.future);
  final vault = ref.read(memesProvider).value ?? const <Meme>[];

  final board =
      boards.where((board) => board.name == _stickerBoardName).firstOrNull ??
      await library.createBoard(_stickerBoardName);
  await library.addToBoard([meme], board);

  // Counted here rather than re-read: the vault's stream has not yet
  // delivered the change just made.
  final onBoard = [
    ...MemeFilter(boardId: board.id).apply(vault),
    if (!meme.boardIds.contains(board.id)) meme,
  ];
  final missing =
      StickerPackRules.minStickers - stickerCandidates(onBoard).length;
  if (missing > 0) {
    if (context.mounted) {
      showMessage(
        context,
        'On your Stickers board. $missing more to make a pack.',
      );
    }
    return;
  }

  final String message;
  try {
    message = switch (await stickers.send(board, onBoard)) {
      BoardStickersOutcome.added => 'Added to WhatsApp',
      BoardStickersOutcome.cancelled => 'On your Stickers board',
      BoardStickersOutcome.tooFewPictures =>
        'On your Stickers board. More pictures are needed for a pack.',
      BoardStickersOutcome.whatsAppMissing => 'WhatsApp is not installed',
    };
  } on StickerPackException catch (error) {
    if (!context.mounted) return;
    showMessage(context, switch (error.failure) {
      StickerFailure.tooManyPacks =>
        'WhatsApp allows ten packs. Remove one first.',
      StickerFailure.rejected => 'WhatsApp did not accept the pack',
      StickerFailure.failed => 'Could not make the sticker',
    });
    return;
  }
  ref.invalidate(boardHasStickersProvider(board.id));
  if (context.mounted) showMessage(context, message);
}
