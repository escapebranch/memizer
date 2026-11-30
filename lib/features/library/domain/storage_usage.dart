import 'package:flutter/foundation.dart';

import 'meme.dart';

/// How much disk space the vault's media takes, split by media type.
@immutable
class StorageUsage {
  const StorageUsage({required this.bytesByType, required this.countByType});

  /// Bytes on disk per type. A video's thumbnail counts towards videos.
  final Map<MemeType, int> bytesByType;

  /// Number of memes per type.
  final Map<MemeType, int> countByType;

  int bytesOf(MemeType type) => bytesByType[type] ?? 0;

  int countOf(MemeType type) => countByType[type] ?? 0;

  int get totalBytes => bytesByType.values.fold(0, (sum, bytes) => sum + bytes);

  int get totalCount => countByType.values.fold(0, (sum, count) => sum + count);
}
