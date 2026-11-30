import 'dart:math';

final _random = Random.secure();

/// A random 128-bit identifier as 32 hex characters.
///
/// Used for record ids and for the file names media is stored under, so it
/// must be safe as a file name on every platform.
String newId() {
  final buffer = StringBuffer();
  for (var i = 0; i < 16; i++) {
    buffer.write(_random.nextInt(256).toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}
