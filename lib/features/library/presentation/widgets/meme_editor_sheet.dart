import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/choice_bar.dart';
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

  // Extract text from meme
  Future<void> _extractText() async {
    if(_extracting) return;

    final extraction = ref.read(memeTextExtractionProvider);
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _extracting = true;
    });

    try {
      final text = await extraction(widget.meme);
      if(!mounted) return;
      if(text.isEmpty) {
        messenger.showSnackBar(
          SnackBar(
            content: Text("Sorry, No text content found..."),
            behavior: SnackBarBehavior.floating,
            dismissDirection: DismissDirection.up,
             margin: EdgeInsets.only(
              bottom: MediaQuery.of(context).size.height - 240,
                left: 16,
                right: 16,
              ),
          ),
        );
        return;
      }
      _title.text = text.trim();
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text("Sorry, something went wrong..."),
          behavior: SnackBarBehavior.floating,
          dismissDirection: DismissDirection.up,
            margin: EdgeInsets.only(
            bottom: MediaQuery.of(context).size.height - 240,
              left: 16,
              right: 16,
            ),
        ),
      );
    } finally {
      if(mounted) setState(() {
        _extracting = false;
      });
    }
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
                    const SizedBox(width: 8), // or your horizontal gap
                    IconButton.filledTonal(
                      onPressed: _extracting || widget.meme.type != MemeType.image
                        ? null
                        : _extractText
                      ,
                      style: FilledButton.styleFrom(
                        tapTargetSize: .shrinkWrap,
                      ),
                      icon: _extracting ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2,),
                      ):
                      Icon(Icons.text_snippet_outlined),
                    ),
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
