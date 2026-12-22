import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/duo_icon.dart';
import '../../../../core/widgets/selection_frame.dart';
import '../../application/library_providers.dart';
import '../../domain/meme.dart';

/// One rounded square in a meme grid.
class MemeTile extends ConsumerWidget {
  const MemeTile({
    super.key,
    required this.meme,
    this.selected = false,
    required this.onTap,
    this.onLongPress,
  });

  final Meme meme;

  /// Draws the tile as picked in a multi-selection.
  final bool selected;

  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final media = ref.watch(mediaStoreProvider);
    final thumbnail = meme.thumbnailName;

    final Widget face = switch (meme.type) {
      MemeType.image => Stack(
        fit: .expand,
        children: [
          _Picture(media.file(meme.fileName)),
          if (meme.fileName.endsWith('.gif')) const _Badge(label: 'GIF'),
        ],
      ),
      MemeType.video => Stack(
        fit: .expand,
        children: [
          if (thumbnail != null) _Picture(media.file(thumbnail)),
          const _Badge(icon: DuoIcons.play),
        ],
      ),
      MemeType.audio => _SoundFace(title: meme.title),
    };

    return Semantics(
      button: true,
      excludeSemantics: true,
      selected: selected,
      label: meme.title,
      child: GestureDetector(
        onTap: onTap,
        onLongPress: onLongPress,
        child: ClipRRect(
          borderRadius: AppRadius.rBase,
          child: ColoredBox(
            color: context.colorTokens.surfaceMuted,
            child: selected ? SelectionFrame(child: face) : face,
          ),
        ),
      ),
    );
  }
}

class _Picture extends StatelessWidget {
  const _Picture(this.file);

  final File file;

  /// Decode at tile size, not full resolution: a grid of full-size photos
  /// would exhaust memory.
  static const _decodeWidth = 400;

  @override
  Widget build(BuildContext context) {
    return Image.file(
      file,
      fit: .cover,
      cacheWidth: _decodeWidth,
      gaplessPlayback: true,
      errorBuilder: (context, _, _) => DuoIcon(
        DuoIcons.brokenImage,
        color: context.colorTokens.borderStrong,
      ),
    );
  }
}

/// A small ink marker in the tile's corner: an icon for videos, a word
/// for GIFs, so moving media can be told from stills at a glance.
class _Badge extends StatelessWidget {
  const _Badge({this.icon, this.label}) : assert(icon != null || label != null);

  final DuoGlyph? icon;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final foreground = context.scheme.onPrimary;

    return Align(
      alignment: .bottomLeft,
      child: Container(
        margin: const EdgeInsets.all(6),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          color: context.colorTokens.starkPrimary,
          borderRadius: AppRadius.rSm,
        ),
        child: icon != null
            ? DuoIcon(icon!, size: 14, color: foreground)
            : Text(
                label!,
                style: context.text.labelSmall?.copyWith(color: foreground),
              ),
      ),
    );
  }
}

class _SoundFace extends StatelessWidget {
  const _SoundFace({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorTokens;

    return Padding(
      padding: AppSpacing.allSm,
      child: Column(
        mainAxisAlignment: .center,
        children: [
          DuoIcon(DuoIcons.sound, size: 20, color: colors.textSecondary),
          const SizedBox(height: AppSpacing.xs),
          Text(
            title.toUpperCase(),
            maxLines: 2,
            overflow: .ellipsis,
            textAlign: .center,
            style: context.text.labelSmall?.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
