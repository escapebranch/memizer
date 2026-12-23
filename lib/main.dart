import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'app/memizer_app.dart';
import 'core/app_info.dart';
import 'features/about/application/update_check.dart';
import 'features/about/data/http_update_feed.dart';
import 'features/about/domain/app_version.dart';
import 'features/library/application/auto_backup.dart';
import 'features/library/application/library_providers.dart';
import 'features/library/data/app_database.dart';
import 'features/library/data/json_auto_import_store.dart';
import 'features/library/data/media_store.dart';
import 'features/library/data/sqlite_library_repository.dart';
import 'features/settings/application/settings_controller.dart';
import 'features/settings/data/shared_preferences_settings_store.dart';

/// Composition root: opens the vault's storage, then starts the app with it.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Application support is private to the app and hidden from the user's
  // file browser and gallery, which is the point of a vault.
  final support = await getApplicationSupportDirectory();
  final mediaDirectory = Directory(p.join(support.path, 'media'));
  await mediaDirectory.create(recursive: true);
  final database = await openAppDatabase(
    databaseFactory,
    p.join(support.path, 'memizer.db'),
  );

  final package = await PackageInfo.fromPlatform();

  final container = ProviderContainer(
    overrides: [
      libraryRepositoryProvider.overrideWithValue(
        SqliteLibraryRepository(database),
      ),
      mediaStoreProvider.overrideWithValue(MediaStore(mediaDirectory)),
      autoImportStoreProvider.overrideWithValue(
        JsonAutoImportStore(File(p.join(support.path, 'auto_import.json'))),
      ),
      settingsStoreProvider.overrideWithValue(
        SharedPreferencesSettingsStore(await SharedPreferences.getInstance()),
      ),
      installedVersionProvider.overrideWithValue(
        AppVersion.parse(package.version),
      ),
      updateFeedProvider.overrideWithValue(
        HttpUpdateFeed(Uri.parse(AppInfo.updateFeed)),
      ),
    ],
  );

  // Catches up memes imported before duplicate detection existed. Runs
  // alongside the UI; duplicates appear as their hashes land.
  unawaited(container.read(memeLibraryProvider).indexContent());

  // Starts the automatic backup watching the vault for changes.
  container.read(autoBackupProvider);

  runApp(
    UncontrolledProviderScope(container: container, child: const MemizerApp()),
  );
}
