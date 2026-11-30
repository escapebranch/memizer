import 'package:flutter_test/flutter_test.dart';
import 'package:memizer/features/settings/data/shared_preferences_settings_store.dart';
import 'package:memizer/features/settings/domain/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<SharedPreferencesSettingsStore> emptyStore() async {
    SharedPreferences.setMockInitialValues({});
    return SharedPreferencesSettingsStore(
      await SharedPreferences.getInstance(),
    );
  }

  test('a fresh install reads the defaults', () async {
    final store = await emptyStore();

    expect(store.read(), const AppSettings());
    expect(store.read().removeOriginals, isTrue);
  });

  test('everything written is read back', () async {
    final store = await emptyStore();
    final settings = AppSettings(
      removeOriginals: false,
      onboarded: true,
      appearance: Appearance.dark,
      backupFolder: const BackupFolder(id: 'id', label: 'Documents/Memes'),
      lastBackupAt: DateTime(2026, 11, 30, 10, 4),
    );

    await store.write(settings);

    expect(store.read(), settings);
  });

  test('clearing the backup folder is remembered', () async {
    final store = await emptyStore();
    await store.write(
      AppSettings(
        backupFolder: const BackupFolder(id: 'id', label: 'x'),
        lastBackupAt: DateTime(2026),
      ),
    );

    await store.write(const AppSettings());

    expect(store.read().backupFolder, isNull);
    expect(store.read().lastBackupAt, isNull);
  });
}
