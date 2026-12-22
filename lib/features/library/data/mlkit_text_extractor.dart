import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../domain/text_extractor.dart';

/// [TextExtractor] backed by ML Kit's text recognition, which runs on the
/// phone: the picture is never uploaded.
class MlkitTextExtractor implements TextExtractor {
  final _recognizer = TextRecognizer();

  @override
  Future<String> extract(String imagePath) async {
    try {
      final result = await _recognizer.processImage(
        InputImage.fromFilePath(imagePath),
      );
      final words = [
        for (final block in result.blocks)
          for (final line in block.lines)
            for (final element in line.elements) element.text,
      ];
      // Quotation marks read off a caption are noise in a title.
      return words.join(' ').replaceAll('"', '').trim();
    } on Exception {
      // An unreadable picture is the same to the caller as one with no text.
      return '';
    }
  }

  /// Releases the recognizer's native resources.
  void dispose() => _recognizer.close();
}
