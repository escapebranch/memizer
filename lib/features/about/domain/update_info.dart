import 'package:flutter/foundation.dart';

import 'app_version.dart';

/// The newest release, as the update feed describes it:
///
/// ```json
/// { "version": "1.0.2", "url": "https://example.com/memizer.apk" }
/// ```
@immutable
class UpdateInfo {
  const UpdateInfo({required this.version, required this.download});

  /// Throws [FormatException] when [json] is not a usable release: the feed
  /// is read off the network, so nothing in it is trusted. The download
  /// must be an `https` address.
  factory UpdateInfo.fromJson(Object? json) {
    if (json case {'version': final String version, 'url': final String url}) {
      final download = Uri.tryParse(url);
      if (download != null &&
          download.isScheme('https') &&
          download.host.isNotEmpty) {
        return UpdateInfo(
          version: AppVersion.parse(version),
          download: download,
        );
      }
    }
    throw FormatException('Not a valid update feed', json);
  }

  final AppVersion version;
  final Uri download;
}
