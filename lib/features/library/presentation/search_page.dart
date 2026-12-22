import 'package:material_ui/material_ui.dart';

import 'widgets/meme_search_view.dart';

/// Search across the whole vault. Opens with the keyboard up.
class SearchPage extends StatelessWidget {
  const SearchPage({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (context) => const SearchPage());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: const MemeSearchView(
        hint: 'Search titles and tags',
        autofocus: true,
      ),
    );
  }
}
