import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/duo_icon.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/selection_frame.dart';
import '../application/library_providers.dart';
import '../data/device_gallery.dart';

/// The device's photos and videos, newest first. Tap to pick any number,
/// then import them. Pops with the picked items, or null if dismissed.
///
/// Used instead of the system photo picker when originals are to be removed,
/// because only this route knows which gallery item each pick came from.
class GalleryPickerPage extends ConsumerStatefulWidget {
  const GalleryPickerPage({super.key});

  static Route<List<GalleryItem>> route() =>
      MaterialPageRoute(builder: (context) => const GalleryPickerPage());

  @override
  ConsumerState<GalleryPickerPage> createState() => _GalleryPickerPageState();
}

class _GalleryPickerPageState extends ConsumerState<GalleryPickerPage> {
  static const _pageSize = 90;

  final _items = <GalleryItem>[];
  final _picked = <String, GalleryItem>{};
  var _nextPage = 0;
  var _loading = false;
  var _reachedEnd = false;

  @override
  void initState() {
    super.initState();
    _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading || _reachedEnd) return;
    _loading = true;
    final page = await ref
        .read(deviceGalleryProvider)
        .page(_nextPage, pageSize: _pageSize);
    if (!mounted) return;
    setState(() {
      _items.addAll(page);
      _nextPage++;
      _reachedEnd = page.length < _pageSize;
      _loading = false;
    });
  }

  void _toggle(GalleryItem item) {
    setState(() {
      if (_picked.remove(item.id) == null) _picked[item.id] = item;
    });
  }

  @override
  Widget build(BuildContext context) {
    final count = _picked.length;

    return Scaffold(
      appBar: AppBar(title: const Text('Pick from gallery')),
      body: _items.isEmpty && _reachedEnd
          ? const EmptyState(
              icon: DuoIcons.photos,
              title: 'Nothing to pick',
              message: 'Your gallery is empty, or Memizer cannot see it.',
            )
          : GridView.builder(
              padding: const EdgeInsets.all(AppSpacing.sm),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 140,
                mainAxisSpacing: AppSpacing.sm,
                crossAxisSpacing: AppSpacing.sm,
              ),
              itemCount: _items.length,
              itemBuilder: (context, index) {
                // Fetch the next page shortly before the end is reached.
                if (index >= _items.length - _pageSize ~/ 3) _loadMore();

                final item = _items[index];
                return _GalleryTile(
                  key: ValueKey(item.id),
                  item: item,
                  picked: _picked.containsKey(item.id),
                  onTap: () => _toggle(item),
                );
              },
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: AppSpacing.allLg,
          child: FilledButton(
            onPressed: count == 0
                ? null
                : () => Navigator.pop(context, _picked.values.toList()),
            child: Text(count == 0 ? 'Import' : 'Import $count'),
          ),
        ),
      ),
    );
  }
}

class _GalleryTile extends ConsumerStatefulWidget {
  const _GalleryTile({
    super.key,
    required this.item,
    required this.picked,
    required this.onTap,
  });

  final GalleryItem item;
  final bool picked;
  final VoidCallback onTap;

  @override
  ConsumerState<_GalleryTile> createState() => _GalleryTileState();
}

class _GalleryTileState extends ConsumerState<_GalleryTile> {
  // Held in state so picking a tile does not fetch its thumbnail again.
  late final Future<Uint8List?> _thumbnail = ref
      .read(deviceGalleryProvider)
      .thumbnail(widget.item);

  @override
  Widget build(BuildContext context) {
    final colors = context.colorTokens;

    final Widget face = ColoredBox(
      color: colors.surfaceMuted,
      child: Stack(
        fit: .expand,
        children: [
          FutureBuilder(
            future: _thumbnail,
            builder: (context, snapshot) {
              final bytes = snapshot.data;
              if (bytes == null) return const SizedBox.shrink();
              return Image.memory(bytes, fit: .cover, gaplessPlayback: true);
            },
          ),
          if (widget.item.isVideo)
            Align(
              alignment: .bottomLeft,
              child: Container(
                margin: const EdgeInsets.all(6),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: colors.starkPrimary,
                  borderRadius: AppRadius.rSm,
                ),
                child: DuoIcon(
                  DuoIcons.play,
                  size: 14,
                  color: context.scheme.onPrimary,
                ),
              ),
            ),
        ],
      ),
    );

    return Semantics(
      button: true,
      selected: widget.picked,
      label: widget.item.isVideo ? 'Video' : 'Photo',
      child: GestureDetector(
        onTap: widget.onTap,
        child: widget.picked ? SelectionFrame(child: face) : face,
      ),
    );
  }
}
