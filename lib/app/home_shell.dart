import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/widgets/app_bottom_nav.dart';
import '../core/widgets/duo_icon.dart';
import '../core/widgets/logo_mark.dart';
import '../features/library/application/library_providers.dart';
import '../features/library/presentation/boards_page.dart';
import '../features/library/presentation/library_flows.dart';
import '../features/library/presentation/search_page.dart';
import '../features/library/presentation/tags_page.dart';
import '../features/library/presentation/vault_page.dart';
import '../features/library/presentation/widgets/import_button.dart';
import '../features/settings/presentation/settings_page.dart';
import '../features/soundboard/presentation/soundboard_page.dart';

/// The app's frame: the bar with the mark, search and settings, the four
/// tabs, and the import button. While it is up, media shared to the app and
/// new files in watched folders are brought in.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _tab = 0;

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => runAutoImport(context, ref),
    );
    ref.read(incomingMediaProvider).listen(() {
      if (mounted) importShared(context, ref);
    });
    // What was waiting when the app opened, once there is a screen to say
    // so on.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await importShared(context, ref);
      if (mounted) await runAutoImport(context, ref);
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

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
