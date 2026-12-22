import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/duo_icon.dart';
import '../../../../core/widgets/list_row.dart';
import '../../../../core/widgets/row_group.dart';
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
        ListRow(
          icon: DuoIcons.cloudOff,
          title: 'Not backed up',
          value: '$unbacked',
          onTap: () => Navigator.push(context, BackupPage.route()),
        ),
      if (originals > 0)
        ListRow(
          icon: DuoIcons.phone,
          title: 'Originals on phone',
          value: '$originals',
          onTap: () => Navigator.push(context, OriginalsPage.route()),
        ),
      if (untagged > 0)
        ListRow(
          icon: DuoIcons.untagged,
          title: 'Untagged',
          value: '$untagged',
          onTap: () => Navigator.push(context, UntaggedPage.route()),
        ),
      if (duplicateSets > 0)
        ListRow(
          icon: DuoIcons.copy,
          title: 'Duplicates',
          value: '$duplicateSets',
          onTap: () => Navigator.push(context, DuplicatesPage.route()),
        ),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.margin,
        0,
        AppSpacing.margin,
        AppSpacing.md,
      ),
      child: RowGroup(children: rows),
    );
  }
}
