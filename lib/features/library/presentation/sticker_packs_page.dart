import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/duo_icon.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/list_row.dart';
import '../application/sticker_packs.dart';
import '../domain/sticker_pack.dart';
import 'sticker_flows.dart';
import 'sticker_pack_page.dart';
import 'vault_picker_page.dart';

/// Every sticker pack, to open, finish or add to.
class StickerPacksPage extends ConsumerWidget {
  const StickerPacksPage({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (context) => const StickerPacksPage());

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final picked = await Navigator.push(
      context,
      VaultPickerPage.route(title: 'New pack', where: canBeSticker),
    );
    if (picked == null || !context.mounted) return;
    await makeStickerPack(context, ref, picked);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final packs = ref.watch(stickerPacksProvider).value ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sticker packs'),
        actions: [
          IconButton(
            onPressed: () => _create(context, ref),
            tooltip: 'New pack',
            icon: const DuoIcon(DuoIcons.add),
          ),
        ],
      ),
      body: packs.isEmpty
          ? const EmptyState(
              icon: DuoIcons.sticker,
              title: 'No sticker packs yet',
              message: 'Tap + to make one from your vault.',
            )
          : ListView.separated(
              itemCount: packs.length,
              separatorBuilder: (context, _) => const Divider(),
              itemBuilder: (context, index) {
                final pack = packs[index];
                return ListRow(
                  icon: pack.animated ? DuoIcons.play : DuoIcons.sticker,
                  title: pack.name,
                  subtitle: pack.isComplete
                      ? null
                      : '${StickerPackRules.minStickers - pack.stickers.length}'
                            ' more to finish',
                  value: '${pack.stickers.length}',
                  onTap: () => Navigator.push(
                    context,
                    StickerPackPage.route(
                      existing: pack,
                      name: pack.name,
                      stickers: pack.stickers,
                    ),
                  ),
                );
              },
            ),
    );
  }
}
