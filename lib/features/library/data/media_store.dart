import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

/// The app-private directory where imported media lives.
///
/// Files are copied in, so the vault never depends on — or touches — the
/// user's gallery. Everything is addressed by bare file name.
class MediaStore {
  MediaStore(this._root);

  final Directory _root;

  File file(String name) => File(p.join(_root.path, name));

  /// Copies [sourcePath] into the store as `<id><extension>` and returns the
  /// new file's name.
  Future<String> import(String sourcePath, {required String id}) async {
    final name = '$id${p.extension(sourcePath).toLowerCase()}';
    await File(sourcePath).copy(file(name).path);
    return name;
  }

  /// SHA-256 of [name]'s contents as hex, or null if the file is missing.
  /// Streams the file, so a long video is never held in memory.
  Future<String?> hash(String name) async {
    final target = file(name);
    if (!await target.exists()) return null;
    return (await sha256.bind(target.openRead()).first).toString();
  }

  /// Size of [name] in bytes, or 0 if the file is missing.
  Future<int> size(String name) async {
    final target = file(name);
    return await target.exists() ? await target.length() : 0;
  }

  /// Whether [name], a WebP file, holds an animation. The format says so in
  /// its first few bytes.
  Future<bool> isAnimatedWebp(String name) async {
    final target = file(name);
    if (!await target.exists()) return false;
    final start = await target
        .openRead(0, 21)
        .expand((bytes) => bytes)
        .toList();
    return start.length == 21 &&
        String.fromCharCodes(start, 12, 16) == 'VP8X' &&
        start[20] & 0x02 != 0;
  }

  /// Deletes [name] if it exists.
  Future<void> delete(String name) async {
    final target = file(name);
    if (await target.exists()) await target.delete();
  }

  /// Whether [name] is a bare file name, safe to resolve inside the store.
  ///
  /// Names read from a backup are untrusted; this rejects anything that could
  /// point outside the directory, such as `../x` or `/etc/x`.
  static bool isSafeName(String name) =>
      name.isNotEmpty &&
      name != '.' &&
      name != '..' &&
      p.basename(name) == name;
}
