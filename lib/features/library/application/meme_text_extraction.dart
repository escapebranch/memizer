import 'package:memizer/features/library/data/media_store.dart';
import 'package:memizer/features/library/domain/meme.dart';
import 'package:memizer/features/library/domain/text_extractor.dart';

class MemeTextExtraction {

  MemeTextExtraction({
    required this.media,
    required this.extractor,
  });

  final MediaStore media;
  final TextExtractor extractor;

  Future<String> call(Meme meme) async {
    if(meme.type != MemeType.image) {
      throw const FormatException('Only Image is supported for now.');
    }
    final file = media.file(meme.fileName);
    if(!await file.exists()) return ''; // How the fuck this can happen :-), somehow it can ig
    return extractor.extract(file.path);
  }
}