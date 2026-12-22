import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/choice_bar.dart';
import '../../../../core/widgets/duo_icon.dart';
import '../../../../core/widgets/section_label.dart';
import '../../application/library_providers.dart';
import '../../domain/board.dart';
import '../../domain/meme.dart';
import '../../domain/tags.dart';

/// Opens a bottom sheet for editing [meme]'s title, tags and boards.
Future<void> showMemeEditor(BuildContext context, Meme meme) {
  return showModalBottomSheet<void>(
    context: context,
    // Lets the sheet grow past half height so the keyboard cannot cover it.
    isScrollControlled: true,
    builder: (context) => MemeEditorSheet(meme: meme),
  );
}

/// The form behind [showMemeEditor]. Nothing is saved until Save is tapped.
class MemeEditorSheet extends ConsumerStatefulWidget {
  const MemeEditorSheet({super.key, required this.meme});

  final Meme meme;

  @override
  ConsumerState<MemeEditorSheet> createState() => _MemeEditorSheetState();
}

class _MemeEditorSheetState extends ConsumerState<MemeEditorSheet> {
  late final _title = TextEditingController(text: widget.meme.title);
  late final _tags = TextEditingController(text: formatTags(widget.meme.tags));
  late final _boardIds = {...widget.meme.boardIds};

  /// True while the picture is being read for text.
  bool _extracting = false;

  @override
  void dispose() {
    _title.dispose();
    _tags.dispose();
    super.dispose();
  }

  /// Adds [tag] to the tags field, or takes it out if it is there.
  void _toggleTag(String tag) {
    final tags = parseTags(_tags.text);
    if (!tags.remove(tag)) tags.add(tag);
    final text = formatTags(tags);
    _tags.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  Future<void> _save() async {
    final navigator = Navigator.of(context);
    // A board deleted since the meme was loaded must not be linked again.
    final boards = await ref.read(boardsProvider.future);
    final existing = {for (final board in boards) board.id};
    await ref
        .read(memeLibraryProvider)
        .update(
          widget.meme.copyWith(
            title: _title.text.trim(),
            tags: parseTags(_tags.text),
            boardIds: _boardIds.where(existing.contains).toList(),
          ),
        );
    navigator.pop();
  }

  /// Fills the title with the text read off the picture, if there is any.
  Future<void> _extractText() async {
    if (_extracting) return;
    final extraction = ref.read(memeTextExtractionProvider);
    setState(() => _extracting = true);

    try {
      final text = await extraction(widget.meme);
      if (!mounted) return;
      if (text.isEmpty) {
        _notify('No text found in this picture');
      } else {
        _title.text = text;
      }
    } on Exception {
      if (mounted) _notify('Could not read this picture');
    } finally {
      if (mounted) setState(() => _extracting = false);
    }
  }

  /// A message at the top of the screen: at the bottom, where messages
  /// usually go, this sheet would cover it.
  void _notify(String message) {
    const height = 240.0;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: .floating,
          dismissDirection: .up,
          margin: EdgeInsets.only(
            bottom: MediaQuery.sizeOf(context).height - height,
            left: AppSpacing.margin,
            right: AppSpacing.margin,
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final boards = ref.watch(boardsProvider).value ?? const <Board>[];
    final knownTags = ref.watch(tagCountsProvider).keys.toList();
    const gap = SizedBox(height: AppSpacing.lg);
    const labelGap = SizedBox(height: AppSpacing.sm);

    Widget inset(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.margin),
      child: child,
    );

    return Padding(
      // Rides above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            children: [
              inset(const SectionLabel('Title')),
              labelGap,
              inset(
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _title,
                        textCapitalization: .sentences,
                        textInputAction: .next,
                      ),
                    ),
                    // Only a picture has text to read.
                    if (widget.meme.type == MemeType.image) ...[
                      const SizedBox(width: AppSpacing.sm),
                      IconButton.filledTonal(
                        onPressed: _extracting ? null : _extractText,
                        tooltip: 'Use the text in the picture',
                        style: IconButton.styleFrom(tapTargetSize: .shrinkWrap),
                        icon: _extracting
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const DuoIcon(DuoIcons.text),
                      ),
                    ],
                  ],
                ),
              ),
              gap,
              inset(const SectionLabel('Tags')),
              labelGap,
              inset(
                TextField(
                  controller: _tags,
                  autocorrect: false,
                  textInputAction: .done,
                  decoration: const InputDecoration(
                    hintText: 'funny, reaction, cat',
                  ),
                ),
              ),
              if (knownTags.isNotEmpty) ...[
                labelGap,
                // Tags already in the vault, most used first: one tap
                // instead of retyping, and no near-duplicate spellings.
                ListenableBuilder(
                  listenable: _tags,
                  builder: (context, _) => ChoiceBar<String>(
                    options: knownTags,
                    labelOf: (tag) => '#$tag',
                    isSelected: parseTags(_tags.text).contains,
                    onTap: _toggleTag,
                  ),
                ),
              ],
              if (boards.isNotEmpty) ...[
                gap,
                inset(const SectionLabel('Boards')),
                labelGap,
                // Not inset: the bar scrolls edge to edge and pads itself.
                ChoiceBar<Board>(
                  options: boards,
                  labelOf: (board) => board.name,
                  isSelected: (board) => _boardIds.contains(board.id),
                  onTap: (board) => setState(() {
                    if (!_boardIds.remove(board.id)) _boardIds.add(board.id);
                  }),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              inset(FilledButton(onPressed: _save, child: const Text('Save'))),
            ],
          ),
        ),
      ),
    );
  }
}
