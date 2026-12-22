import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/duo_icon.dart';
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
      appBar: AppBar(title: const Text('Untagged')),
      body: const MemeGrid(
        filter: MemeFilter(untaggedOnly: true),
        empty: EmptyState(icon: DuoIcons.check, title: 'Everything is tagged'),
      ),
    );
  }
}
