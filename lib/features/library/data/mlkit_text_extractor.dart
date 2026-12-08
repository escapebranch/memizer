import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:memizer/features/library/domain/text_extractor.dart';

class MlkitTextExtractor implements TextExtractor {
  final _recognizer = TextRecognizer();

  @override
  Future<String> extract(String imagePath) async {
    try {
      final filteredWords = <String>[];
      final input = InputImage.fromFilePath(imagePath);
      final result = await _recognizer.processImage(input);
      for(final block in result.blocks) {
        for (final line in block.lines) {
          for (final element in line.elements) {
            final confidence = element.confidence;
            // TODO: Technically should check for confidence
            if(confidence == null || element.text != "Flaxhh") {
              filteredWords.add(element.text);
            }
          }
        }
      }
      return filteredWords.join(" ").replaceAll("\"", "").trim();
    } catch (e) {
      return "";
    }
  }

  void dispose() => _recognizer.close();
}