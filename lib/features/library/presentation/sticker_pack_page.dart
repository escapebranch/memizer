import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/duo_icon.dart';
import '../../../core/widgets/section_label.dart';
import '../application/library_providers.dart';
import '../application/sticker_pack_store.dart';
import '../application/sticker_packs.dart';
import '../domain/meme.dart';
import '../domain/sticker_pack.dart';
import 'sticker_flows.dart';
import 'vault_picker_page.dart';
import 'widgets/sticker_sheet.dart';

/// Puts a sticker pack together: its name, its stickers, and for each
/// sticker an emoji and a sound. Saving also hands a finished pack to
/// WhatsApp; an unfinished one is kept for later.
class StickerPackPage extends ConsumerStatefulWidget {
  const StickerPackPage({
    super.key,
    this.existing,
    this.base,
    required this.name,
    required this.stickers,
  });

  /// The pack being changed, or null for a new one.
  final StickerPack? existing;

  /// For a new pack; see [StickerPacks.save].
  final String? base;

  final String name;

  /// What to start with; may already differ from [existing].
  final List<Sticker> stickers;

  static Route<void> route({
    StickerPack? existing,
    String? base,
    required String name,
    required List<Sticker> stickers,
  }) => MaterialPageRoute(
    builder: (context) => StickerPackPage(
      existing: existing,
      base: base,
      name: name,
      stickers: stickers,
    ),
  );

  @override
  ConsumerState<StickerPackPage> createState() => _StickerPackPageState();
}

class _StickerPackPageState extends ConsumerState<StickerPackPage> {
  late final _name = TextEditingController(text: widget.name);
  late var _stickers = widget.stickers
      .take(StickerPackRules.maxStickers)
      .toList();
  late var _existing = widget.existing;

  /// How many stickers are done while saving; null otherwise.
  int? _progress;

  /// Whether there is anything a tap on "back" would lose.
  late var _changed =
      widget.existing == null ||
      widget.existing!.stickers.length != widget.stickers.length;

  @override
  void initState() {
    super.initState();
    if (widget.stickers.length > StickerPackRules.maxStickers) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showMessage(
          context,
          'A pack holds ${StickerPackRules.maxStickers}. '
          'The rest were left out.',
        );
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _change(List<Sticker> stickers) => setState(() {
    _stickers = stickers;
    _changed = true;
  });

  Future<void> _add() async {
    final have = {for (final sticker in _stickers) sticker.source};
    final picked = await Navigator.push(
      context,
      VaultPickerPage.route(
        title: 'Add stickers',
        where: (meme) => canBeSticker(meme) && !have.contains(meme.id),
      ),
    );
    if (picked == null || !mounted) return;
    final room = StickerPackRules.maxStickers - _stickers.length;
    _change([..._stickers, ...picked.take(room).map(Sticker.of)]);
    if (picked.length > room) {
      showMessage(
        context,
        'A pack holds ${StickerPackRules.maxStickers} stickers',
      );
    }
  }

  Future<void> _edit(int index) async {
    final edit = await showStickerSheet(context, _stickers[index]);
    if (edit == null) return;
    _change([
      ..._stickers.take(index),
      ?edit.sticker,
      ..._stickers.skip(index + 1),
    ]);
  }

  Future<void> _delete(StickerPack pack) async {
    final packs = ref.read(stickerPacksProvider.notifier);
    final confirmed = await confirm(
      context,
      title: 'Delete "${pack.name}"?',
      message: 'It leaves WhatsApp too. Its memes stay in your vault.',
      action: 'Delete',
    );
    if (!confirmed) return;
    await packs.remove(pack);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _save() async {
    final packs = ref.read(stickerPacksProvider.notifier);
    final store = ref.read(stickerPackStoreProvider);
    final name = _name.text.trim();
    if (name.isEmpty) {
      showMessage(context, 'Give the pack a name');
      return;
    }

    setState(() => _progress = 0);
    try {
      final (:pack, :report) = await packs.save(
        existing: _existing,
        base: widget.base,
        name: name,
        stickers: _stickers,
        onProgress: (done) {
          if (mounted) setState(() => _progress = done);
        },
      );
      final answer = pack.isComplete ? await store.addToWhatsApp(pack) : null;
      if (!mounted) return;
      setState(() {
        _existing = pack;
        _stickers = [...pack.stickers];
        _changed = false;
      });
      showMessage(context, _outcome(pack, report, answer));
      if (report.failed.isEmpty &&
          (answer == null || answer == WhatsAppAnswer.done)) {
        Navigator.pop(context);
      }
    } on TooManyPacksException {
      if (mounted) {
        showMessage(
          context,
          'WhatsApp allows ${StickerPackRules.maxPacks} packs. '
          'Delete one first.',
        );
      }
    } on Exception {
      if (mounted) showMessage(context, 'Could not make the pack');
    } finally {
      if (mounted) setState(() => _progress = null);
    }
  }

  static String _outcome(
    StickerPack pack,
    StickerSaveReport report,
    WhatsAppAnswer? answer,
  ) => [
    if (answer == null)
      'Saved. ${StickerPackRules.minStickers - pack.stickers.length} more '
          'to finish'
    else
      whatsAppProblem(answer) ??
          (answer == WhatsAppAnswer.done ? 'Added to WhatsApp' : 'Saved'),
    if (report.failed.isNotEmpty)
      '${report.failed.length} could not be converted',
    if (report.soundless.isNotEmpty) '${report.soundless.length} without sound',
  ].join(' · ');

  Future<void> _leave() async {
    final discard = await confirm(
      context,
      title: 'Leave without saving?',
      message: 'Your changes to this pack are lost.',
      action: 'Leave',
    );
    if (discard && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final existing = _existing;
    final saving = _progress != null;
    final missing = StickerPackRules.minStickers - _stickers.length;
    final full = _stickers.length >= StickerPackRules.maxStickers;

    return PopScope(
      canPop: !_changed && !saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !saving) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(existing == null ? 'New pack' : 'Sticker pack'),
          actions: [
            if (existing != null)
              IconButton(
                onPressed: saving ? null : () => _delete(existing),
                tooltip: 'Delete pack',
                icon: const DuoIcon(DuoIcons.trash),
              ),
          ],
        ),
        body: AbsorbPointer(
          absorbing: saving,
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.margin),
                child: TextField(
                  controller: _name,
                  textInputAction: .done,
                  // The keyboard would otherwise come back after every sheet
                  // and cover the button.
                  onTapOutside: (_) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  maxLength: StickerPackRules.maxNameLength,
                  textCapitalization: .sentences,
                  onChanged: (_) => setState(() => _changed = true),
                  decoration: const InputDecoration(
                    hintText: 'Pack name',
                    counterText: '',
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.margin,
                ),
                child: SectionLabel(
                  missing > 0
                      ? '$missing more to finish'
                      : '${_stickers.length} of '
                            '${StickerPackRules.maxStickers}',
                ),
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.all(AppSpacing.margin),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 120,
                    mainAxisSpacing: AppSpacing.sm,
                    crossAxisSpacing: AppSpacing.sm,
                  ),
                  itemCount: _stickers.length + (full ? 0 : 1),
                  itemBuilder: (context, index) => index == _stickers.length
                      ? _AddTile(onTap: _add)
                      : _StickerTile(
                          sticker: _stickers[index],
                          onTap: () => _edit(index),
                        ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: AppSpacing.allLg,
            child: saving
                ? _Progress(done: _progress!, of: _stickers.length)
                : FilledButton(
                    onPressed: _stickers.isEmpty ? null : _save,
                    child: Text(
                      missing > 0 ? 'Save for later' : 'Add to WhatsApp',
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorTokens;

    return Semantics(
      button: true,
      label: 'Add stickers',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: AppRadius.rBase,
            border: Border.all(color: colors.borderStrong),
          ),
          child: DuoIcon(DuoIcons.add, color: colors.textSecondary),
        ),
      ),
    );
  }
}

/// A sticker as it will look, marked when it has a sound.
class _StickerTile extends StatelessWidget {
  const _StickerTile({required this.sticker, required this.onTap});

  final Sticker sticker;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorTokens;

    return Semantics(
      button: true,
      label:
          'Sticker ${sticker.text}'
          '${sticker.soundSource == null ? '' : ', with sound'}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: colors.surfaceMuted,
            borderRadius: AppRadius.rBase,
          ),
          child: Stack(
            fit: .expand,
            children: [
              Padding(
                padding: AppSpacing.allSm,
                child: StickerPicture(sticker: sticker),
              ),
              if (sticker.soundSource != null)
                Align(
                  alignment: .bottomRight,
                  child: Container(
                    margin: AppSpacing.allXs,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: colors.starkPrimary,
                      borderRadius: AppRadius.rFull,
                    ),
                    child: DuoIcon(
                      DuoIcons.sound,
                      size: 16,
                      color: context.scheme.onPrimary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The picture on a sticker: converted already, or still the meme's own.
class StickerPicture extends ConsumerWidget {
  const StickerPicture({super.key, required this.sticker});

  final Sticker sticker;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meme = ref.watch(memeProvider(sticker.source));
    final media = ref.watch(mediaStoreProvider);
    final file = switch (sticker.path) {
      final path? => File(path),
      null when meme == null => null,
      null when meme!.type == MemeType.video =>
        meme.thumbnailName == null ? null : media.file(meme.thumbnailName!),
      null => media.file(meme!.fileName),
    };
    final nothing = DuoIcon(
      DuoIcons.play,
      color: context.colorTokens.textMuted,
    );

    return file == null
        ? nothing
        : Image.file(
            file,
            fit: .contain,
            cacheWidth: 300,
            errorBuilder: (context, _, _) => nothing,
          );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.done, required this.of});

  final int done;
  final int of;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: .min,
      spacing: AppSpacing.md,
      children: [
        SectionLabel('Making stickers · $done of $of'),
        ClipRRect(
          borderRadius: AppRadius.rFull,
          child: LinearProgressIndicator(value: of == 0 ? null : done / of),
        ),
      ],
    );
  }
}
