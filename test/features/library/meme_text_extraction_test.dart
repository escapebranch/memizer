import 'package:flutter_test/flutter_test.dart';
import 'package:memizer/features/library/application/meme_text_extraction.dart';
import 'package:memizer/features/library/domain/meme.dart';
import 'package:memizer/features/library/domain/text_extractor.dart';

import '../../support/test_vault.dart';

/// Reports [text] for every picture, and remembers which ones it was shown.
class FakeTextExtractor implements TextExtractor {
  FakeTextExtractor(this.text);

  final String text;
  final seen = <String>[];

  @override
  Future<String> extract(String imagePath) async {
    seen.add(imagePath);
    return text;
  }
}

Meme meme(MemeType type, String fileName) => Meme(
  id: fileName,
  type: type,
  title: '',
  fileName: fileName,
  createdAt: DateTime(2026),
);

void main() {
  late TestVault vault;
  late FakeTextExtractor extractor;
  late MemeTextExtraction extraction;

  setUp(() async {
    vault = await TestVault.create();
    extractor = FakeTextExtractor('one does not simply');
    extraction = MemeTextExtraction(media: vault.media, extractor: extractor);
  });

  tearDown(() => vault.dispose());

  test('reads the text off a picture in the vault', () async {
    final file = vault.media.file('a.jpg');
    await file.writeAsString('pixels');

    expect(
      await extraction(meme(MemeType.image, 'a.jpg')),
      'one does not simply',
    );
    expect(extractor.seen, [file.path]);
  });

  test('finds nothing when the picture is missing from disk', () async {
    expect(await extraction(meme(MemeType.image, 'gone.jpg')), isEmpty);
    expect(extractor.seen, isEmpty);
  });

  test('refuses anything but a picture', () async {
    expect(
      () => extraction(meme(MemeType.audio, 'a.mp3')),
      throwsFormatException,
    );
  });
}
