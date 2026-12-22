import 'package:material_ui/material_ui.dart';

import '../domain/meme_filter.dart';
import 'widgets/meme_search_view.dart';

/// Every meme carrying [tag], with a search box to narrow them down.
class TagPage extends StatelessWidget {
  const TagPage({super.key, required this.tag});

  final String tag;

  static Route<void> route(String tag) =>
      MaterialPageRoute(builder: (context) => TagPage(tag: tag));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('#$tag')),
      body: MemeSearchView(
        within: MemeFilter(tags: {tag}),
        hint: 'Search in #$tag',
      ),
    );
  }
}
