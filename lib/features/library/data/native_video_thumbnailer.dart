import 'package:fc_native_video_thumbnail/fc_native_video_thumbnail.dart';
import 'package:flutter/services.dart';

import '../application/video_thumbnailer.dart';

/// [VideoThumbnailer] backed by the platform's own video frame extractor.
class NativeVideoThumbnailer implements VideoThumbnailer {
  final _plugin = FcNativeVideoThumbnail();

  /// Large enough for a sharp grid tile on dense screens.
  static const _maxSide = 512;

  @override
  Future<bool> create({
    required String videoPath,
    required String thumbnailPath,
  }) async {
    try {
      return await _plugin.saveThumbnailToFile(
        srcFile: videoPath,
        destFile: thumbnailPath,
        width: _maxSide,
        height: _maxSide,
        format: 'jpeg',
        quality: 80,
      );
    } on PlatformException {
      // Unreadable or unsupported video; the caller falls back to no thumbnail.
      return false;
    }
  }
}
