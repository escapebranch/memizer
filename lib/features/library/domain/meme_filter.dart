import 'package:flutter/foundation.dart';

import 'meme.dart';

/// What the user is currently looking for. Every set field must match.
@immutable
class MemeFilter {
  const MemeFilter({
    this.query = '',
    this.type,
    this.tags = const {},
    this.boardId,
    this.untaggedOnly = false,
    this.withOriginalOnly = false,
  });

  /// Free text. Each whitespace-separated word must appear in the title or
  /// in one of the tags, ignoring case.
  final String query;

  final MemeType? type;

  /// Tags the meme must all carry.
  final Set<String> tags;

  final String? boardId;

  /// Keeps only memes that have no tags yet.
  final bool untaggedOnly;

  /// Keeps only memes whose original is still outside the vault.
  final bool withOriginalOnly;

  /// This filter, narrowed further by [query].
  MemeFilter withQuery(String query) => MemeFilter(
    query: query,
    type: type,
    tags: tags,
    boardId: boardId,
    untaggedOnly: untaggedOnly,
    withOriginalOnly: withOriginalOnly,
  );

  bool matches(Meme meme) {
    if (type != null && meme.type != type) return false;
    if (boardId != null && !meme.boardIds.contains(boardId)) return false;
    if (untaggedOnly && meme.tags.isNotEmpty) return false;
    if (withOriginalOnly && meme.originalLocation == null) return false;
    if (!meme.tags.toSet().containsAll(tags)) return false;

    final title = meme.title.toLowerCase();
    for (final word in query.toLowerCase().split(RegExp(r'\s+'))) {
      if (word.isEmpty) continue;
      final found =
          title.contains(word) || meme.tags.any((t) => t.contains(word));
      if (!found) return false;
    }
    return true;
  }

  List<Meme> apply(Iterable<Meme> memes) => memes.where(matches).toList();
}
