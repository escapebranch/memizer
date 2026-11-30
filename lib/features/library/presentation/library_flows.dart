import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/dialogs.dart';
import '../../settings/application/settings_controller.dart';
import '../application/auto_backup.dart';
import '../application/library_backup.dart';
import '../application/library_providers.dart';
import '../application/meme_library.dart';
import '../application/sound_player.dart';
import '../data/backup_folder_access.dart';
import '../data/device_gallery.dart';
import '../domain/meme.dart';
import 'gallery_picker_page.dart';
import 'meme_detail_page.dart';

// User-facing flows that span a picker or dialog, a use case, and feedback.
// Each reads what it needs from `ref` up front, because the widget that
// started the flow may be gone by the time an await returns.

enum _ImportSource { gallery, files }

/// Lets the user pick files and puts them in the vault, optionally filing
/// them under [boardId]. A single imported meme is opened right away so it
/// can be titled and tagged.
///
/// With "remove originals" on, gallery picks go through the in-app gallery
/// picker and their originals are then removed from the gallery. Otherwise —
/// setting off, or photo access refused — the system photo picker is used
/// and originals stay where they are.
Future<void> importMemes(
  BuildContext context,
  WidgetRef ref, {
  String? boardId,
}) async {
  final picker = ref.read(mediaPickerProvider);
  final gallery = ref.read(deviceGalleryProvider);
  final library = ref.read(memeLibraryProvider);
  final removeOriginals = ref.read(settingsProvider).removeOriginals;

  final source = await showModalBottomSheet<_ImportSource>(
    context: context,
    builder: (context) => const _ImportSourceSheet(),
  );
  if (source == null || !context.mounted) return;

  try {
    // Which gallery item each picked path came from; empty unless originals
    // are to be removed.
    var origins = <String, GalleryItem>{};
    final List<String> paths;
    if (source == _ImportSource.files) {
      paths = await picker.pickFiles();
    } else if (removeOriginals && await gallery.requestAccess()) {
      if (!context.mounted) return;
      origins = await _pickFromGallery(context, gallery);
      paths = origins.keys.toList();
    } else {
      paths = await picker.pickFromGallery();
    }
    if (paths.isEmpty) return;

    if (context.mounted) showMessage(context, 'Importing…');
    final result = await library.importFiles(paths, boardId: boardId);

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
          ? 'Everything in this backup is already here'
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
    message: 'Removed from Memizer for good. This cannot be undone.',
    action: 'Delete',
  );
  if (!confirmed) return false;

  if (memes.any((meme) => meme.id == playingId)) await player.stop();
  for (final meme in memes) {
    await library.delete(meme);
  }
  return true;
}

/// Where [context]'s widget sits on screen; anchors the share popover.
Rect? _globalRect(BuildContext context) {
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.hasSize) return null;
  return box.localToGlobal(Offset.zero) & box.size;
}

class _ImportSourceSheet extends StatelessWidget {
  const _ImportSourceSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: .min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Photos & videos'),
            subtitle: const Text('Pick from your gallery'),
            onTap: () => Navigator.pop(context, _ImportSource.gallery),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.folder_open_rounded),
            title: const Text('Files'),
            subtitle: const Text('Sounds, GIFs and anything in your files'),
            onTap: () => Navigator.pop(context, _ImportSource.files),
          ),
        ],
      ),
    );
  }
}
