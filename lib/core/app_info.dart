/// Facts about the app and who makes it. The one place to edit them.
///
/// A link left empty is simply not shown.
abstract final class AppInfo {
  static const name = 'Memizer';
  static const tagline = 'Your memes, out of your gallery.';

  static const developer = 'Alien501';
  static const profilePicture = "https://avatars.githubusercontent.com/u/97647867";
  static const whyIBuiltIt =
      'I didn’t want my gallery to look like a meme database.';

  static const website = 'https://memizer.alien501.in';
  static const github = 'https://github.com/Alien501';
  static const linkedIn = 'https://www.linkedin.com/in/vignesh501/';

  /// Where feedback goes, e.g. `hello@alien501.in`.
  static const email = 'cvignesh404@gmail.com';

  /// A small JSON file describing the newest release; see `UpdateInfo`.
  /// Only fetched when the user taps "Check for updates".
  static const updateFeed = 'https://memizer.alien501.in/version.json';
}
