# Contributing to Memizer

Thanks for taking the time. Bug reports, ideas and pull requests are all
welcome.

## Reporting a bug

[Open an issue](https://github.com/escapebranch/memizer/issues), or write to cvignesh404@gmail.com, with:

- the Memizer version (Settings → App → About),
- your phone and Android version,
- what you did, what you expected, and what happened instead.

For anything that could put someone's vault or phone at risk, see
[SECURITY.md](SECURITY.md) instead of opening a public issue.

## Setting up

You need the [Flutter SDK](https://docs.flutter.dev/get-started/install) on
the stable channel, and Android Studio or the Android command-line tools.

```sh
flutter pub get
flutter run
```

## Before you open a pull request

```sh
dart run tool/check.dart --fix
```

It formats, analyzes and tests; CI runs the same. If you touched the sticker
code in `android/`, also run its tests on a phone or emulator:

```sh
cd android && ./gradlew app:connectedDebugAndroidTest
```

CI uses the Flutter version named in `.github/workflows/`. Raise it there on
purpose, not by accident. Beyond that:

- Read [CLAUDE.md](CLAUDE.md), the short list of rules the code follows
  (the layers, where plugins are wrapped, how the UI is worded), and
  [DESIGN.md](DESIGN.md) for how it should look. Both are written for
  anyone changing the app, person or tool.
- New behaviour in `domain` or `application` comes with a test.
- Keep a pull request to one change, and say in its description what a user
  would notice.
- Add a line to the *Unreleased* section of [CHANGELOG.md](CHANGELOG.md)
  for anything a user would notice.

## Signing a release

Release builds read their signing key from `android/key.properties`, which
is never committed:

```properties
storeFile=upload-keystore.jks
storePassword=…
keyAlias=upload
keyPassword=…
```

`storeFile` is relative to `android/app/`. Without the file, a release build
is signed with the debug key. That is fine for trying a build, but Android
will refuse to install it over a published version, because the signatures
differ.

## Publishing a release

1. Set `version` in `pubspec.yaml` (for example `1.1.1+4`: the part after
   `+` is the build number and must go up every time).
2. Move the *Unreleased* notes in `CHANGELOG.md` under the new version.
3. Commit, then tag with the whole version and push:
   `git tag v1.1.1+4 && git push origin v1.1.1+4`.

The tag starts [.github/workflows/release.yml](.github/workflows/release.yml),
which checks the tag against `pubspec.yaml`, runs the tests, builds one APK
per CPU architecture plus a universal one, and attaches them to a GitHub
release with their SHA-256 checksums:

```
Memizer_universal.apk   Memizer_arm64-v8a.apk
Memizer_armeabi-v7a.apk Memizer_x86_64.apk    SHA256SUMS.txt
```

The website's download buttons and the app's update check point at those
names under `releases/latest/download/`, so they follow each release on
their own. Do not rename the files.

The workflow needs four secrets, named as in the other EscapeBranch apps:

| Secret | Holds |
| --- | --- |
| `KEYSTORE_BASE64` | the keystore file, base64-encoded (`base64 -i upload-keystore.jks`) |
| `KEYSTORE_PASSWORD` | the keystore's password |
| `KEY_ALIAS` | the key's alias |
| `KEY_PASSWORD` | the key's password |

Use the same key the published APKs were signed with, or existing installs
will not be able to update.

4. In `memizer-web`, set the new version on the page and in `version.json`,
   which is what the app's *Check for updates* reads. Do this after the
   release exists, so nobody is offered a download that is not there yet.

## Screenshots and the banner

The pictures in `docs/` are drawn from the app itself, so they never go
stale by hand:

```sh
flutter test tool/screenshots/screenshots_test.dart   # docs/screenshots/*.png, docs/icons.png
swift tool/make_banner.swift                          # docs/banner.png (macOS)
```

The first runs the real screens over the stand-in memes in
`tool/screenshots/samples/` (original drawings, free to publish; redraw them
with `swift tool/screenshots/make_samples.swift`). Run both after a change
to the look, and copy the results to `memizer-web/assets/`.
