import 'package:memizer/features/library/application/sticker_pack_store.dart';
import 'package:memizer/features/library/domain/sticker_pack.dart';

/// Keeps packs in memory, and answers for WhatsApp as told.
class FakeStickerPackStore implements StickerPackStore {
  FakeStickerPackStore({this.answer = WhatsAppAnswer.done});

  WhatsAppAnswer answer;

  /// Sources that fail to convert.
  final unreadable = <String>{};

  final packs = <String, StickerPack>{};
  final offered = <StickerPack>[];
  final sentOnce = <({String path, bool animated})>[];

  /// The stickers of the latest save, with their paths.
  List<StickerSource> lastSaved = const [];

  @override
  bool get supported => true;

  @override
  Future<List<StickerPack>> list() async => packs.values.toList();

  @override
  Future<StickerSaveReport> save({
    required String id,
    required String? previous,
    required String name,
    required bool animated,
    required List<StickerSource> stickers,
    void Function(int done)? onProgress,
  }) async {
    lastSaved = stickers;
    packs
      ..remove(previous)
      ..[id] = StickerPack(
        id: id,
        name: name,
        animated: animated,
        stickers: [
          for (final (:sticker, path: _, soundPath: _) in stickers)
            if (!unreadable.contains(sticker.source)) sticker,
        ],
      );
    onProgress?.call(stickers.length);
    return (failed: unreadable.toList(), soundless: const <String>[]);
  }

  @override
  Future<void> remove(String id) async => packs.remove(id);

  @override
  Future<WhatsAppAnswer> addToWhatsApp(StickerPack pack) async {
    offered.add(pack);
    return answer;
  }

  @override
  Future<WhatsAppAnswer> sendOnce(String path, {required bool animated}) async {
    sentOnce.add((path: path, animated: animated));
    return answer;
  }
}
