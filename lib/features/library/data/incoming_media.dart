import 'dart:io';

import 'package:flutter/services.dart';

/// Media that other apps share to Memizer; see `IncomingMediaChannel.kt`.
class IncomingMedia {
  static const _channel = MethodChannel('memizer/incoming');

  /// Calls [onArrival] whenever something new has been shared while the
  /// app is running.
  void listen(void Function() onArrival) {
    if (!Platform.isAndroid) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'arrived') onArrival();
    });
  }

  /// Takes what has been shared and not taken yet: temporary copies, which
  /// the caller deletes, and how many more could not be read.
  Future<({List<String> paths, int unreadable})> take() async {
    final taken = Platform.isAndroid
        ? await _channel.invokeMapMethod<String, Object?>('take')
        : null;
    if (taken == null) return (paths: const <String>[], unreadable: 0);
    return (
      paths: (taken['paths']! as List<Object?>).cast<String>(),
      unreadable: taken['unreadable']! as int,
    );
  }
}
