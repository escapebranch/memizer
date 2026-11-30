import '../domain/app_settings.dart';

/// Where settings are kept between launches.
abstract interface class SettingsStore {
  /// The saved settings, or the defaults when nothing has been saved.
  AppSettings read();

  Future<void> write(AppSettings settings);
}
