import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/duo_icon.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/list_row.dart';
import '../../../core/widgets/search_field.dart';
import '../application/library_providers.dart';
import '../domain/meme.dart';
import '../domain/meme_filter.dart';
import 'tag_page.dart';
import 'untagged_page.dart';

/// Every tag in the vault, most used first. Tap one to see its memes.
class TagsPage extends ConsumerStatefulWidget {
  const TagsPage({super.key});

  @override
  ConsumerState<TagsPage> createState() => _TagsPageState();
}

class _TagsPageState extends ConsumerState<TagsPage> {
  String _query = '';

  static const _untagged = MemeFilter(untaggedOnly: true);

  /// Leaves the last row clear of the floating import button.
  static const _bottomInset = 96.0;

  @override
  Widget build(BuildContext context) {
    final tagCounts = ref.watch(tagCountsProvider);
    if (tagCounts.isEmpty) {
      return const EmptyState(
        icon: DuoIcons.tag,
        title: 'No tags yet',
        message: 'Open a meme and tap edit to tag it.',
      );
    }

    final memes = ref.watch(memesProvider).value ?? const <Meme>[];
    final untagged = _untagged.apply(memes).length;
    final wanted = _query.trim().toLowerCase().replaceAll('#', '');
    final tags = [
      for (final tag in tagCounts.keys)
        if (tag.contains(wanted)) tag,
    ];

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.margin),
          child: SearchField(
            hint: 'Find a tag',
            onChanged: (query) => setState(() => _query = query),
          ),
        ),
        const Divider(),
        Expanded(
          child: tags.isEmpty
              ? const EmptyState(
                  icon: DuoIcons.searchOff,
                  title: 'No tag matches',
                )
              : ListView(
                  padding: const EdgeInsets.only(bottom: _bottomInset),
                  keyboardDismissBehavior: .onDrag,
                  children: [
                    for (final tag in tags) ...[
                      ListRow(
                        title: '#$tag',
                        value: '${tagCounts[tag]}',
                        onTap: () =>
                            Navigator.push(context, TagPage.route(tag)),
                      ),
                      const Divider(),
                    ],
                    if (untagged > 0 && wanted.isEmpty) ...[
                      ListRow(
                        icon: DuoIcons.untagged,
                        title: 'Untagged',
                        value: '$untagged',
                        onTap: () =>
                            Navigator.push(context, UntaggedPage.route()),
                      ),
                      const Divider(),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}
