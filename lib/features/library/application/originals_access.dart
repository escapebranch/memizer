/// Reaches files the user imported through the system file browser, where
/// they still sit outside the vault, so they can be removed from there.
///
/// An original is known by an opaque location string the platform handed
/// over when the file was picked, along with lasting permission to delete it.
abstract interface class OriginalsAccess {
  /// Whether picked files come with a location that can be deleted later.
  /// False where the platform only ever hands over copies.
  bool get canRemove;

  /// Deletes the original at [location]. Returns true when it is gone —
  /// deleted now, or already missing — and false when its storage refuses
  /// (some cloud drives and other apps' folders do).
  Future<bool> delete(String location);

  /// Gives up the permission held for [location] without touching the file.
  /// The system caps how many such permissions an app may hold.
  Future<void> release(String location);
}

/// For platforms, and tests, with no originals to reach.
class NoOriginalsAccess implements OriginalsAccess {
  const NoOriginalsAccess();

  @override
  bool get canRemove => false;

  @override
  Future<bool> delete(String location) async => false;

  @override
  Future<void> release(String location) async {}
}
