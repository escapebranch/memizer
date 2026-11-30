final _separators = RegExp(r'[\s,#]+');

/// Turns free text such as `"Funny, #Reaction cat"` into normalized tags:
/// lower-case, no `#`, no duplicates, in the order first written.
List<String> parseTags(String input) {
  final tags = <String>{};
  for (final part in input.toLowerCase().split(_separators)) {
    if (part.isNotEmpty) tags.add(part);
  }
  return tags.toList();
}

/// The inverse of [parseTags], for showing tags in an editable text field.
String formatTags(Iterable<String> tags) => tags.join(', ');
