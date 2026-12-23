import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/choice_bar.dart';
import '../../../../core/widgets/duo_icon.dart';
import '../../../../core/widgets/list_row.dart';
import '../../../../core/widgets/row_group.dart';
import '../../../../core/widgets/section_label.dart';
import '../../application/library_providers.dart';
import '../../application/sound_player.dart';
import '../../domain/meme.dart';
import '../../domain/sticker_pack.dart';
import '../sticker_pack_page.dart';

/// How a sticker was changed; a null [sticker] means it was removed.
typedef StickerEdit = ({Sticker? sticker});

/// Lets the user choose a sticker's emoji and sound, or remove it. Null
/// when nothing was changed.
Future<StickerEdit?> showStickerSheet(BuildContext context, Sticker sticker) =>
    showModalBottomSheet<StickerEdit>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _StickerSheet(sticker: sticker),
    );

class _StickerSheet extends ConsumerWidget {
  const _StickerSheet({required this.sticker});

  final Sticker sticker;

  /// A few moods; WhatsApp only uses the emoji to find the sticker by.
  static const _emojis = [
    '😂', '😍', '😭', '😡', '😎', '😱', '🤔', '🙄', '👍', '👎', '🔥', '🎉', //
  ];

  Future<void> _chooseSound(BuildContext context, WidgetRef ref) async {
    final player = ref.read(soundPlayerProvider.notifier);
    final choice = await showModalBottomSheet<({String? source})>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _SoundSheet(sticker: sticker),
    );
    await player.stop();
    if (choice == null || !context.mounted) return;
    Navigator.pop(context, (
      sticker: sticker.copyWith(soundSource: () => choice.source),
    ));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sound = sticker.soundSource;
    final soundName = switch (sound) {
      null => 'None',
      _ when sound == sticker.source => 'Its own',
      // A sound deleted from the vault lives on in the pack.
      _ => ref.watch(memeProvider(sound))?.title ?? 'Kept in pack',
    };

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          spacing: AppSpacing.lg,
          children: [
            SizedBox(height: 160, child: StickerPicture(sticker: sticker)),
            ChoiceBar<String>(
              options: _emojis,
              labelOf: (emoji) => emoji,
              isSelected: (emoji) => emoji == sticker.emoji,
              onTap: (emoji) => Navigator.pop(context, (
                sticker: sticker.copyWith(emoji: emoji),
              )),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.margin,
              ),
              child: RowGroup(
                children: [
                  ListRow(
                    icon: DuoIcons.sound,
                    title: 'Sound',
                    subtitle: 'Plays when the sticker is tapped.',
                    value: soundName,
                    onTap: () => _chooseSound(context, ref),
                  ),
                  ListRow(
                    icon: DuoIcons.close,
                    title: 'Remove from pack',
                    onTap: () => Navigator.pop(context, (sticker: null)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The sounds a sticker could have: none, its own, or any in the vault.
class _SoundSheet extends ConsumerWidget {
  const _SoundSheet({required this.sticker});

  final Sticker sticker;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vault = ref.watch(memesProvider).value ?? const <Meme>[];
    final sounds = [
      for (final meme in vault)
        if (meme.type == MemeType.audio) meme,
    ];
    final isVideo =
        ref.watch(memeProvider(sticker.source))?.type == MemeType.video;
    final playing = ref.watch(soundPlayerProvider);

    void choose(String? source) => Navigator.pop(context, (source: source));

    Widget row(String title, String? source, {Widget? trailing}) => ListTile(
      leading: DuoIcon(
        source == sticker.soundSource ? DuoIcons.check : DuoIcons.sound,
      ),
      title: Text(title),
      trailing: trailing,
      onTap: () => choose(source),
    );

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.all(AppSpacing.margin),
              child: SectionLabel('Sound · first 10 seconds'),
            ),
            row('None', null),
            if (isVideo) row('Its own', sticker.source),
            for (final sound in sounds)
              row(
                sound.title,
                sound.id,
                trailing: IconButton(
                  onPressed: () =>
                      ref.read(soundPlayerProvider.notifier).toggle(sound),
                  tooltip: playing == sound.id ? 'Stop' : 'Play',
                  icon: DuoIcon(
                    playing == sound.id ? DuoIcons.stop : DuoIcons.play,
                  ),
                ),
              ),
            if (sounds.isEmpty)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.margin),
                child: Text('Import sounds to your vault to use them here.'),
              ),
          ],
        ),
      ),
    );
  }
}
