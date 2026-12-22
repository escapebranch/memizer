import '../data/media_store.dart';
import '../domain/meme.dart';
import '../domain/text_extractor.dart';

/// Reads the caption off a picture meme, to offer as its title.
class MemeTextExtraction {
  MemeTextExtraction({required this.media, required this.extractor});

  final MediaStore media;
  final TextExtractor extractor;

  /// The text on [meme]'s picture, or an empty string when there is none.
  ///
  /// Throws [FormatException] for anything but a picture: videos and sounds
  /// have no single frame to read.
  Future<String> call(Meme meme) async {
    if (meme.type != MemeType.image) {
      throw const FormatException('Only pictures can be read for text.');
    }
    final file = media.file(meme.fileName);
    // The record can outlive its file, e.g. when a restore was interrupted.
    if (!await file.exists()) return '';
    return extractor.extract(file.path);
  }
}
