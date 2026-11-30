import 'package:flutter/material.dart';

import '../../../core/widgets/empty_state.dart';
import '../domain/meme_filter.dart';
import 'widgets/meme_grid.dart';

/// The memes with no tags. Open one, tap edit, tag it — it leaves this list.
class UntaggedPage extends StatelessWidget {
  const UntaggedPage({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (context) => const UntaggedPage());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('No tags')),
      body: const MemeGrid(
        filter: MemeFilter(untaggedOnly: true),
        empty: EmptyState(
          icon: Icons.check_rounded,
          title: 'Everything is tagged',
          message: 'Every meme in your vault can be found by tag.',
        ),
      ),
    );
  }
}
