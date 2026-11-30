/// A byte count as people read it: `0 B`, `512 B`, `1.5 KB`, `20 MB`, `1.2 GB`.
///
/// Uses 1024-based units. One decimal below 10 of a unit, none above.
String formatBytes(int bytes) {
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  final digits = unit == 0 || value >= 10 ? 0 : 1;
  return '${value.toStringAsFixed(digits)} ${units[unit]}';
}
