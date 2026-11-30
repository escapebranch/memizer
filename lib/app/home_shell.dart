import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/widgets/app_bottom_nav.dart';
import '../core/widgets/logo_mark.dart';
import '../features/library/presentation/boards_page.dart';
import '../features/library/presentation/library_flows.dart';
import '../features/library/presentation/search_page.dart';
import '../features/library/presentation/storage_page.dart';
import '../features/library/presentation/tags_page.dart';
import '../features/library/presentation/vault_page.dart';
import '../features/library/presentation/widgets/import_button.dart';
import '../features/settings/presentation/settings_page.dart';
import '../features/soundboard/presentation/soundboard_page.dart';

enum _MenuAction { storage, settings, export, restore }

/// The app's frame: the bar with the mark and search, the four tabs, and
/// the import button.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _tab = 0;

  static const _tabs = [
    AppNavItem(label: 'Vault', icon: Icons.grid_view_rounded),
    AppNavItem(label: 'Tags', icon: Icons.tag_rounded),
    AppNavItem(label: 'Sounds', icon: Icons.graphic_eq_rounded),
    AppNavItem(label: 'Boards', icon: Icons.folder_rounded),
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
            icon: const Icon(Icons.search_rounded),
          ),
          PopupMenuButton<_MenuAction>(
            tooltip: 'Menu',
            onSelected: (action) => switch (action) {
              _MenuAction.storage => Navigator.push(
                context,
                StoragePage.route(),
              ),
              _MenuAction.settings => Navigator.push(
                context,
                SettingsPage.route(),
              ),
              _MenuAction.export => exportLibrary(context, ref),
              _MenuAction.restore => restoreLibrary(context, ref),
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: _MenuAction.storage, child: Text('Storage')),
              PopupMenuItem(
                value: _MenuAction.settings,
                child: Text('Settings'),
              ),
              PopupMenuItem(
                value: _MenuAction.export,
                child: Text('Export backup'),
              ),
              PopupMenuItem(
                value: _MenuAction.restore,
                child: Text('Restore backup'),
              ),
            ],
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
