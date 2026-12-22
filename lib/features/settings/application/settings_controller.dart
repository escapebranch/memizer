import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/app_settings.dart';
import 'settings_store.dart';

/// Needs async setup, so `main` creates the store and overrides this.
final settingsStoreProvider = Provider<SettingsStore>(
  (ref) => throw UnimplementedError('Override settingsStoreProvider'),
);

/// The current settings. Every change is saved as it is made.
class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.watch(settingsStoreProvider).read();

  Future<void> setRemoveOriginals(bool value) =>
      _update(state.copyWith(removeOriginals: value));

  Future<void> completeOnboarding() => _update(state.copyWith(onboarded: true));

  Future<void> setAppearance(Appearance value) =>
      _update(state.copyWith(appearance: value));

  /// Sets where automatic backups go, or turns them off with null. Either
  /// way the last-backup time is cleared: it described the old folder.
  Future<void> setBackupFolder(BackupFolder? folder) => _update(
    state.copyWith(backupFolder: () => folder, lastBackupAt: () => null),
  );

  /// Notes that the backup folder now holds a backup taken at [time].
  Future<void> recordBackup(DateTime time) =>
      _update(state.copyWith(lastBackupAt: () => time));

  Future<void> _update(AppSettings settings) {
    state = settings;
    return ref.read(settingsStoreProvider).write(settings);
  }
}

/// The settings as they stand, and through its notifier the way to change
/// them.
final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);
