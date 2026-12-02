import 'package:url_launcher/url_launcher.dart';

/// Opens web addresses in the phone's browser.
class LinkOpener {
  /// Returns false when nothing on the phone could open [address].
  Future<bool> open(Uri address) =>
      launchUrl(address, mode: LaunchMode.externalApplication);
}
