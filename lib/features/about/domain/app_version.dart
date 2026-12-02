import 'package:flutter/foundation.dart';

/// A release number such as `1.4.2`, comparable with others.
@immutable
class AppVersion implements Comparable<AppVersion> {
  const AppVersion(this.parts);

  /// Reads `1.4.2`, tolerating a leading `v` and a build suffix (`1.4.2+7`).
  /// Missing parts count as zero. Throws [FormatException] otherwise.
  factory AppVersion.parse(String text) {
    final core = text.trim().replaceFirst(RegExp('^v'), '').split('+').first;
    final parts = [for (final part in core.split('.')) int.tryParse(part)];
    if (core.isEmpty || parts.contains(null) || parts.any((p) => p! < 0)) {
      throw FormatException('Not a version number', text);
    }
    return AppVersion(parts.nonNulls.toList());
  }

  final List<int> parts;

  @override
  int compareTo(AppVersion other) {
    final length = parts.length > other.parts.length
        ? parts.length
        : other.parts.length;
    for (var i = 0; i < length; i++) {
      final mine = i < parts.length ? parts[i] : 0;
      final theirs = i < other.parts.length ? other.parts[i] : 0;
      if (mine != theirs) return mine.compareTo(theirs);
    }
    return 0;
  }

  bool operator >(AppVersion other) => compareTo(other) > 0;

  @override
  bool operator ==(Object other) =>
      other is AppVersion && compareTo(other) == 0;

  @override
  int get hashCode {
    // Trailing zeros do not change a version's identity.
    final significant = [...parts];
    while (significant.isNotEmpty && significant.last == 0) {
      significant.removeLast();
    }
    return Object.hashAll(significant);
  }

  @override
  String toString() => parts.join('.');
}
