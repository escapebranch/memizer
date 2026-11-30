import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/search_field.dart';
import '../../../../core/widgets/section_label.dart';
import '../../application/library_providers.dart';
import '../../domain/meme.dart';
import '../../domain/meme_filter.dart';
import 'meme_grid.dart';

/// A search box over the memes matching [within], and the grid of what it
/// finds. Typing matches titles and tags.
class MemeSearchView extends ConsumerStatefulWidget {
  const MemeSearchView({
    super.key,
    this.within = const MemeFilter(),
    required this.hint,
    this.autofocus = false,
  });

  /// The memes that can be found here. Defaults to the whole vault.
  final MemeFilter within;
  final String hint;
  final bool autofocus;

  @override
  ConsumerState<MemeSearchView> createState() => _MemeSearchViewState();
}

class _MemeSearchViewState extends ConsumerState<MemeSearchView> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final memes = ref.watch(memesProvider).value ?? const <Meme>[];
    final searchable = widget.within.apply(memes);
    final filter = widget.within.withQuery(_query);
    final found = filter.apply(searchable).length;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.margin,
            AppSpacing.md,
            AppSpacing.margin,
            0,
          ),
          child: SearchField(
            hint: widget.hint,
            autofocus: widget.autofocus,
            onChanged: (query) => setState(() => _query = query),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.margin,
            vertical: AppSpacing.md,
          ),
          child: SectionLabel('$found of ${searchable.length}'),
        ),
        Expanded(
          child: MemeGrid(
            filter: filter,
            empty: searchable.isEmpty
                ? const EmptyState(
                    icon: Icons.grid_view_rounded,
                    title: 'Nothing here',
                    message: 'There are no memes to search yet.',
                  )
                : const EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'Nothing found',
                    message: 'Try fewer words.',
                  ),
          ),
        ),
      ],
    );
  }
}
