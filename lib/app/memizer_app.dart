import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../features/settings/application/settings_controller.dart';
import '../features/settings/domain/app_settings.dart';
import 'home_shell.dart';
import 'onboarding_page.dart';

/// The root widget: applies the theme and the saved appearance, and shows
/// onboarding until it has been completed once.
class MemizerApp extends ConsumerWidget {
  const MemizerApp({super.key, this.theme});

  /// Replaces both [AppTheme.light] and [AppTheme.dark]. Tests pass a plain
  /// theme so that they do not depend on the look.
  final ThemeData? theme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onboarded = ref.watch(
      settingsProvider.select((settings) => settings.onboarded),
    );
    final appearance = ref.watch(
      settingsProvider.select((settings) => settings.appearance),
    );

    return MaterialApp(
      title: 'Memizer',
      debugShowCheckedModeBanner: false,
      theme: theme ?? AppTheme.light(),
      darkTheme: theme ?? AppTheme.dark(),
      themeMode: switch (appearance) {
        Appearance.system => ThemeMode.system,
        Appearance.light => ThemeMode.light,
        Appearance.dark => ThemeMode.dark,
      },
      // Android's navigation bar is drawn by the system; without this it
      // stays light under a dark app.
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        final icons = dark ? Brightness.light : Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: icons,
            statusBarBrightness: dark ? Brightness.dark : Brightness.light,
            systemNavigationBarColor: Theme.of(context).scaffoldBackgroundColor,
            systemNavigationBarIconBrightness: icons,
          ),
          child: child!,
        );
      },
      home: onboarded ? const HomeShell() : const OnboardingPage(),
    );
  }
}
