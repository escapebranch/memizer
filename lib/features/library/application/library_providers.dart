import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../data/audioplayers_sound_output.dart';
import '../data/backup_folder_access.dart';
import '../data/device_gallery.dart';
import '../data/device_media_picker.dart';
import '../data/device_watched_folders.dart';
import '../data/document_originals_access.dart';
import '../data/file_sharer.dart';
import '../data/incoming_media.dart';
import '../data/media_management.dart';
import '../data/media_store.dart';
import '../data/mlkit_text_extractor.dart';
import '../data/native_video_thumbnailer.dart';
import '../data/public_media.dart';
import '../data/whatsapp_sticker_pack_store.dart';
import '../domain/board.dart';
import '../domain/duplicates.dart';
import '../domain/library_repository.dart';
import '../domain/meme.dart';
import '../domain/storage_usage.dart';
import '../domain/text_extractor.dart';
import 'auto_import.dart';
import 'library_backup.dart';
import 'meme_library.dart';
import 'meme_text_extraction.dart';
import 'originals_access.dart';
import 'sound_output.dart';
import 'sticker_pack_store.dart';
import 'video_thumbnailer.dart';
import 'watched_folder_access.dart';

// ── Infrastructure ──────────────────────────────────────────────────────────
// The first three need async setup (a database, a directory), so `main`
// creates them and overrides these providers. Tests override them with fakes.

final libraryRepositoryProvider = Provider<LibraryRepository>(
  (ref) => throw UnimplementedError('Override libraryRepositoryProvider'),
);

final mediaStoreProvider = Provider<MediaStore>(
  (ref) => throw UnimplementedError('Override mediaStoreProvider'),
);

final autoImportStoreProvider = Provider<AutoImportStore>(
  (ref) => throw UnimplementedError('Override autoImportStoreProvider'),
);

/// Makes the still shown for a video in the grid.
final videoThumbnailerProvider = Provider<VideoThumbnailer>(
  (ref) => NativeVideoThumbnailer(),
);

/// The one audio player behind every sound in the app.
final soundOutputProvider = Provider<SoundOutput>((ref) {
  final output = AudioplayersSoundOutput();
  ref.onDispose(output.dispose);
  return output;
});

/// The system pickers: no permission needed, originals left in place.
final mediaPickerProvider = Provider<DeviceMediaPicker>(
  (ref) => DeviceMediaPicker(),
);

/// The phone's gallery, read directly: needs photo access, and can delete
/// originals after an import.
final deviceGalleryProvider = Provider<DeviceGallery>((ref) => DeviceGallery());

/// Sends media out: share sheet, WhatsApp, clipboard.
final fileSharerProvider = Provider<FileSharer>((ref) => FileSharer());

/// Saves media outside the vault, to the gallery or a chosen folder.
final publicMediaProvider = Provider<PublicMedia>((ref) => PublicMedia());

/// Android's "media management" permission, which lets deletes skip the
/// system prompt.
final mediaManagementProvider = Provider<MediaManagement>(
  (ref) => MediaManagement(),
);

/// Whether originals can be deleted without asking. Invalidate it when the
/// app is resumed: the user changes it on a system screen.
final silentDeleteProvider = FutureProvider<SilentDelete>(
  (ref) => ref.watch(mediaManagementProvider).status(),
);

/// Whether this phone has the permission at all, so the option is worth
/// showing.
final silentDeleteOfferedProvider = Provider<bool>((ref) {
  final status = ref.watch(silentDeleteProvider).value;
  return status != null && status != SilentDelete.unsupported;
});

/// Deletes or releases the originals of files imported through the file
/// browser.
final originalsAccessProvider = Provider<OriginalsAccess>(
  (ref) => DocumentOriginalsAccess(),
);

/// The system folder picker, and writing to the folder chosen for backups.
final folderPickerProvider = Provider<BackupFolderAccess>(
  (ref) => BackupFolderAccess(),
);

/// The user's sticker packs, where WhatsApp can read them.
final stickerPackStoreProvider = Provider<StickerPackStore>(
  (ref) => WhatsAppStickerPackStore(),
);

/// The folders auto-import may look into.
final watchedFolderAccessProvider = Provider<WatchedFolderAccess>(
  (ref) => DeviceWatchedFolders(
    ref.watch(deviceGalleryProvider),
    ref.watch(originalsAccessProvider),
  ),
);

/// Media shared to Memizer by other apps.
final incomingMediaProvider = Provider<IncomingMedia>((ref) => IncomingMedia());

/// Reads text off pictures, on the device.
final textExtractorProvider = Provider<TextExtractor>((ref) {
  final extractor = MlkitTextExtractor();
  ref.onDispose(extractor.dispose);
  return extractor;
});

/// Where short-lived files, such as a backup about to be shared, are written.
final temporaryDirectoryProvider = FutureProvider<Directory>(
  (ref) => getTemporaryDirectory(),
);

// ── Use cases ───────────────────────────────────────────────────────────────

/// Imports, edits, deletes and moves memes: record and files together.
final memeLibraryProvider = Provider<MemeLibrary>(
  (ref) => MemeLibrary(
    ref.watch(libraryRepositoryProvider),
    ref.watch(mediaStoreProvider),
    ref.watch(videoThumbnailerProvider),
    originals: ref.watch(originalsAccessProvider),
  ),
);

/// Writes the vault to a zip and merges one back in.
final libraryBackupProvider = Provider<LibraryBackup>(
  (ref) => LibraryBackup(
    ref.watch(libraryRepositoryProvider),
    ref.watch(mediaStoreProvider),
  ),
);

/// Suggests a title for a picture meme from the text on it.
final memeTextExtractionProvider = Provider<MemeTextExtraction>(
  (ref) => MemeTextExtraction(
    media: ref.watch(mediaStoreProvider),
    extractor: ref.watch(textExtractorProvider),
  ),
);

// ── State the UI watches ────────────────────────────────────────────────────

/// Every meme, newest first.
final memesProvider = StreamProvider<List<Meme>>(
  (ref) => ref.watch(libraryRepositoryProvider).watchMemes(),
);

/// Every board, by name.
final boardsProvider = StreamProvider<List<Board>>(
  (ref) => ref.watch(libraryRepositoryProvider).watchBoards(),
);

/// The meme with the given id, or null once it is deleted (or still loading).
final memeProvider = Provider.autoDispose.family<Meme?, String>((ref, id) {
  final memes = ref.watch(memesProvider).value ?? const [];
  for (final meme in memes) {
    if (meme.id == id) return meme;
  }
  return null;
});

/// The board with the given id, or null once it is deleted (or still loading).
final boardProvider = Provider.autoDispose.family<Board?, String>((ref, id) {
  final boards = ref.watch(boardsProvider).value ?? const [];
  for (final board in boards) {
    if (board.id == id) return board;
  }
  return null;
});

/// How many memes carry each tag in use. Iterates most used first, then
/// alphabetically.
final tagCountsProvider = Provider<Map<String, int>>((ref) {
  final counts = <String, int>{};
  for (final meme in ref.watch(memesProvider).value ?? const <Meme>[]) {
    for (final tag in meme.tags) {
      counts[tag] = (counts[tag] ?? 0) + 1;
    }
  }
  final ordered = counts.keys.toList()
    ..sort((a, b) {
      final byCount = counts[b]!.compareTo(counts[a]!);
      return byCount != 0 ? byCount : a.compareTo(b);
    });
  return {for (final tag in ordered) tag: counts[tag]!};
});

/// Disk space used by the vault. Re-measured whenever the memes change.
final storageUsageProvider = FutureProvider<StorageUsage>((ref) async {
  final memes = await ref.watch(memesProvider.future);
  return ref.watch(memeLibraryProvider).measureStorage(memes);
});

/// Sets of memes that hold byte-identical files; see [findDuplicates].
final duplicateGroupsProvider = Provider<List<List<Meme>>>(
  (ref) => findDuplicates(ref.watch(memesProvider).value ?? const []),
);
