import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/app_version.dart';
import '../domain/update_info.dart';

/// Where the newest release is announced.
abstract interface class UpdateFeed {
  /// Throws when the feed cannot be reached or read.
  Future<UpdateInfo> latest();
}

/// How a check for updates stands.
sealed class UpdateStatus {
  const UpdateStatus();
}

class UpdateNotChecked extends UpdateStatus {
  const UpdateNotChecked();
}

class UpdateChecking extends UpdateStatus {
  const UpdateChecking();
}

class UpToDate extends UpdateStatus {
  const UpToDate();
}

class UpdateAvailable extends UpdateStatus {
  const UpdateAvailable(this.update);

  final UpdateInfo update;
}

class UpdateCheckFailed extends UpdateStatus {
  const UpdateCheckFailed();
}

/// Needs async setup, so `main` reads the version and overrides this.
final installedVersionProvider = Provider<AppVersion>(
  (ref) => throw UnimplementedError('Override installedVersionProvider'),
);

final updateFeedProvider = Provider<UpdateFeed>(
  (ref) => throw UnimplementedError('Override updateFeedProvider'),
);

/// Checks for a newer release, only ever when asked: the app makes no
/// network request about itself on its own.
class UpdateCheck extends Notifier<UpdateStatus> {
  @override
  UpdateStatus build() => const UpdateNotChecked();

  Future<void> run() async {
    if (state is UpdateChecking) return;
    state = const UpdateChecking();
    try {
      final latest = await ref.read(updateFeedProvider).latest();
      state = latest.version > ref.read(installedVersionProvider)
          ? UpdateAvailable(latest)
          : const UpToDate();
    } on Exception {
      // Offline, a server error, or a feed that does not parse.
      state = const UpdateCheckFailed();
    }
  }
}

final updateCheckProvider = NotifierProvider<UpdateCheck, UpdateStatus>(
  UpdateCheck.new,
);
