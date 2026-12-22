import 'package:material_ui/material_ui.dart';

import '../core/widgets/app_bottom_nav.dart';
import '../core/widgets/duo_icon.dart';
import '../core/widgets/logo_mark.dart';
import '../features/library/presentation/boards_page.dart';
import '../features/library/presentation/search_page.dart';
import '../features/library/presentation/tags_page.dart';
import '../features/library/presentation/vault_page.dart';
import '../features/library/presentation/widgets/import_button.dart';
import '../features/settings/presentation/settings_page.dart';
import '../features/soundboard/presentation/soundboard_page.dart';

/// The app's frame: the bar with the mark, search and settings, the four
/// tabs, and the import button.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  static const _tabs = [
    AppNavItem(label: 'Vault', icon: DuoIcons.vault),
    AppNavItem(label: 'Tags', icon: DuoIcons.tag),
    AppNavItem(label: 'Sounds', icon: DuoIcons.sound),
    AppNavItem(label: 'Boards', icon: DuoIcons.board),
  ];

  /// One page per entry in [_tabs], in the same order.
  static const _pages = [
    VaultPage(),
    TagsPage(),
    SoundboardPage(),
    BoardsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const LogoMark(),
        actions: [
          IconButton(
            onPressed: () => Navigator.push(context, SearchPage.route()),
            tooltip: 'Search',
            icon: const DuoIcon(DuoIcons.search),
          ),
          IconButton(
            onPressed: () => Navigator.push(context, SettingsPage.route()),
            tooltip: 'Settings',
            icon: const DuoIcon(DuoIcons.settings),
          ),
        ],
      ),
      // IndexedStack keeps each tab's scroll position and filters alive.
      body: IndexedStack(index: _tab, children: _pages),
      floatingActionButton: const ImportButton(),
      bottomNavigationBar: AppBottomNav(
        items: _tabs,
        currentIndex: _tab,
        onTap: (index) => setState(() => _tab = index),
      ),
    );
  }
}
