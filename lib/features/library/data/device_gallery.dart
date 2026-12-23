import 'dart:typed_data';

import 'package:photo_manager/photo_manager.dart';

/// One photo or video in the device's gallery.
class GalleryItem {
  GalleryItem._(this._asset);

  final AssetEntity _asset;

  String get id => _asset.id;

  bool get isVideo => _asset.type == AssetType.video;
}

/// The device's photo library, read with the user's permission.
///
/// This is what makes removing originals possible: unlike the system photo
/// picker, it knows which library item each picked file came from.
class DeviceGallery {
  /// Asks for access to photos and videos if it has not been decided yet.
  /// True when the user allows all of them or a selection.
  Future<bool> requestAccess() async {
    final state = await PhotoManager.requestPermissionExtend();
    return state.hasAccess;
  }

  /// Like [requestAccess], but true only for access to everything.
  Future<bool> requestFullAccess() async =>
      (await PhotoManager.requestPermissionExtend()).isAuth;

  /// Whether [requestFullAccess] has been granted. Never asks.
  Future<bool> hasFullAccess() async => (await PhotoManager.getPermissionState(
    requestOption: const PermissionRequestOption(),
  )).isAuth;

  /// Photos and videos, newest first, [pageSize] at a time from [page] 0.
  Future<List<GalleryItem>> page(int page, {required int pageSize}) async {
    final assets = await PhotoManager.getAssetListPaged(
      page: page,
      pageCount: pageSize,
    );
    return [for (final asset in assets) GalleryItem._(asset)];
  }

  /// A small square preview, or null if the item cannot be read.
  Future<Uint8List?> thumbnail(GalleryItem item) =>
      item._asset.thumbnailDataWithSize(const ThumbnailSize.square(240));

  /// A readable file holding the item at full quality, or null if it cannot
  /// be read (for example, a cloud-only item while offline).
  Future<String?> filePath(GalleryItem item) async =>
      (await item._asset.originFile)?.path;

  /// Asks the system to delete [items] from the gallery. The system shows
  /// its own confirmation. Returns how many were actually deleted: 0 when
  /// the user declines.
  Future<int> delete(List<GalleryItem> items) =>
      deleteIds([for (final item in items) item.id]);

  /// [delete], for items known only by their [GalleryItem.id].
  Future<int> deleteIds(List<String> ids) async {
    if (ids.isEmpty) return 0;
    return (await PhotoManager.editor.deleteWithIds(ids)).length;
  }
}
