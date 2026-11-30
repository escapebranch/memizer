import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/section_label.dart';
import '../../library/application/library_providers.dart';
import '../../library/domain/meme.dart';
import '../../library/domain/meme_filter.dart';
import '../../library/presentation/meme_detail_page.dart';
import '../../library/presentation/widgets/sound_pad.dart';

/// Every sound in the vault as a pad: tap to fire it, tap again to cut it
/// off, long-press to open it for editing. Type to narrow the pads by title
/// or tag.
class SoundboardPage extends ConsumerStatefulWidget {
  const SoundboardPage({super.key});

  @override
  ConsumerState<SoundboardPage> createState() => _SoundboardPageState();
}

class _SoundboardPageState extends ConsumerState<SoundboardPage> {
  String _query = '';

  static const _allSounds = MemeFilter(type: MemeType.audio);

  /// Leaves the last row clear of the floating import button.
  static const _bottomInset = 96.0;

  @override
  Widget build(BuildContext context) {
    final memes = ref.watch(memesProvider).value ?? const <Meme>[];
    final sounds = _allSounds.apply(memes);

    if (sounds.isEmpty) {
      return const EmptyState(
        icon: Icons.graphic_eq_rounded,
        title: 'No sounds yet',
        message:
            'Tap + and choose Files to import audio clips. '
            'Each one becomes a pad you can fire here.',
      );
    }

    final found = MemeFilter(query: _query).apply(sounds);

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
            hint: 'Search sounds',
            onChanged: (query) => setState(() => _query = query),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.margin,
            vertical: AppSpacing.md,
          ),
          child: SectionLabel('${found.length} of ${sounds.length}'),
        ),
        Expanded(
          child: found.isEmpty
              ? const EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'No sound matches',
                  message: 'Try fewer words.',
                )
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.margin,
                    0,
                    AppSpacing.margin,
                    _bottomInset,
                  ),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 140,
                    mainAxisSpacing: AppSpacing.sm,
                    crossAxisSpacing: AppSpacing.sm,
                  ),
                  keyboardDismissBehavior: .onDrag,
                  itemCount: found.length,
                  itemBuilder: (context, index) {
                    final sound = found[index];
                    return SoundPad(
                      key: ValueKey(sound.id),
                      meme: sound,
                      onLongPress: () => Navigator.push(
                        context,
                        MemeDetailPage.route(among: found, open: sound),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
