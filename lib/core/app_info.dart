/// Facts about the app and who makes it. The one place to edit them.
///
/// A link left empty is simply not shown.
abstract final class AppInfo {
  static const name = 'Memizer';
  static const tagline = 'Your memes, out of your gallery.';

  static const developer = 'Alien501';

  /// Shown on the About page; the developer's initial stands in when this
  /// is empty or cannot be loaded.
  static const profilePicture =
      'https://avatars.githubusercontent.com/u/97647867';
  static const whyIBuiltIt =
      'I didn’t want my gallery to look like a meme database.';

  static const website = 'https://memizer.alien501.in';
  static const github = 'https://github.com/Alien501';

  /// The app's code, releases and issue tracker, at EscapeBranch.
  static const sourceCode = 'https://github.com/escapebranch/memizer';
  static const linkedIn = 'https://www.linkedin.com/in/vignesh501/';

  /// Where feedback goes.
  static const email = 'cvignesh404@gmail.com';

  /// A small JSON file describing the newest release; see `UpdateInfo`.
  /// Only fetched when the user taps "Check for updates".
  static const updateFeed = 'https://memizer.alien501.in/version.json';
}
