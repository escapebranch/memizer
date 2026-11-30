import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../application/auto_backup.dart';
import '../../application/library_providers.dart';
import '../../domain/meme.dart';
import '../../domain/meme_filter.dart';
import '../backup_page.dart';
import '../duplicates_page.dart';
import '../originals_page.dart';
import '../untagged_page.dart';

/// Housekeeping the vault is asking for: memes that are in no backup,
/// originals still sitting outside the vault, memes with no tags (which
/// search cannot find by tag), and files stored more than once. Each row opens the page that fixes it. Takes no space when
/// there is nothing to do.
class AttentionStrip extends ConsumerWidget {
  const AttentionStrip({super.key});

  static const _untagged = MemeFilter(untaggedOnly: true);
  static const _withOriginal = MemeFilter(withOriginalOnly: true);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final memes = ref.watch(memesProvider).value ?? const <Meme>[];
    final untagged = _untagged.apply(memes).length;
    final originals = _withOriginal.apply(memes).length;
    final duplicateSets = ref.watch(duplicateGroupsProvider).length;

    final unbacked = ref.watch(unbackedCountProvider);

    final rows = [
      if (unbacked > 0)
        _AttentionRow(
          count: unbacked,
          label: unbacked == 1 ? 'meme not backed up' : 'memes not backed up',
          onTap: () => Navigator.push(context, BackupPage.route()),
        ),
      if (originals > 0)
        _AttentionRow(
          count: originals,
          label: originals == 1
              ? 'original still on your phone'
              : 'originals still on your phone',
          onTap: () => Navigator.push(context, OriginalsPage.route()),
        ),
      if (untagged > 0)
        _AttentionRow(
          count: untagged,
          label: untagged == 1 ? 'meme has no tags' : 'memes have no tags',
          onTap: () => Navigator.push(context, UntaggedPage.route()),
        ),
      if (duplicateSets > 0)
        _AttentionRow(
          count: duplicateSets,
          label: duplicateSets == 1
              ? 'set of duplicates'
              : 'sets of duplicates',
          onTap: () => Navigator.push(context, DuplicatesPage.route()),
        ),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.margin,
        0,
        AppSpacing.margin,
        AppSpacing.md,
      ),
      decoration: BoxDecoration(
        border: Border.all(color: context.colorTokens.borderHairline),
      ),
      child: Column(
        children: [
          for (final (index, row) in rows.indexed) ...[
            if (index > 0) const Divider(),
            row,
          ],
        ],
      ),
    );
  }
}

class _AttentionRow extends StatelessWidget {
  const _AttentionRow({
    required this.count,
    required this.label,
    required this.onTap,
  });

  final int count;
  final String label;
  final VoidCallback onTap;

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
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          child: Row(
            spacing: AppSpacing.sm,
            children: [
              Text(
                '$count',
                style: context.text.labelLarge?.copyWith(
                  color: colors.starkPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: context.text.labelMedium?.copyWith(
                    color: colors.textSecondary,
                  ),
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
