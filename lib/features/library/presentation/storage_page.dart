import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_bytes.dart';
import '../../../core/widgets/duo_icon.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_label.dart';
import '../application/library_providers.dart';
import '../domain/meme.dart';
import '../domain/storage_usage.dart';

/// How much space the vault takes on the device, and what takes it.
class StoragePage extends ConsumerWidget {
  const StoragePage({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (context) => const StoragePage());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Storage')),
      body: switch (ref.watch(storageUsageProvider)) {
        AsyncData(:final value) => _Usage(usage: value),
        AsyncError(:final error) => EmptyState(
          icon: DuoIcons.alert,
          title: 'Could not measure the vault',
          message: '$error',
        ),
        AsyncLoading() => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _Usage extends StatelessWidget {
  const _Usage({required this.usage});

  final StorageUsage usage;

  /// One shade per type, darkest first; the bar and the legend share them.
  static Color _shadeOf(BuildContext context, MemeType type) {
    final colors = context.colorTokens;
    return switch (type) {
      MemeType.image => colors.starkPrimary,
      MemeType.video => colors.textMuted,
      MemeType.audio => colors.borderStrong,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorTokens;
    final memes = usage.totalCount;

    return ListView(
      padding: AppSpacing.page,
      children: [
        const SectionLabel('Total'),
        const SizedBox(height: AppSpacing.xs),
        Text(
          formatBytes(usage.totalBytes),
          style: context.text.displaySmall?.copyWith(
            color: colors.starkPrimary,
          ),
        ),
        Text(
          '$memes ${memes == 1 ? 'meme' : 'memes'}, stored only in this app',
          style: context.text.bodyMedium?.copyWith(color: colors.textMuted),
        ),
        const SizedBox(height: AppSpacing.xl),
        if (usage.totalBytes > 0) ...[
          ClipRRect(
            borderRadius: AppRadius.rFull,
            child: SizedBox(
              height: AppSpacing.md,
              child: Row(
                // Without this the empty segments would have no height.
                crossAxisAlignment: .stretch,
                children: [
                  for (final type in MemeType.values)
                    if (usage.bytesOf(type) > 0)
                      Expanded(
                        // Flex is an int; bytes are exact enough for a bar.
                        flex: usage.bytesOf(type),
                        child: ColoredBox(color: _shadeOf(context, type)),
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        for (final type in MemeType.values) ...[
          _TypeRow(
            shade: _shadeOf(context, type),
            label: type.label,
            count: usage.countOf(type),
            bytes: usage.bytesOf(type),
            share: usage.totalBytes == 0
                ? 0
                : usage.bytesOf(type) / usage.totalBytes,
          ),
          const Divider(),
        ],
      ],
    );
  }
}

class _TypeRow extends StatelessWidget {
  const _TypeRow({
    required this.shade,
    required this.label,
    required this.count,
    required this.bytes,
    required this.share,
  });

  final Color shade;
  final String label;
  final int count;
  final int bytes;

  /// This type's fraction of the total, 0 to 1.
  final double share;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorTokens;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        spacing: AppSpacing.md,
        children: [
          SizedBox.square(
            dimension: AppSpacing.md,
            child: DecoratedBox(
              decoration: BoxDecoration(color: shade, shape: BoxShape.circle),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Text(label, style: context.text.bodyLarge),
                SectionLabel('$count · ${(share * 100).round()}%'),
              ],
            ),
          ),
          Text(
            formatBytes(bytes),
            style: context.text.labelLarge?.copyWith(
              color: colors.starkPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
