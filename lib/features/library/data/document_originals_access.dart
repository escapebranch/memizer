import 'dart:io';

import 'package:flutter/services.dart';

import '../application/originals_access.dart';

/// [OriginalsAccess] over Android's Storage Access Framework, where a picked
/// document's `content://` URI can be deleted for as long as the app holds
/// its permission. Goes through the app's own platform channel; see
/// `OriginalsChannel.kt`.
///
/// On iOS the file browser hands over copies only, so there is nothing to
/// remove and [canRemove] is false.
class DocumentOriginalsAccess implements OriginalsAccess {
  static const _channel = MethodChannel('memizer/originals');

  @override
  bool get canRemove => Platform.isAndroid;

  @override
  Future<bool> delete(String location) async {
    if (!canRemove) return false;
    final gone = await _channel.invokeMethod<bool>('delete', {'uri': location});
    return gone ?? false;
  }

  @override
  Future<void> release(String location) async {
    if (!canRemove) return;
    await _channel.invokeMethod<void>('release', {'uri': location});
  }
}
