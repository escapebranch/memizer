import 'dart:io';

import 'package:android_file_picker/android_file_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/meme.dart';

/// The system pickers the user chooses files to import with.
///
/// Both pickers hand back paths the app can read directly. On mobile those
/// are temporary copies the pickers made; see [discardTemporaryCopies].
class DeviceMediaPicker {
  /// Photos and videos, through the system photo picker. Needs no gallery
  /// permission: the app only ever sees what the user selects.
  Future<List<String>> pickFromGallery() async {
    final picked = await ImagePicker().pickMultipleMedia();
    return [for (final file in picked) file.path];
  }

  /// Any supported media, through the system file browser. This is the way
  /// in for sounds.
  ///
  /// Returns each readable copy's path, mapped to where its original sits —
  /// or to null when that is unknown. Originals are only tracked when
  /// [trackOriginals] is set and the platform can do it (Android): the app
  /// then also takes lasting permission to delete each picked file, which
  /// must later be used or released.
  Future<Map<String, String?>> pickFiles({bool trackOriginals = false}) async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: [
        for (final type in MemeType.values) ...type.extensions,
      ],
      androidOptions: trackOriginals
          ? const FilePickerAndroidOptions(
              safOptions: AndroidSAFOptions(
                grant: AndroidSAFGrant.lifetime,
                accessMode: AndroidSAFAccessMode.readWrite,
              ),
            )
          : const AndroidOptions(),
    );
    return {
      for (final file in picked)
        ?file.path: file is AndroidPlatformFile
            ? file.safHandle?.uri.toString()
            : null,
    };
  }

  /// A single backup zip, or null if the user cancelled.
  Future<String?> pickBackup() async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );
    return picked?.path;
  }

  /// Deletes the [paths] that are picker-made copies in the app's temporary
  /// directory, so an import does not leave a second copy of everything.
  ///
  /// Paths anywhere else are the user's own files and are never touched.
  Future<void> discardTemporaryCopies(List<String> paths) async {
    // Both sides are resolved first: platforms reach the same directory
    // through different symlinks (`/data/data` and `/data/user/0` on Android).
    final temporary = await (await getTemporaryDirectory())
        .resolveSymbolicLinks();
    for (final path in paths) {
      try {
        final resolved = await File(path).resolveSymbolicLinks();
        if (p.isWithin(temporary, resolved)) await File(resolved).delete();
      } on FileSystemException {
        // Already gone, or the OS is holding it; the cache is cleared for us.
      }
    }
  }
}
