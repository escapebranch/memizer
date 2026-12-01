import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

/// The kind of media a meme holds. Decided once, from the file extension, at
/// import time.
enum MemeType {
  image('Photos', {'jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp', 'heic', 'heif'}),
  video('Videos', {'mp4', 'mov', 'm4v', 'webm', 'mkv', '3gp', 'avi'}),
  audio('Sounds', {'mp3', 'm4a', 'aac', 'wav', 'ogg', 'opus', 'flac'});

  const MemeType(this.label, this.extensions);

  /// Plural, user-facing name.
  final String label;

  /// Lower-case file extensions, without the dot.
  final Set<String> extensions;

  /// The type for [path], or null when the extension is not supported.
  static MemeType? fromPath(String path) {
    final extension = p.extension(path).toLowerCase();
    if (extension.isEmpty) return null;
    final bare = extension.substring(1);
    for (final type in values) {
      if (type.extensions.contains(bare)) return type;
    }
    return null;
  }
}

/// One item in the vault.
///
/// [fileName] and [thumbnailName] are names inside the app's media directory,
/// never absolute paths: the directory's location can change between launches.
@immutable
class Meme {
  const Meme({
    required this.id,
    required this.type,
    required this.title,
    required this.fileName,
    required this.createdAt,
    this.thumbnailName,
    this.tags = const [],
    this.boardIds = const [],
    this.contentHash,
    this.originalLocation,
  });

  final String id;
  final MemeType type;
  final String title;
  final String fileName;
  final DateTime createdAt;

  /// A still frame for videos. Null for other types, or when none could be made.
  final String? thumbnailName;

  /// Normalized tags; see `parseTags`.
  final List<String> tags;

  /// The boards this meme is on. Empty when it is on none.
  final List<String> boardIds;

  /// SHA-256 of the media file, as hex. Two memes with the same hash hold
  /// byte-identical files. Null until the file has been indexed.
  final String? contentHash;

  /// Where the file this meme was imported from still sits outside the
  /// vault, in whatever form `OriginalsAccess` deletes by. Null when there
  /// is no such file: it was removed, the user chose to keep it, or it was
  /// never reachable. Only meaningful on the device that set it.
  final String? originalLocation;

  /// [originalLocation] is a getter so callers can clear it:
  /// `originalLocation: () => null`.
  Meme copyWith({
    String? title,
    List<String>? tags,
    List<String>? boardIds,
    String? contentHash,
    ValueGetter<String?>? originalLocation,
  }) {
    return Meme(
      id: id,
      type: type,
      title: title ?? this.title,
      fileName: fileName,
      createdAt: createdAt,
      thumbnailName: thumbnailName,
      tags: tags ?? this.tags,
      boardIds: boardIds ?? this.boardIds,
      contentHash: contentHash ?? this.contentHash,
      originalLocation: originalLocation == null
          ? this.originalLocation
          : originalLocation(),
    );
  }

  /// A file name for a copy of this meme that leaves the app: its title,
  /// made safe for any file system, with the media file's extension.
  String get exportName {
    final safe = title
        .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final stem = safe.isEmpty
        ? 'meme'
        : safe.substring(0, safe.length.clamp(0, 80)).trim();
    final dot = fileName.lastIndexOf('.');
    return dot == -1 ? stem : '$stem${fileName.substring(dot)}';
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'type': type.name,
    'title': title,
    'file_name': fileName,
    'thumbnail_name': thumbnailName,
    'tags': tags,
    'board_ids': boardIds,
    'content_hash': contentHash,
    'original_location': originalLocation,
    'created_at': createdAt.millisecondsSinceEpoch,
  };

  /// Throws [FormatException] when [json] is not a valid meme.
  factory Meme.fromJson(Map<String, Object?> json) {
    if (json case {
      'id': final String id,
      'type': final String typeName,
      'title': final String title,
      'file_name': final String fileName,
      'tags': final List<Object?> tags,
      'created_at': final int createdAt,
    }) {
      final type = MemeType.values.asNameMap()[typeName];
      if (type != null) {
        return Meme(
          id: id,
          type: type,
          title: title,
          fileName: fileName,
          createdAt: DateTime.fromMillisecondsSinceEpoch(createdAt),
          thumbnailName: _stringOrNull(json['thumbnail_name']),
          tags: tags.whereType<String>().toList(),
          // Backups from before boards became links carry one `board_id`.
          boardIds: switch (json['board_ids']) {
            final List<Object?> ids => ids.whereType<String>().toList(),
            _ => [?_stringOrNull(json['board_id'])],
          },
          contentHash: _stringOrNull(json['content_hash']),
          originalLocation: _stringOrNull(json['original_location']),
        );
      }
    }
    throw FormatException('Not a valid meme', json);
  }

  @override
  bool operator ==(Object other) =>
      other is Meme &&
      other.id == id &&
      other.type == type &&
      other.title == title &&
      other.fileName == fileName &&
      other.createdAt == createdAt &&
      other.thumbnailName == thumbnailName &&
      listEquals(other.tags, tags) &&
      listEquals(other.boardIds, boardIds) &&
      other.contentHash == contentHash &&
      other.originalLocation == originalLocation;

  @override
  int get hashCode => Object.hash(
    id,
    type,
    title,
    fileName,
    createdAt,
    thumbnailName,
    Object.hashAll(tags),
    Object.hashAll(boardIds),
    contentHash,
  );
}

String? _stringOrNull(Object? value) => value is String ? value : null;
