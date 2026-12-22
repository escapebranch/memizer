import 'dart:io';

import 'package:flutter/services.dart';

import '../application/sticker_exporter.dart';

/// [StickerExporter] for WhatsApp on Android, over the app's own platform
/// channel: see `StickerPackChannel.kt`, which converts the pictures, and
/// `StickerPackProvider.kt`, through which WhatsApp reads the result.
///
/// Not supported on iOS, where WhatsApp takes stickers a different way.
class WhatsAppStickerExporter implements StickerExporter {
  static const _channel = MethodChannel('memizer/stickers');

  @override
  bool get supported => Platform.isAndroid;

  @override
  Future<int> build({
    required String id,
    required String name,
    required List<StickerSource> stickers,
  }) async {
    try {
      final made = await _channel.invokeMethod<int>('build', {
        'id': id,
        'name': name,
        'stickers': [
          for (final sticker in stickers)
            {'path': sticker.path, 'text': sticker.description},
        ],
      });
      return made ?? 0;
    } on PlatformException catch (error) {
      throw _failure(error);
    }
  }

  @override
  Future<StickerAddResult> addToWhatsApp({
    required String id,
    required String name,
  }) async {
    try {
      final outcome = await _channel.invokeMethod<String>('add', {
        'id': id,
        'name': name,
      });
      return switch (outcome) {
        'added' => StickerAddResult.added,
        'no_whatsapp' => StickerAddResult.whatsAppMissing,
        _ => StickerAddResult.cancelled,
      };
    } on PlatformException catch (error) {
      throw _failure(error);
    }
  }

  @override
  Future<bool> exists(String id) async {
    if (!supported) return false;
    return await _channel.invokeMethod<bool>('exists', {'id': id}) ?? false;
  }

  @override
  Future<void> remove(String id) async {
    if (!supported) return;
    await _channel.invokeMethod<void>('remove', {'id': id});
  }

  StickerPackException _failure(PlatformException error) =>
      StickerPackException(switch (error.code) {
        'too_many_packs' => StickerFailure.tooManyPacks,
        'rejected' => StickerFailure.rejected,
        _ => StickerFailure.failed,
      }, error.message);
}
