import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:mime/mime.dart';
import 'package:share_plus/share_plus.dart';

/// Gets a media file out of the app: to the system share sheet, straight to
/// WhatsApp, or onto the clipboard.
///
/// The share sheet goes through `share_plus`. The other two have no plugin
/// that does them well, so they go through this app's own platform channel;
/// see `MainActivity.kt` and `AppDelegate.swift`.
class FileSharer {
  static const _channel = MethodChannel('memizer/share');

  /// Opens the system share sheet. [origin] is where the popover is anchored
  /// on tablets, in global coordinates; iPadOS requires it.
  Future<void> share(File file, {Rect? origin}) async {
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], sharePositionOrigin: origin),
    );
  }

  /// Whether [shareToWhatsApp] can work on this platform. iOS gives apps no
  /// way to hand a file to one specific app; there, WhatsApp is reached
  /// through the share sheet.
  bool get canTargetWhatsApp =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Opens WhatsApp's "send to" screen with [file] attached. Returns false
  /// when WhatsApp is not installed.
  Future<bool> shareToWhatsApp(File file) async {
    try {
      await _channel.invokeMethod<void>('shareToWhatsApp', _describe(file));
      return true;
    } on PlatformException catch (error) {
      if (error.code == 'not_installed') return false;
      rethrow;
    }
  }

  /// Puts [file] itself on the clipboard, so it can be pasted into a chat or
  /// an editor as media rather than as a path.
  ///
  /// Returns whether the system already confirmed the copy to the user, as
  /// recent Android versions do; when false, the app should say so itself.
  Future<bool> copy(File file) async {
    final confirmed = await _channel.invokeMethod<bool>(
      'copy',
      _describe(file),
    );
    return confirmed ?? false;
  }

  static Map<String, String> _describe(File file) => {
    'path': file.path,
    'mimeType': lookupMimeType(file.path) ?? 'application/octet-stream',
  };
}
