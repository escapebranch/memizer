/// Reads the words printed on a picture, for suggesting a meme's title.
abstract interface class TextExtractor {
  /// The text found in the image at [imagePath], as one line, or an empty
  /// string when there is none or it could not be read.
  Future<String> extract(String imagePath);
}
