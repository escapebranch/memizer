import 'package:flutter_test/flutter_test.dart';
import 'package:memizer/features/library/application/board_stickers.dart';
import 'package:memizer/features/library/application/sticker_exporter.dart';
import 'package:memizer/features/library/domain/board.dart';
import 'package:memizer/features/library/domain/meme.dart';
import 'package:memizer/features/library/domain/sticker_pack.dart';

import '../../support/test_vault.dart';

/// Remembers the packs it is asked to make, and answers as told.
class FakeStickerExporter implements StickerExporter {
  FakeStickerExporter({
    this.answer = StickerAddResult.added,
    this.unreadable = 0,
  });

  /// What "WhatsApp" says when offered a pack.
  final StickerAddResult answer;

  /// How many pictures of each pack fail to convert.
  final int unreadable;

  final packs = <String, List<StickerSource>>{};
  final offered = <String>[];

  @override
  bool get supported => true;

  @override
  Future<int> build({
    required String id,
    required String name,
    required List<StickerSource> stickers,
  }) async {
    packs[id] = stickers;
    return stickers.length - unreadable;
  }

  @override
  Future<StickerAddResult> addToWhatsApp({
    required String id,
    required String name,
  }) async {
    offered.add(name);
    return answer;
  }

  @override
  Future<bool> exists(String id) async => packs.containsKey(id);

  @override
  Future<void> remove(String id) async => packs.remove(id);
}

Meme meme(String fileName, {MemeType type = MemeType.image}) => Meme(
  id: fileName,
  type: type,
  title: 'Title of $fileName',
  fileName: fileName,
  createdAt: DateTime(2026),
  boardIds: const ['board'],
);

void main() {
  final board = Board(
    id: 'board',
    name: 'Reactions',
    createdAt: DateTime(2026),
  );
  final threePictures = [meme('a.jpg'), meme('b.png'), meme('c.webp')];

  group('stickerCandidates', () {
    test('keeps pictures and leaves out GIFs, videos and sounds', () {
      final candidates = stickerCandidates([
        meme('a.jpg'),
        meme('moving.GIF'),
        meme('clip.mp4', type: MemeType.video),
        meme('bruh.mp3', type: MemeType.audio),
        meme('b.png'),
      ]);
      expect(candidates.map((meme) => meme.fileName), ['a.jpg', 'b.png']);
    });

    test('stops at the most a pack can hold', () {
      final many = [for (var i = 0; i < 40; i++) meme('$i.jpg')];
      expect(stickerCandidates(many), hasLength(StickerPackRules.maxStickers));
      expect(stickerCandidates(many).first.fileName, '0.jpg');
    });
  });

  group('BoardStickers', () {
    late TestVault vault;

    setUp(() async => vault = await TestVault.create());
    tearDown(() => vault.dispose());

    test('makes a pack named after the board and offers it', () async {
      final exporter = FakeStickerExporter();
      final stickers = BoardStickers(exporter, vault.media);

      final outcome = await stickers.send(board, [
        ...threePictures,
        meme('bruh.mp3', type: MemeType.audio),
      ]);

      expect(outcome, BoardStickersOutcome.added);
      expect(exporter.offered, ['Reactions']);
      expect(exporter.packs['board'], [
        for (final picture in threePictures)
          (
            path: vault.media.file(picture.fileName).path,
            description: picture.title,
          ),
      ]);
      expect(await stickers.hasPack(board), isTrue);
    });

    test('makes nothing from fewer pictures than a pack needs', () async {
      final exporter = FakeStickerExporter();
      final stickers = BoardStickers(exporter, vault.media);

      final outcome = await stickers.send(
        board,
        threePictures.take(2).toList(),
      );

      expect(outcome, BoardStickersOutcome.tooFewPictures);
      expect(exporter.packs, isEmpty);
      expect(exporter.offered, isEmpty);
    });

    test('drops the pack when too few pictures convert', () async {
      final exporter = FakeStickerExporter(unreadable: 1);
      final stickers = BoardStickers(exporter, vault.media);

      final outcome = await stickers.send(board, threePictures);

      expect(outcome, BoardStickersOutcome.tooFewPictures);
      expect(exporter.offered, isEmpty);
      expect(await stickers.hasPack(board), isFalse);
    });

    test('reports when the user backs out or WhatsApp is missing', () async {
      for (final (answer, expected) in [
        (StickerAddResult.cancelled, BoardStickersOutcome.cancelled),
        (
          StickerAddResult.whatsAppMissing,
          BoardStickersOutcome.whatsAppMissing,
        ),
      ]) {
        final stickers = BoardStickers(
          FakeStickerExporter(answer: answer),
          vault.media,
        );
        expect(await stickers.send(board, threePictures), expected);
      }
    });

    test('removes a board\'s pack', () async {
      final exporter = FakeStickerExporter();
      final stickers = BoardStickers(exporter, vault.media);
      await stickers.send(board, threePictures);

      await stickers.remove(board);

      expect(await stickers.hasPack(board), isFalse);
    });
  });
}
