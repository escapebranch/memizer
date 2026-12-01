import 'package:flutter_test/flutter_test.dart';
import 'package:memizer/core/utils/format_bytes.dart';
import 'package:memizer/features/library/domain/board.dart';
import 'package:memizer/features/library/domain/duplicates.dart';
import 'package:memizer/features/library/domain/meme.dart';
import 'package:memizer/features/library/domain/meme_filter.dart';
import 'package:memizer/features/library/domain/tags.dart';

Meme meme({
  String id = 'm1',
  MemeType type = MemeType.image,
  String title = '',
  List<String> tags = const [],
  List<String> boardIds = const [],
  String? contentHash,
  DateTime? createdAt,
}) {
  return Meme(
    id: id,
    type: type,
    title: title,
    fileName: '$id.bin',
    createdAt: createdAt ?? DateTime(2026, 11, 27),
    tags: tags,
    boardIds: boardIds,
    contentHash: contentHash,
  );
}

void main() {
  group('MemeType.fromPath', () {
    test('recognises each type by extension, ignoring case', () {
      expect(MemeType.fromPath('/a/cat.JPG'), MemeType.image);
      expect(MemeType.fromPath('/a/clip.mp4'), MemeType.video);
      expect(MemeType.fromPath('/a/line.Mp3'), MemeType.audio);
    });

    test('returns null for unsupported or missing extensions', () {
      expect(MemeType.fromPath('/a/notes.pdf'), isNull);
      expect(MemeType.fromPath('/a/README'), isNull);
    });
  });

  group('parseTags', () {
    test('splits on commas, spaces and hashes, and lower-cases', () {
      expect(parseTags('Funny, #Reaction  cat'), ['funny', 'reaction', 'cat']);
    });

    test('drops duplicates and blanks', () {
      expect(parseTags('cat, CAT,, #cat'), ['cat']);
      expect(parseTags('  ,# '), isEmpty);
    });

    test('round-trips through formatTags', () {
      const tags = ['funny', 'cat'];
      expect(parseTags(formatTags(tags)), tags);
    });
  });

  group('MemeFilter', () {
    test('an empty filter matches everything', () {
      expect(const MemeFilter().matches(meme()), isTrue);
    });

    test('query matches title or tag, ignoring case', () {
      final target = meme(title: 'Surprised Pikachu', tags: ['reaction']);

      expect(const MemeFilter(query: 'pika').matches(target), isTrue);
      expect(const MemeFilter(query: 'REACT').matches(target), isTrue);
      expect(const MemeFilter(query: 'doge').matches(target), isFalse);
    });

    test('exportName is the title made safe, with the file extension', () {
      expect(
        meme(title: 'Stonks / guy: "up"?').exportName,
        'Stonks guy up.bin',
      );
      expect(meme(title: '   ').exportName, 'meme.bin');
      expect(meme(title: 'a' * 200).exportName, '${'a' * 80}.bin');
    });

    test('a meme from an older backup keeps its one board', () {
      final json = meme().toJson()
        ..remove('board_ids')
        ..['board_id'] = 'b1';
      expect(Meme.fromJson(json).boardIds, ['b1']);
    });

    test('withQuery narrows a filter without loosening it', () {
      const tagged = MemeFilter(tags: {'reaction'});
      final narrowed = tagged.withQuery('pika');

      expect(
        narrowed.matches(meme(title: 'Pikachu', tags: ['reaction'])),
        isTrue,
      );
      expect(narrowed.matches(meme(title: 'Pikachu')), isFalse);
      expect(
        narrowed.matches(meme(title: 'Doge', tags: ['reaction'])),
        isFalse,
      );
    });

    test('every word of the query must match somewhere', () {
      final target = meme(title: 'Surprised Pikachu', tags: ['reaction']);

      expect(const MemeFilter(query: 'pikachu react').matches(target), isTrue);
      expect(const MemeFilter(query: 'pikachu doge').matches(target), isFalse);
    });

    test('type, board and tags each narrow the result', () {
      final target = meme(
        type: MemeType.audio,
        tags: ['movie', 'villain'],
        boardIds: ['b1', 'b3'],
      );

      expect(const MemeFilter(type: MemeType.audio).matches(target), isTrue);
      expect(const MemeFilter(type: MemeType.video).matches(target), isFalse);
      expect(const MemeFilter(boardId: 'b1').matches(target), isTrue);
      expect(const MemeFilter(boardId: 'b2').matches(target), isFalse);
      expect(
        const MemeFilter(tags: {'movie', 'villain'}).matches(target),
        isTrue,
      );
      expect(
        const MemeFilter(tags: {'movie', 'hero'}).matches(target),
        isFalse,
      );
    });

    test('untaggedOnly keeps only memes without tags', () {
      const filter = MemeFilter(untaggedOnly: true);

      expect(filter.matches(meme()), isTrue);
      expect(filter.matches(meme(tags: ['cat'])), isFalse);
    });
  });

  group('findDuplicates', () {
    test('groups memes that share a content hash, oldest first', () {
      final newer = meme(
        id: 'b',
        contentHash: 'h1',
        createdAt: DateTime(2026, 2),
      );
      final older = meme(
        id: 'a',
        contentHash: 'h1',
        createdAt: DateTime(2026, 1),
      );
      final unique = meme(id: 'c', contentHash: 'h2');

      expect(findDuplicates([newer, older, unique]), [
        [older, newer],
      ]);
    });

    test('memes that are not indexed yet are never grouped', () {
      expect(findDuplicates([meme(id: 'a'), meme(id: 'b')]), isEmpty);
    });

    test('the set with the most recent copy comes first', () {
      final groups = findDuplicates([
        meme(id: 'a1', contentHash: 'a', createdAt: DateTime(2026, 1)),
        meme(id: 'a2', contentHash: 'a', createdAt: DateTime(2026, 2)),
        meme(id: 'b1', contentHash: 'b', createdAt: DateTime(2026, 1)),
        meme(id: 'b2', contentHash: 'b', createdAt: DateTime(2026, 3)),
      ]);

      expect(groups.map((group) => group.first.contentHash), ['b', 'a']);
    });
  });

  group('JSON', () {
    test('a meme round-trips', () {
      final original = Meme(
        id: 'm1',
        type: MemeType.video,
        title: 'Clip',
        fileName: 'm1.mp4',
        thumbnailName: 'm1_thumb.jpg',
        createdAt: DateTime(2026, 11, 27, 15, 4),
        tags: const ['a', 'b'],
        boardIds: ['b1', 'b3'],
        contentHash: 'abc123',
      );

      expect(Meme.fromJson(original.toJson()), original);
    });

    test('a board round-trips', () {
      final original = Board(
        id: 'b1',
        name: 'Reactions',
        createdAt: DateTime(2026, 11, 27),
      );

      expect(Board.fromJson(original.toJson()), original);
    });

    test('malformed records are rejected with FormatException', () {
      expect(() => Meme.fromJson({'id': 'm1'}), throwsFormatException);
      expect(
        () => Meme.fromJson({...meme().toJson(), 'type': 'hologram'}),
        throwsFormatException,
      );
      expect(() => Board.fromJson({'id': 7}), throwsFormatException);
    });
  });

  test('formatBytes picks a readable unit', () {
    expect(formatBytes(0), '0 B');
    expect(formatBytes(512), '512 B');
    expect(formatBytes(1536), '1.5 KB');
    expect(formatBytes(20 * 1024 * 1024), '20 MB');
    expect(formatBytes(1288490189), '1.2 GB');
  });

  test('copyWith can clear the board', () {
    final filed = meme(boardIds: ['b1']);

    expect(filed.copyWith(title: 'x').boardIds, ['b1']);
    expect(filed.copyWith(boardIds: []).boardIds, isEmpty);
  });
}
