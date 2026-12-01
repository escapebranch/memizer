import 'dart:io';

import 'package:flutter/services.dart';
import 'package:mime/mime.dart';

/// A folder the user picked to receive files leaving the app.
class ExportFolder {
  const ExportFolder({required this.id, required this.label});

  /// What the platform needs to write into the folder. Opaque to Dart.
  final String id;

  /// The folder as the user knows it, e.g. `Internal storage/Memes`.
  final String label;
}

/// Puts copies of vault media where other apps can see them: the phone's
/// gallery, or a folder of the user's choosing.
///
/// Android only for now, through the app's own platform channel; see
/// `PublicMediaChannel.kt`. iOS offers "Save to Photos" and "Save to Files"
/// in its share sheet, and cannot take a photo back out of the gallery
/// without asking the user each time.
class PublicMedia {
  static const _channel = MethodChannel('memizer/public_media');

  bool get supported => Platform.isAndroid;

  /// Copies [file] into the gallery as [name] and returns where it went,
  /// e.g. `Pictures/Memizer`.
  ///
  /// With [keepFor], the copy is temporary: the platform side deletes it
  /// once that long has passed, whether or not the app is still running.
  Future<String> saveToGallery(
    File file, {
    required String name,
    Duration? keepFor,
  }) async {
    final where = await _channel.invokeMethod<String>('saveToGallery', {
      ..._describe(file, name),
      'keepForSeconds': keepFor?.inSeconds,
    });
    return where ?? 'your gallery';
  }

  /// Opens the system folder picker. Returns null if the user cancels.
  Future<ExportFolder?> pickFolder() async {
    final picked = await _channel.invokeMapMethod<String, String>('pickFolder');
    if (picked case {'id': final id, 'label': final label}) {
      return ExportFolder(id: id, label: label);
    }
    return null;
  }

  /// Copies [file] into [folder] as [name]. If the name is taken the folder
  /// picks a variant; nothing already there is replaced.
  Future<void> saveToFolder(
    ExportFolder folder,
    File file, {
    required String name,
  }) => _channel.invokeMethod<void>('saveToFolder', {
    ..._describe(file, name),
    'folder': folder.id,
  });

  Map<String, Object?> _describe(File file, String name) => {
    'path': file.path,
    'name': name,
    'mimeType': lookupMimeType(file.path) ?? 'application/octet-stream',
  };
}
