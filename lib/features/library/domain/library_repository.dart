import 'board.dart';
import 'meme.dart';

/// Persistence for the vault's records. Media files themselves are handled
/// separately, by `MediaStore`.
abstract interface class LibraryRepository {
  /// Every meme, newest first. Emits again after each change.
  Stream<List<Meme>> watchMemes();

  /// Every board, by name. Emits again after each change.
  Stream<List<Board>> watchBoards();

  /// Inserts the meme, or replaces the one with the same id.
  Future<void> saveMeme(Meme meme);

  /// [saveMeme] for many memes at once, as a single change.
  Future<void> saveMemes(List<Meme> memes);

  /// Records the content hash of the meme with [id], leaving every other
  /// field as it is — so it cannot undo an edit made while the file was
  /// being hashed. Does nothing if the meme no longer exists.
  Future<void> setContentHash(String id, String contentHash);

  /// Records where the original of the meme with [id] still sits, or clears
  /// it with null. Like [setContentHash], touches nothing else.
  Future<void> setOriginalLocation(String id, String? location);

  Future<void> deleteMeme(String id);

  /// Inserts the board, or replaces the one with the same id.
  Future<void> saveBoard(Board board);

  /// Deletes the board and every meme's link to it. The memes themselves
  /// stay in the vault.
  Future<void> deleteBoard(String id);
}
