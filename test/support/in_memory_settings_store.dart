import 'package:memizer/features/settings/application/settings_store.dart';
import 'package:memizer/features/settings/domain/app_settings.dart';

/// Settings that live only as long as the test.
class InMemorySettingsStore implements SettingsStore {
  InMemorySettingsStore([this.settings = const AppSettings()]);

  AppSettings settings;

  @override
  AppSettings read() => settings;

  @override
  Future<void> write(AppSettings settings) async => this.settings = settings;
}
