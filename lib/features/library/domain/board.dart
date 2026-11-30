import 'package:flutter/foundation.dart';

/// A named category. A meme is filed under at most one board.
@immutable
class Board {
  const Board({required this.id, required this.name, required this.createdAt});

  final String id;
  final String name;
  final DateTime createdAt;

  Board copyWith({String? name}) =>
      Board(id: id, name: name ?? this.name, createdAt: createdAt);

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'created_at': createdAt.millisecondsSinceEpoch,
  };

  /// Throws [FormatException] when [json] is not a valid board.
  factory Board.fromJson(Map<String, Object?> json) {
    if (json case {
      'id': final String id,
      'name': final String name,
      'created_at': final int createdAt,
    }) {
      return Board(
        id: id,
        name: name,
        createdAt: DateTime.fromMillisecondsSinceEpoch(createdAt),
      );
    }
    throw FormatException('Not a valid board', json);
  }

  @override
  bool operator ==(Object other) =>
      other is Board &&
      other.id == id &&
      other.name == name &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(id, name, createdAt);
}
