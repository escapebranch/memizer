import 'dart:convert';
import 'dart:io';

import '../application/auto_import.dart';
import '../domain/watched_folder.dart';

/// [AutoImportStore] in a JSON file of its own: the lists of files already
/// seen can grow too long for the platform's preferences.
class JsonAutoImportStore implements AutoImportStore {
  JsonAutoImportStore(this._file);

  final File _file;

  @override
  AutoImportSettings read() {
    try {
      final json = jsonDecode(_file.readAsStringSync());
      if (json case {
        'folders': final List<Object?> folders,
        'remove_originals': final bool removeOriginals,
      }) {
        return AutoImportSettings(
          folders: folders.map(WatchedFolder.fromJson).toList(),
          removeOriginals: removeOriginals,
        );
      }
    } on FileSystemException {
      // Never set up.
    } on FormatException {
      // Damaged. Off is the safe way to start over.
    }
    return const AutoImportSettings();
  }

  @override
  Future<void> write(AutoImportSettings settings) async {
    // Written beside and moved into place, so a crash cannot leave half.
    final draft = File('${_file.path}.new');
    await draft.writeAsString(
      jsonEncode({
        'folders': [for (final folder in settings.folders) folder.toJson()],
        'remove_originals': settings.removeOriginals,
      }),
      flush: true,
    );
    await draft.rename(_file.path);
  }
}
