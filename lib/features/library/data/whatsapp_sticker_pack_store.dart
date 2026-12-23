import 'dart:io';

import 'package:flutter/services.dart';

import '../application/sticker_pack_store.dart';
import '../domain/sticker_pack.dart';

/// [StickerPackStore] for WhatsApp on Android, over the app's own platform
/// channel: `StickerPackChannel.kt` converts and stores the packs, and
/// WhatsApp reads them through `StickerPackProvider.kt`.
///
/// Not supported on iOS, where WhatsApp takes stickers a different way.
class WhatsAppStickerPackStore implements StickerPackStore {
  static const _channel = MethodChannel('memizer/stickers');

  @override
  bool get supported => Platform.isAndroid;

  @override
  Future<List<StickerPack>> list() async {
    if (!supported) return const [];
    final packs = await _channel.invokeListMethod<Map<Object?, Object?>>(
      'list',
    );
    return [
      for (final pack in packs ?? const <Map<Object?, Object?>>[])
        StickerPack(
          id: pack['id']! as String,
          name: pack['name']! as String,
          animated: pack['animated']! as bool,
          stickers: [
            for (final sticker
                in (pack['stickers']! as List).cast<Map<Object?, Object?>>())
              Sticker(
                source: sticker['source']! as String,
                path: sticker['path']! as String,
                emoji: sticker['emoji']! as String,
                text: sticker['text']! as String,
                soundSource: sticker['soundSource'] as String?,
              ),
          ],
        ),
    ];
  }

  @override
  Future<StickerSaveReport> save({
    required String id,
    required String? previous,
    required String name,
    required bool animated,
    required List<StickerSource> stickers,
    void Function(int done)? onProgress,
  }) async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'progress') onProgress?.call(call.arguments as int);
    });
    try {
      final report = await _channel.invokeMapMethod<String, List<Object?>>(
        'save',
        {
          'id': id,
          'previous': previous,
          'name': name,
          'animated': animated,
          'stickers': [
            for (final (:sticker, :path, :soundPath) in stickers)
              {
                'source': sticker.source,
                'path': path,
                'emoji': sticker.emoji,
                'text': sticker.text,
                'soundSource': sticker.soundSource,
                'soundPath': soundPath,
              },
          ],
        },
      );
      return (
        failed: report!['failed']!.cast<String>(),
        soundless: report['soundless']!.cast<String>(),
      );
    } finally {
      _channel.setMethodCallHandler(null);
    }
  }

  @override
  Future<void> remove(String id) =>
      _channel.invokeMethod<void>('remove', {'id': id});

  @override
  Future<WhatsAppAnswer> addToWhatsApp(StickerPack pack) async {
    try {
      final answer = await _channel.invokeMethod<String>('add', {
        'id': pack.id,
        'name': pack.name,
      });
      return switch (answer) {
        'added' => .done,
        'no_whatsapp' => .missing,
        _ => .cancelled,
      };
    } on PlatformException catch (error) {
      if (error.code == 'rejected') return .rejected;
      rethrow;
    }
  }

  @override
  Future<WhatsAppAnswer> sendOnce(String path, {required bool animated}) async {
    final answer = await _channel.invokeMethod<String>('sendOnce', {
      'path': path,
      'animated': animated,
    });
    return switch (answer) {
      'sent' => .done,
      'no_whatsapp' => .missing,
      _ => .unreadable,
    };
  }
}
