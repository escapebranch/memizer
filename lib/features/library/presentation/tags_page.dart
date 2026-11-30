import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state.dart';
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
        icon: Icons.tag_rounded,
        title: 'No tags yet',
        message:
            'Open a meme and tap edit to tag it. '
            'Every tag you use is listed here.',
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
                  icon: Icons.search_off_rounded,
                  title: 'No tag matches',
                  message: 'Try fewer letters.',
                )
              : ListView(
                  padding: const EdgeInsets.only(bottom: _bottomInset),
                  keyboardDismissBehavior: .onDrag,
                  children: [
                    for (final tag in tags) ...[
                      _TagRow(
                        label: '#$tag',
                        count: tagCounts[tag]!,
                        onTap: () =>
                            Navigator.push(context, TagPage.route(tag)),
                      ),
                      const Divider(),
                    ],
                    if (untagged > 0 && wanted.isEmpty) ...[
                      _TagRow(
                        label: 'No tags',
                        count: untagged,
                        muted: true,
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

class _TagRow extends StatelessWidget {
  const _TagRow({
    required this.label,
    required this.count,
    required this.onTap,
    this.muted = false,
  });

  final String label;
  final int count;
  final VoidCallback onTap;

  /// For the row that is not a tag: the memes that have none.
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorTokens;

    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: .opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.margin,
            vertical: AppSpacing.lg,
          ),
          child: Row(
            spacing: AppSpacing.sm,
            children: [
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: context.text.labelLarge?.copyWith(
                    color: muted ? colors.textMuted : colors.starkPrimary,
                  ),
                ),
              ),
              Text(
                '$count',
                style: context.text.labelMedium?.copyWith(
                  color: colors.textMuted,
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: colors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
