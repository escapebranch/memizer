import 'package:shared_preferences/shared_preferences.dart';

import '../application/settings_store.dart';
import '../domain/app_settings.dart';

/// [SettingsStore] backed by the platform's key-value preferences.
class SharedPreferencesSettingsStore implements SettingsStore {
  SharedPreferencesSettingsStore(this._preferences);

  final SharedPreferences _preferences;

  static const _removeOriginals = 'remove_originals';
  static const _onboarded = 'onboarded';
  static const _appearance = 'appearance';
  static const _backupFolderId = 'backup_folder_id';
  static const _backupFolderLabel = 'backup_folder_label';
  static const _lastBackupAt = 'last_backup_at';

  @override
  AppSettings read() {
    const defaults = AppSettings();
    final folderId = _preferences.getString(_backupFolderId);
    final lastBackupAt = _preferences.getInt(_lastBackupAt);
    final appearance = _preferences.getString(_appearance);
    return AppSettings(
      removeOriginals:
          _preferences.getBool(_removeOriginals) ?? defaults.removeOriginals,
      onboarded: _preferences.getBool(_onboarded) ?? defaults.onboarded,
      // A name this version does not know falls back to the default.
      appearance:
          Appearance.values.asNameMap()[appearance] ?? defaults.appearance,
      backupFolder: folderId == null
          ? null
          : BackupFolder(
              id: folderId,
              label: _preferences.getString(_backupFolderLabel) ?? '',
            ),
      lastBackupAt: lastBackupAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(lastBackupAt),
    );
  }

  @override
  Future<void> write(AppSettings settings) async {
    await _preferences.setBool(_removeOriginals, settings.removeOriginals);
    await _preferences.setBool(_onboarded, settings.onboarded);
    await _preferences.setString(_appearance, settings.appearance.name);

    if (settings.backupFolder case final folder?) {
      await _preferences.setString(_backupFolderId, folder.id);
      await _preferences.setString(_backupFolderLabel, folder.label);
    } else {
      await _preferences.remove(_backupFolderId);
      await _preferences.remove(_backupFolderLabel);
    }

    if (settings.lastBackupAt case final time?) {
      await _preferences.setInt(_lastBackupAt, time.millisecondsSinceEpoch);
    } else {
      await _preferences.remove(_lastBackupAt);
    }
  }
}
