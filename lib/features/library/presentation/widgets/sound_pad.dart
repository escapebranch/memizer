import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/duo_icon.dart';
import '../../application/sound_player.dart';
import '../../domain/meme.dart';

/// A button that plays a sound meme. Tap to play, tap again to stop; it
/// inverts to solid ink while its sound is playing.
class SoundPad extends ConsumerWidget {
  const SoundPad({super.key, required this.meme, this.onLongPress});

  final Meme meme;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playing = ref.watch(
      soundPlayerProvider.select((playingId) => playingId == meme.id),
    );
    final colors = context.colorTokens;
    final foreground = playing ? context.scheme.onPrimary : colors.starkPrimary;

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: '${playing ? 'Stop' : 'Play'} ${meme.title}',
      child: GestureDetector(
        onTap: () => ref.read(soundPlayerProvider.notifier).toggle(meme),
        onLongPress: onLongPress,
        child: Container(
          padding: AppSpacing.allSm,
          decoration: BoxDecoration(
            borderRadius: AppRadius.rMd,
            color: playing ? colors.starkPrimary : colors.surfaceSubtle,
            border: Border.all(
              color: playing ? colors.starkPrimary : colors.borderHairline,
            ),
          ),
          child: Column(
            mainAxisAlignment: .center,
            children: [
              DuoIcon(
                playing ? DuoIcons.stop : DuoIcons.play,
                color: foreground,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                meme.title.toUpperCase(),
                maxLines: 2,
                overflow: .ellipsis,
                textAlign: .center,
                style: context.text.labelSmall?.copyWith(color: foreground),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
