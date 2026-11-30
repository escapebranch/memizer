import 'meme.dart';

/// Groups memes whose media files are byte-identical.
///
/// Each group has at least two memes, oldest first, so the first is the
/// natural one to keep. Groups are ordered by their newest member, newest
/// first. Memes that have not been indexed yet (no hash) are never grouped.
List<List<Meme>> findDuplicates(Iterable<Meme> memes) {
  final byHash = <String, List<Meme>>{};
  for (final meme in memes) {
    if (meme.contentHash case final hash?) {
      byHash.putIfAbsent(hash, () => []).add(meme);
    }
  }

  final groups = [
    for (final group in byHash.values)
      if (group.length > 1)
        group..sort((a, b) => a.createdAt.compareTo(b.createdAt)),
  ];
  return groups..sort((a, b) => b.last.createdAt.compareTo(a.last.createdAt));
}
