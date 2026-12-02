import 'dart:io';

import 'package:flutter/services.dart';

/// Whether the app may delete from the gallery without the phone asking.
enum SilentDelete {
  /// The phone has no such permission (iOS, Android 11 and earlier); it
  /// always asks.
  unsupported,
  denied,
  granted,
}

/// Android 12's "media management" access, which the user grants once on a
/// system settings screen. With it, removing originals after an import
/// needs no confirmation each time.
///
/// Goes through the app's own platform channel; see
/// `MediaManagementChannel.kt`.
class MediaManagement {
  static const _channel = MethodChannel('memizer/media_management');

  Future<SilentDelete> status() async {
    if (!Platform.isAndroid) return SilentDelete.unsupported;
    final status = await _channel.invokeMethod<String>('status');
    return SilentDelete.values.asNameMap()[status] ?? SilentDelete.unsupported;
  }

  /// Opens the system screen where the user turns the access on or off.
  /// There is no result: read [status] again when the app is resumed.
  Future<void> openSettings() => _channel.invokeMethod<void>('openSettings');
}
