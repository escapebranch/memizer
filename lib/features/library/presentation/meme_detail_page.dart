import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/section_label.dart';
import '../../../core/widgets/swipe_to_dismiss.dart';
import '../application/library_providers.dart';
import '../domain/meme.dart';
import 'library_flows.dart';
import 'widgets/full_screen_view.dart';
import 'widgets/meme_editor_sheet.dart';
import 'widgets/sound_pad.dart';
import 'widgets/video_view.dart';

enum _MoreAction { showInGallery, moveOut }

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
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            onPressed: () => _delete(meme, isLast: memes.length == 1),
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline_rounded),
          ),
          if (ref.watch(publicMediaProvider).supported)
            PopupMenuButton<_MoreAction>(
              tooltip: 'More',
              onSelected: (action) => switch (action) {
                _MoreAction.showInGallery => showInGallery(context, ref, meme),
                _MoreAction.moveOut => _moveOut(
                  meme,
                  isLast: memes.length == 1,
                ),
              },
              itemBuilder: (context) => const [
                // PopupMenuItem(
                //   value: _MoreAction.showInGallery,
                //   child: Text('Show in gallery for 5 min'),
                // ),
                PopupMenuItem(
                  value: _MoreAction.moveOut,
                  child: Text('Move out of Memizer'),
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
          padding: AppSpacing.allLg,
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
          child: ColoredBox(
            color: context.colorTokens.surfaceMuted,
            child: _Media(meme: meme),
          ),
        ),
        _Details(meme: meme),
      ],
    );
  }
}

/// The ways out of the vault: the share sheet, WhatsApp where the platform
/// allows targeting it, and the clipboard.
class _SendActions extends ConsumerWidget {
  const _SendActions({required this.meme});

  final Meme meme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canTargetWhatsApp = ref.watch(fileSharerProvider).canTargetWhatsApp;
    final canCopy = ![MemeType.audio, MemeType.video].contains(meme.type);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          spacing: AppSpacing.sm,
          children: [
            Expanded(
              // A Builder so the share popover anchors to the button itself.
              child: Builder(
                builder: (context) => FilledButton(
                  onPressed: () => shareMeme(context, ref, meme),
                  child: const _ActionLabel('Share'),
                ),
              ),
            ),
            if (canTargetWhatsApp)
              Expanded(
                child: OutlinedButton(
                  onPressed: () => sendMemeToWhatsApp(context, ref, meme),
                  child: const _ActionLabel('WhatsApp'),
                ),
              ),
            if (canCopy)
              Expanded(
                child: OutlinedButton(
                  onPressed: () => copyMeme(context, ref, meme),
                  child: const _ActionLabel('Copy'),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm,),
        const Divider(),
        const SizedBox(height: AppSpacing.sm,),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () => showInGallery(context, ref, meme),
            child: const _ActionLabel('Show in gallery for 5 min'),
          ),
        ),
      ],
    );
  }
}

/// A one-line button label that shrinks rather than wraps on narrow screens.
class _ActionLabel extends StatelessWidget {
  const _ActionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return FittedBox(fit: .scaleDown, child: Text(text, maxLines: 1));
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
          SectionLabel([_formatDate(meme.createdAt), ...boards].join('  ·  ')),
          if (meme.tags.isNotEmpty)
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                for (final tag in meme.tags)
                  Text(
                    '#$tag',
                    style: context.text.labelLarge?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
              ],
            ),
        ],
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
      errorBuilder: (context, _, _) => Icon(
        Icons.broken_image_outlined,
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
