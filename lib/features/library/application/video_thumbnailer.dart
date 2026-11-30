/// Extracts a still frame from a video.
abstract interface class VideoThumbnailer {
  /// Writes a JPEG still of [videoPath] to [thumbnailPath].
  ///
  /// Returns false when no frame could be extracted; a video without a
  /// thumbnail is still a valid meme.
  Future<bool> create({
    required String videoPath,
    required String thumbnailPath,
  });
}
