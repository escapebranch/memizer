import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/duo_icon.dart';
import '../../../core/widgets/menu_line.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/widgets/swipe_to_dismiss.dart';
import '../application/library_providers.dart';
import '../domain/meme.dart';
import '../domain/sticker_pack.dart';
import 'library_flows.dart';
import 'widgets/full_screen_view.dart';
import 'widgets/meme_editor_sheet.dart';
import 'widgets/sound_pad.dart';
import 'widgets/video_view.dart';

/// Memes at full size, one per page: view or play one, then share, edit or
/// delete it. Swipe sideways for the next or previous, up or down to leave.
class MemeDetailPage extends ConsumerStatefulWidget {
  const MemeDetailPage({
    super.key,
    required this.memeIds,
    required this.initialIndex,
  });

  /// The memes to page through, in order. Fixed when the page opens, so an
  /// edit that would drop a meme from the list it was opened from (tagging
  /// one in "No tags", say) does not pull it away mid-view.
  final List<String> memeIds;
  final int initialIndex;

  /// Opens [open], with the rest of [among] a swipe away on either side.
  static Route<void> route({required List<Meme> among, required Meme open}) {
    final ids = [for (final meme in among) meme.id];
    return MaterialPageRoute(
      builder: (context) => MemeDetailPage(
        memeIds: ids,
        initialIndex: ids.indexOf(open.id).clamp(0, ids.length - 1),
      ),
    );
  }

  @override
  ConsumerState<MemeDetailPage> createState() => _MemeDetailPageState();
}

class _MemeDetailPageState extends ConsumerState<MemeDetailPage> {
  late final _pages = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _delete(Meme meme, {required bool isLast}) async {
    final navigator = Navigator.of(context);
    final deleted = await deleteMemes(context, ref, [meme]);
    // Otherwise the next meme slides into this one's place.
    if (deleted && isLast) navigator.pop();
  }

  Future<void> _moveOut(Meme meme, {required bool isLast}) async {
    final navigator = Navigator.of(context);
    await moveOutOfVault(context, ref, [meme]);
    // It may have failed to save, in which case the meme is still here.
    final left = ref.read(memeProvider(meme.id)) == null;
    if (left && isLast && navigator.mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final vault = {
      for (final meme in ref.watch(memesProvider).value ?? const <Meme>[])
        meme.id: meme,
    };
    // Memes deleted since the page opened drop out.
    final memes = [for (final id in widget.memeIds) ?vault[id]];
    // Empty while the route animates out after the last one is deleted.
    if (memes.isEmpty) return const Scaffold();

    final index = _index.clamp(0, memes.length - 1);
    final meme = memes[index];

    return Scaffold(
      appBar: AppBar(
        title: memes.length == 1
            ? null
            : SectionLabel('${index + 1} of ${memes.length}'),
        actions: [
          IconButton(
            onPressed: () => showMemeEditor(context, meme),
            tooltip: 'Edit',
            icon: const DuoIcon(DuoIcons.edit),
          ),
          IconButton(
            onPressed: () => _delete(meme, isLast: memes.length == 1),
            tooltip: 'Delete',
            icon: const DuoIcon(DuoIcons.trash),
          ),
          if (ref.watch(publicMediaProvider).supported)
            PopupMenuButton<void>(
              tooltip: 'More',
              icon: const DuoIcon(DuoIcons.more),
              itemBuilder: (context) => [
                PopupMenuItem(
                  onTap: () => _moveOut(meme, isLast: memes.length == 1),
                  child: const MenuLine(DuoIcons.moveOut, 'Move out'),
                ),
              ],
            ),
        ],
      ),
      body: SwipeToDismiss(
        onDismissed: () => Navigator.pop(context),
        child: PageView.builder(
          controller: _pages,
          onPageChanged: (index) => setState(() => _index = index),
          itemCount: memes.length,
          itemBuilder: (context, index) =>
              _MemePage(key: ValueKey(memes[index].id), meme: memes[index]),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.margin,
            AppSpacing.md,
            AppSpacing.margin,
            AppSpacing.md,
          ),
          child: _SendActions(meme: meme),
        ),
      ),
    );
  }
}

class _MemePage extends StatelessWidget {
  const _MemePage({super.key, required this.meme});

  final Meme meme;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: ClipRRect(
              borderRadius: AppRadius.rXl,
              child: ColoredBox(
                color: context.colorTokens.surfaceMuted,
                child: _Media(meme: meme),
              ),
            ),
          ),
        ),
        _Details(meme: meme),
      ],
    );
  }
}

/// The ways out for a meme, as one dock of icons: share is the main one,
/// the rest sit beside it. Each has a one-word caption and says the rest in
/// its tooltip.
class _SendActions extends ConsumerWidget {
  const _SendActions({required this.meme});

  final Meme meme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colorTokens;
    final canTargetWhatsApp = ref.watch(fileSharerProvider).canTargetWhatsApp;
    final canShowInGallery = ref.watch(publicMediaProvider).supported;
    // Few apps accept a pasted video or sound.
    final canCopy = meme.type == MemeType.image;
    final canBeSticker =
        ref.watch(boardStickersProvider).supported &&
        stickerCandidates([meme]).isNotEmpty;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.rXl,
        border: Border.all(color: colors.borderHairline),
      ),
      child: Row(
        mainAxisAlignment: .spaceEvenly,
        children: [
          // A Builder so the share popover anchors to the button itself.
          Builder(
            builder: (context) => _DockAction(
              icon: DuoIcons.share,
              caption: 'Share',
              tooltip: 'Share',
              primary: true,
              onTap: () => shareMeme(context, ref, meme),
            ),
          ),
          if (canTargetWhatsApp)
            _DockAction(
              icon: DuoIcons.chat,
              caption: 'WhatsApp',
              tooltip: 'Send to WhatsApp',
              onTap: () => sendMemeToWhatsApp(context, ref, meme),
            ),
          if (canBeSticker)
            _DockAction(
              icon: DuoIcons.sticker,
              caption: 'Sticker',
              tooltip: 'Add to WhatsApp stickers',
              onTap: () => sendMemeAsSticker(context, ref, meme),
            ),
          if (canCopy)
            _DockAction(
              icon: DuoIcons.copy,
              caption: 'Copy',
              tooltip: 'Copy',
              onTap: () => copyMeme(context, ref, meme),
            ),
          if (canShowInGallery)
            _DockAction(
              icon: DuoIcons.timer,
              caption: '5 min',
              tooltip: 'Show in gallery for 5 minutes',
              onTap: () => showInGallery(context, ref, meme),
            ),
        ],
      ),
    );
  }
}

/// One action in the dock: an icon in a circle over a one-word caption.
/// The [primary] one is solid ink.
class _DockAction extends StatelessWidget {
  const _DockAction({
    required this.icon,
    required this.caption,
    required this.tooltip,
    required this.onTap,
    this.primary = false,
  });

  final DuoGlyph icon;
  final String caption;

  /// The action in full, for a long press and for screen readers.
  final String tooltip;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorTokens;

    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onTap,
          behavior: .opaque,
          child: SizedBox(
            width: 64,
            child: Column(
              mainAxisSize: .min,
              spacing: AppSpacing.sm,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: primary ? colors.starkPrimary : colors.canvasWhite,
                    border: Border.all(
                      color: primary
                          ? colors.starkPrimary
                          : colors.borderHairline,
                    ),
                  ),
                  child: DuoIcon(
                    icon,
                    size: 20,
                    color: primary
                        ? context.scheme.onPrimary
                        : colors.starkPrimary,
                  ),
                ),
                Text(
                  caption.toUpperCase(),
                  maxLines: 1,
                  overflow: .fade,
                  softWrap: false,
                  style: context.text.labelSmall?.copyWith(
                    color: colors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Media extends ConsumerWidget {
  const _Media({required this.meme});

  final Meme meme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final file = ref.watch(mediaStoreProvider).file(meme.fileName);

    return switch (meme.type) {
      MemeType.image => _Photo(file: file),
      MemeType.video => VideoView(key: ValueKey(meme.id), file: file),
      MemeType.audio => Center(
        child: SizedBox.square(dimension: 160, child: SoundPad(meme: meme)),
      ),
    };
  }
}

class _Details extends ConsumerWidget {
  const _Details({required this.meme});

  final Meme meme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colorTokens;
    final boards = [
      for (final id in meme.boardIds) ?ref.watch(boardProvider(id))?.name,
    ];
    final untitled = meme.title.isEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.margin,
        AppSpacing.lg,
        AppSpacing.margin,
        0,
      ),
      child: Column(
        crossAxisAlignment: .start,
        spacing: AppSpacing.sm,
        children: [
          Text(
            untitled ? 'Untitled' : meme.title,
            style: context.text.titleLarge?.copyWith(
              color: untitled ? colors.textMuted : colors.starkPrimary,
            ),
          ),
          // When it was added and where it is filed, each behind its icon.
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.xs,
            children: [
              _Fact(DuoIcons.clock, _formatDate(meme.createdAt)),
              for (final board in boards) _Fact(DuoIcons.board, board),
            ],
          ),
          if (meme.tags.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [for (final tag in meme.tags) _TagPill(tag)],
              ),
            ),
        ],
      ),
    );
  }
}

/// One small fact about a meme: an icon saying what kind, then the fact.
class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.text);

  final DuoGlyph icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorTokens;

    return Row(
      mainAxisSize: .min,
      spacing: AppSpacing.xs,
      children: [
        DuoIcon(icon, size: 16, color: colors.textMuted),
        Text(
          text.toUpperCase(),
          style: context.text.labelMedium?.copyWith(color: colors.textMuted),
        ),
      ],
    );
  }
}

/// A tag, as a soft pill.
class _TagPill extends StatelessWidget {
  const _TagPill(this.tag);

  final String tag;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorTokens;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.rFull,
        border: Border.all(color: colors.borderHairline),
      ),
      child: Text(
        '#$tag',
        style: context.text.labelLarge?.copyWith(color: colors.textSecondary),
      ),
    );
  }
}

/// A photo, fitted to the space. Tap it, or the corner button, to open it
/// full screen, where it can be pinched and panned.
class _Photo extends StatelessWidget {
  const _Photo({required this.file});

  final File file;

  @override
  Widget build(BuildContext context) {
    final image = Image.file(
      file,
      errorBuilder: (context, _, _) => DuoIcon(
        DuoIcons.brokenImage,
        color: context.colorTokens.borderStrong,
      ),
    );

    void openFullScreen() {
      Navigator.push(
        context,
        FullScreenView.route(
          child: InteractiveViewer(maxScale: 6, child: Center(child: image)),
        ),
      );
    }

    return GestureDetector(
      onTap: openFullScreen,
      child: Stack(
        fit: .expand,
        children: [
          image,
          Align(
            alignment: .bottomRight,
            child: FullScreenButton(onPressed: openFullScreen),
          ),
        ],
      ),
    );
  }
}

/// `27.11.2026`
String _formatDate(DateTime date) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(date.day)}.${two(date.month)}.${date.year}';
}
