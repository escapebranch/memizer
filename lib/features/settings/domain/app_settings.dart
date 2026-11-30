import 'package:flutter/foundation.dart';

/// A folder outside the app that the user chose to keep backups in.
@immutable
class BackupFolder {
  const BackupFolder({required this.id, required this.label});

  /// What the platform needs to reach the folder again. Opaque to Dart.
  final String id;

  /// The folder as the user knows it, e.g. `Internal storage/Documents`.
  final String label;

  @override
  bool operator ==(Object other) =>
      other is BackupFolder && other.id == id && other.label == label;

  @override
  int get hashCode => Object.hash(id, label);
}

/// Which colours the app is drawn in.
enum Appearance {
  /// Follows the phone's light or dark setting.
  system('System'),
  light('Light'),
  dark('Dark');

  const Appearance(this.label);

  final String label;
}

/// The user's choices about how the app behaves.
@immutable
class AppSettings {
  const AppSettings({
    this.removeOriginals = true,
    this.onboarded = false,
    this.appearance = Appearance.system,
    this.backupFolder,
    this.lastBackupAt,
  });

  /// After photos and videos are imported from the gallery, ask the system
  /// to delete the originals, so a meme lives in the vault only.
  final bool removeOriginals;

  /// Whether the first-launch introduction has been completed.
  final bool onboarded;

  final Appearance appearance;

  /// Where automatic backups are written. Null means they are off.
  final BackupFolder? backupFolder;

  /// When the backup now in [backupFolder] was taken. Null until the first
  /// one succeeds.
  final DateTime? lastBackupAt;

  /// The nullable fields take getters so they can be cleared:
  /// `backupFolder: () => null`.
  AppSettings copyWith({
    bool? removeOriginals,
    bool? onboarded,
    Appearance? appearance,
    ValueGetter<BackupFolder?>? backupFolder,
    ValueGetter<DateTime?>? lastBackupAt,
  }) => AppSettings(
    removeOriginals: removeOriginals ?? this.removeOriginals,
    onboarded: onboarded ?? this.onboarded,
    appearance: appearance ?? this.appearance,
    backupFolder: backupFolder == null ? this.backupFolder : backupFolder(),
    lastBackupAt: lastBackupAt == null ? this.lastBackupAt : lastBackupAt(),
  );

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.removeOriginals == removeOriginals &&
      other.onboarded == onboarded &&
      other.appearance == appearance &&
      other.backupFolder == backupFolder &&
      other.lastBackupAt == lastBackupAt;

  @override
  int get hashCode => Object.hash(
    removeOriginals,
    onboarded,
    appearance,
    backupFolder,
    lastBackupAt,
  );
}
