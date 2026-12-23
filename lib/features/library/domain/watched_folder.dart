import 'package:flutter/foundation.dart';

/// A place auto-import looks for new memes.
@immutable
class WatchedFolder {
  const WatchedFolder({
    required this.id,
    required this.label,
    required this.isAlbum,
    this.seen = const {},
  });

  /// What the platform needs to look into it again.
  final String id;

  /// Its name as the user knows it.
  final String label;

  /// A gallery album (photos and videos), rather than a folder on disk.
  final bool isAlbum;

  /// The [WatchedFile.key] of every file already dealt with, including all
  /// that were there when watching began: only later arrivals are imported.
  final Set<String> seen;

  WatchedFolder copyWith({Set<String>? seen}) => WatchedFolder(
    id: id,
    label: label,
    isAlbum: isAlbum,
    seen: seen ?? this.seen,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    'is_album': isAlbum,
    'seen': seen.toList(),
  };

  /// Throws [FormatException] when [json] is not a watched folder.
  factory WatchedFolder.fromJson(Object? json) {
    if (json case {
      'id': final String id,
      'label': final String label,
      'is_album': final bool isAlbum,
      'seen': final List<Object?> seen,
    }) {
      return WatchedFolder(
        id: id,
        label: label,
        isAlbum: isAlbum,
        seen: seen.whereType<String>().toSet(),
      );
    }
    throw FormatException('Not a watched folder', json);
  }
}

/// A file in a [WatchedFolder].
typedef WatchedFile = ({
  /// Names the file for as long as it exists.
  String key,
  String name,

  /// Where the platform can read, or delete, it.
  String location,
});

/// A gallery album that could be watched.
typedef Album = ({String id, String label, int count});
