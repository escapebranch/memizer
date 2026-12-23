![Memizer banner](docs/banner.png)

# Memizer

<div align="center">

<a href="https://github.com/escapebranch/memizer/releases">
  <img src="https://img.shields.io/github/downloads/escapebranch/memizer/total?style=for-the-badge&logo=android&label=Downloads&color=3DDC84" alt="Total downloads"/>
</a>
<a href="https://github.com/escapebranch/memizer/releases/latest">
  <img src="https://img.shields.io/github/v/release/escapebranch/memizer?style=for-the-badge&logo=flutter&logoColor=white&label=Latest&color=007AFF" alt="Latest version"/>
</a>
<a href="https://github.com/escapebranch/memizer/stargazers">
  <img src="https://img.shields.io/github/stars/escapebranch/memizer?style=for-the-badge&logo=github&color=FFD700" alt="Stars"/>
</a>

<br><br>

<a href="https://github.com/escapebranch/memizer/releases/latest/download/Memizer_universal.apk"><b>Download the APK</b></a> ·
<a href="https://memizer.alien501.in">Website</a> ·
<a href="CHANGELOG.md">Changelog</a> ·
<a href="CONTRIBUTING.md">Contributing</a>

</div>

Memizer is a private meme vault for Android, built with **Flutter**: photos,
videos, GIFs and sounds in one place, tagged, searchable and ready to send.
An [EscapeBranch](https://github.com/escapebranch) project.

Memes pile up in the camera roll, bury the real photos, and are never at
hand when the moment comes. Memizer moves them into a vault of their own.
Import a meme and, unless you turn that off, the original leaves your
gallery. Tag it, file it on a board, find it in a keystroke, and send it
anywhere in a tap.

- **Free.** No account, no ads, no analytics.
- **On your phone.** The vault lives in the app's private storage. Nothing
  is uploaded.
- **Not a trap.** Back up to a folder you choose, restore on any phone, and
  move anything back out to the gallery whenever you like.

## Gallery

<p align="center">
  <img src="docs/screenshots/vault-dark.png" width="24%" alt="The Vault, in dark mode" />
  <img src="docs/screenshots/meme-light.png" width="24%" alt="One meme, with its title, tags and share buttons" />
  <img src="docs/screenshots/sounds-dark.png" width="24%" alt="The soundboard" />
  <img src="docs/screenshots/search-light.png" width="24%" alt="Search" />
</p>
<p align="center">
  <img src="docs/screenshots/tags-light.png" width="24%" alt="Tags" />
  <img src="docs/screenshots/boards-dark.png" width="24%" alt="Boards" />
  <img src="docs/screenshots/settings-light.png" width="24%" alt="Settings" />
  <img src="docs/screenshots/vault-light.png" width="24%" alt="The Vault, in light mode" />
</p>

The memes in these pictures are stand-ins drawn for the purpose; the
screens are the app's own (see [Screenshots](CONTRIBUTING.md#screenshots-and-the-banner)).

## Installation

Download **[Memizer_universal.apk](https://github.com/escapebranch/memizer/releases/latest/download/Memizer_universal.apk)**
from the [latest release](https://github.com/escapebranch/memizer/releases/latest) and open it on a phone
running Android 7.0 or later. Smaller per-processor builds and SHA-256
checksums are on the same page. Later versions install over the current
one and keep your vault. Memizer is not on Google Play yet, and iOS is not
supported.

## What it does

| Tab | |
| --- | --- |
| **Vault** | Everything you have imported, newest first. Filter by photos, videos or sounds. |
| **Tags** | Every tag, most used first. Tap one for its memes, with a search box inside. |
| **Sounds** | Every sound as a pad. Tap to play, tap again to stop, long-press to edit. Search by title or tag. |
| **Boards** | Your own groups. A board links to memes in the vault; a meme can be on several. Add from the vault, or import straight onto a board. |

- **Search** from the magnifier in the top bar: matches titles and tags
  across the whole vault.
- **Import** with the **+** button: *Photos & videos* or *Files* (the way in
  for sounds).
- **Originals leave the gallery** after a gallery import (Settings → *Remove
  originals after import*, on by default). The phone asks for photo access
  once and confirms each deletion itself. With the setting off, or access
  refused, the system photo picker is used instead: no permission, and
  originals stay put.
- **Files picked through *Files*** (Android): after the import Memizer asks
  once whether to remove the originals. Any that stay — declined, or refused
  by where they are stored — are listed under *Originals* on the Vault, to
  remove all at once, a selection, or keep. On iOS the file browser only
  hands over copies, so these originals are left alone.
- **Onboarding** on first launch: a short tutorial (Why, What), then the
  set-up choices (remove originals, delete without asking, backup, restore),
  then the photo access prompt. The tutorial can be read again from Settings.
- **Delete without asking** (Android 12+): allow Memizer once, on the
  system's "media management" screen, and removing originals after an
  import no longer asks each time. Shown with its state in onboarding and
  Settings → Import.
- **Open a meme** to view or play it, edit it (title, tags, board) or delete
  it. In the editor, a picture's title can be filled in from the text on
  it, read on the phone (ML Kit). Swipe sideways for the next or previous meme in the list it came
  from, up or down to go back to the grid. The editor offers the tags
  already in the vault. Then send it out: the system share sheet, straight
  to WhatsApp (Android), or onto the clipboard (pictures).
- **WhatsApp stickers** (Android): select memes and choose *Make stickers*,
  open a board's menu, or tap *Sticker* on a meme. Name the pack, and give
  each sticker an emoji and, if you like, a sound: one from the vault or a
  video's own. GIFs and videos become animated stickers (their first ten
  seconds). WhatsApp takes packs of 3 to 30; a smaller one waits in
  *Boards → Sticker packs* until you finish it. Sounds need WhatsApp
  2.26.48.10 or later.
- **Auto-import** (Android, Settings → Import): choose gallery albums or
  folders to watch. What arrives in them joins the vault each time Memizer
  is opened; nothing runs in the background. Originals stay unless you turn
  on removing them.
- **Share to Memizer** (Android): from any app's share sheet.
- **Show in gallery for 5 minutes** (Android, on the meme page): puts a
  copy in the phone's gallery for apps that can only attach from there. The
  copy removes itself, even if Memizer is closed.
- **Move out of Memizer** (Android): one meme or a selection, to the gallery
  or a folder you choose. Each file is saved there before it leaves the
  vault. Nobody is locked in.
- **Light and dark**: Settings → *Appearance* (System, Light or Dark).
- **Counts everywhere**: per media type, per tag, per board, and "n of m" on
  every search.
- **Needs attention**, at the top of the Vault: memes in no backup,
  originals still on the phone, untagged memes, and duplicates. Duplicates
  are found by content hash (SHA-256), so only byte-identical files match;
  one tap keeps the oldest copy of a set.
- **Select many**: long-press a tile in any grid, tap more, then delete them
  together.
- **Full screen** for photos (pinch to zoom) and videos, from the meme page.
- **Settings** (the gear in the top bar) holds everything that is not a
  meme: Appearance, Import, Vault (Backup, Storage) and App (About).
- **Storage**: the vault's total size, split by media type.
- **Automatic backup** (Settings → Backup, onboarding, or the Vault's
  reminder):
  choose a folder once — phone storage or a cloud drive — and Memizer keeps
  one current `Memizer backup.zip` in it, rewritten a few seconds after the
  vault changes. It lives outside the app, so it survives an uninstall. The
  page shows where it is stored and when it was last written, and the Vault
  shows how many memes are in no backup.
- **Manual backup**, on the same page: export the whole vault as one zip,
  or restore one. Restoring merges — it never overwrites what is already in
  the vault.
- **Check for updates** (Settings → App): reads a small JSON file
  (`AppInfo.updateFeed` in `core/app_info.dart`) and offers the download if
  a newer version is listed. Only ever when tapped.

  ```json
  { "version": "1.0.3", "url": "https://example.com/memizer.apk" }
  ```

- **About**: an app card (mark, version, website), a developer card
  (links from `core/app_info.dart`; empty ones are hidden), and a way to
  send feedback.

## Privacy

Memizer has no server and collects nothing. It uses the network on two
occasions only:

| When | What | Where |
| --- | --- | --- |
| You tap **Check for updates** | Reads one small JSON file | `AppInfo.updateFeed` |
| You open **About** | Loads the developer's picture | GitHub |

Nothing leaves the vault unless you send it. When you add a sticker pack,
WhatsApp reads that pack's stickers and sounds from Memizer on the phone
itself, and only those. Auto-import looks only into the folders you chose.

Its typeface ships inside the app, and text recognition for titles runs on
the device. The full policy is at
[memizer.alien501.in/privacy](https://memizer.alien501.in/privacy.html).

## Development

You need the [Flutter SDK](https://docs.flutter.dev/get-started/install)
(stable channel) and, for Android, Android Studio or the command-line tools.

```sh
git clone https://github.com/escapebranch/memizer.git
cd memizer
flutter pub get
flutter run                              # on a connected phone or emulator
flutter build apk --release --split-per-abi
```

A release build is signed with your own key when `android/key.properties`
exists, and with the debug key otherwise;
[CONTRIBUTING.md](CONTRIBUTING.md#signing-a-release) has the details.

## Check it

```sh
dart run tool/check.dart          # format, analyze and test, side by side
dart run tool/check.dart --fix    # the same, fixing what it can first
```

CI runs the same on every push and pull request
([.github/workflows/ci.yml](.github/workflows/ci.yml)). Stickers depend on
Android itself, so they have tests that run on a phone or emulator:

```sh
flutter build apk --config-only   # once, to create android/gradlew
cd android && ./gradlew app:connectedDebugAndroidTest
```

Pushing a tag such as `v1.1.0+3` builds the signed APKs and attaches them to
a GitHub release ([.github/workflows/release.yml](.github/workflows/release.yml)).

## How the code is laid out

```
lib/
  main.dart                 composition root: opens storage, starts the app
  app/                      MaterialApp, onboarding and the tabbed shell
  core/
    app_info.dart           name, developer, website, update feed address
    theme/app_theme.dart    every colour, type style, spacing and radius
                            (the look is described in DESIGN.md)
    widgets/                design-system widgets with no feature knowledge
    utils/
  features/
    library/                the vault
      domain/               Meme, Board, MemeFilter, tags, the repository contract
      application/          use cases (MemeLibrary, LibraryBackup, SoundPlayer) and providers
      data/                 SQLite, the media directory, and plugin adapters
      presentation/         pages, widgets and user flows
    settings/               saved preferences, the Settings page
    about/                  the About page and the update check
    soundboard/             the Sounds tab, built on the library feature
```

Dependencies point one way: `presentation → application → domain`, and
`data` implements what `domain` and `application` declare. Pure Dart lives in
`domain`; every Flutter plugin is wrapped by one class in `data`.

Records live in SQLite (`memizer.db`); media files live beside it in a
`media/` directory, both inside the app's private support directory.

## Project documents

- [**Contributing guide**](CONTRIBUTING.md): setting up, checks, releases.
- [**Design**](DESIGN.md): how Memizer looks and why, with its
  [icon set](docs/icons.png).
- [**Conventions**](CLAUDE.md): the rules its code follows.
- [**Security policy**](SECURITY.md): how to report a vulnerability.
- [**Changelog**](CHANGELOG.md): what changed in each version.

## Made by

[Alien501](https://github.com/Alien501), at
[EscapeBranch](https://github.com/escapebranch). Feedback and bug reports
are welcome in the [issues](https://github.com/escapebranch/memizer/issues)
or at [cvignesh404@gmail.com](mailto:cvignesh404@gmail.com).
