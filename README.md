# Memizer

A private vault for memes. Import photos, videos and sound clips; they move
into the app and, unless you turn it off, out of your gallery. Tag them, file
them on boards, find them fast, fire sounds from a soundboard, and share
anything back out.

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
  then the photo access prompt. The tutorial is also in Settings and About.
- **Delete without asking** (Android 12+): allow Memizer once, on the
  system's "media management" screen, and removing originals after an
  import no longer asks each time. Shown with its state in onboarding and
  Settings → Import.
- **Open a meme** to view or play it, edit it (title, tags, board) or delete
  it. Swipe sideways for the next or previous meme in the list it came
  from, up or down to go back to the grid. The editor offers the tags
  already in the vault. Then send it out: the system share sheet, straight
  to WhatsApp (Android), or onto the clipboard (pictures).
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
  are found by content hash (SHA-256), so only byte-identical files match; one tap keeps the oldest copy of a set.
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
  or restore one. Restoring merges — it never overwrites what is already in the vault.

- **About**: an app card (mark, version, website), a developer card
  (links from `core/app_info.dart`; empty ones are hidden), and Support
  (Check for updates, Tutorial, feedback, source code). **Check for
  updates** is the only time the app contacts a server about itself:
  it reads a small JSON file (`AppInfo.updateFeed` in `core/app_info.dart`)
  and offers the download if a newer version is listed.

  ```json
  { "version": "1.0.2", "url": "https://example.com/memizer.apk" }
  ```

## Run it

```sh
flutter pub get
flutter run
```

## Check it

```sh
flutter analyze   # must report no issues
flutter test
dart format .
```

## How the code is laid out

```
lib/
  main.dart                 composition root: opens storage, starts the app
  app/                      MaterialApp, onboarding and the tabbed shell
  core/
    app_info.dart           name, developer, website, update feed address
    theme/app_theme.dart    every colour, type style, spacing and radius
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

See [CLAUDE.md](CLAUDE.md) for the conventions to follow when changing code.
