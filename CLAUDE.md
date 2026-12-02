# Working in this repo

Memizer is a Flutter app: a private meme vault (photos, videos, sounds) with
tags, boards, search, a soundboard and zip backup. README.md describes the
features and the folder layout; this file is the rules for changing the code.

## Commands

```sh
flutter analyze        # must stay at "No issues found"
flutter test           # must stay green
dart format .          # run before finishing
flutter test test/features/library/library_backup_test.dart   # one file
```

## Architecture rules

- **Layers, per feature:** `domain` (pure Dart models and contracts) ←
  `application` (use cases, Riverpod providers) ← `presentation` (widgets).
  `data` implements contracts and wraps plugins. `domain` imports nothing
  from the other layers.
- **One wrapper per plugin, in `data/`.** Widgets and use cases never import
  `image_picker`, `file_picker`, `share_plus`, `audioplayers`, `sqflite` and
  so on directly. This is what keeps them testable.
- **Two things have no plugin and use this app's own platform channel,**
  `memizer/share`: copying a file to the clipboard and sending it to
  WhatsApp. Dart side: `data/file_sharer.dart`. Native side:
  `android/.../MainActivity.kt` (+ `MediaFileProvider`, `res/xml/media_paths.xml`)
  and `ios/Runner/AppDelegate.swift`. Change all three together.
  A second channel, `memizer/backup_folder`, holds on to a user-chosen
  folder and writes backups into it: `data/backup_folder_access.dart`,
  `android/.../BackupFolderChannel.kt`, and the "Backup folder" part of
  `AppDelegate.swift`.
- **The app talks to the network only when asked.** The one request it
  makes about itself is "Check for updates" on the About page
  (`features/about`), which reads `AppInfo.updateFeed`. The feed is
  untrusted: `UpdateInfo.fromJson` accepts only an `https` download.
- **All dependencies come from providers** in
  `features/library/application/library_providers.dart`. `main.dart` overrides
  the two that need async setup; tests override with fakes.
- **`MemeLibrary` is the only place that creates or deletes a meme**, because
  a meme is a database row *and* files on disk, and they must change together.
- **Media is addressed by bare file name**, resolved through `MediaStore`.
  Never store an absolute path: the app container moves between launches on
  iOS.
- **Duplicates are exact matches only**: `Meme.contentHash` is the SHA-256
  of the file, set at import and backfilled by `MemeLibrary.indexContent`.
  Write it with `LibraryRepository.setContentHash`, never by re-saving a
  whole meme read earlier — that would undo edits made in the meantime.
- **Two ways to pick from the gallery, chosen in `importMemes`:**
  `DeviceGallery` (in-app picker, needs photo permission, can delete the
  originals) when "remove originals" is on and access is granted; otherwise
  `DeviceMediaPicker` (system picker, no permission, cannot delete).
- **Originals of file-browser imports** (Android) are tracked on the meme:
  `Meme.originalLocation` is the picked document's URI, for which the picker
  took lasting delete permission. `MemeLibrary.removeOriginals` deletes it
  through `OriginalsAccess` (`data/document_originals_access.dart`, channel
  `memizer/originals`, `android/.../OriginalsChannel.kt`);
  `keepOriginals` forgets it. Every such permission must end up used or
  released — Android caps how many an app may hold. Locations never go into
  a backup. Write the field with `LibraryRepository.setOriginalLocation`,
  for the same reason as `setContentHash`.
- **Boards are links.** `Meme.boardIds` lists the boards a meme is on;
  a board owns nothing. Deleting a board unlinks it from every meme
  (`LibraryRepository.deleteBoard`). Old backups carry one `board_id`,
  which `Meme.fromJson` still reads.
- **Media leaves the app through `PublicMedia`** (`data/public_media.dart`,
  channel `memizer/public_media`, `android/.../PublicMediaChannel.kt`):
  to the gallery or a picked folder. `MemeLibrary.moveOut` deletes a meme
  only after its save has succeeded.
- **Temporary gallery copies must always come back out.**
  `TemporaryCopies.kt` records each copy and its expiry *before* writing
  it, and `sweep` deletes what has expired — called by an in-app timer, a
  WorkManager job (app killed, phone restarted) and `onResume`. Any new
  way of placing a temporary copy goes through `TemporaryCopies.track`.
- **Deleting without asking** rests on Android's `MANAGE_MEDIA`, granted
  by the user on a system screen (`MediaManagementChannel.kt`,
  `data/media_management.dart`). With it, gallery deletes skip the system
  prompt and the app skips its own confirmation after a Files import. The
  state is re-read on resume (`silentDeleteProvider`).
- **An original is deleted only after its copy is in the vault** — only
  paths in `ImportResult.importedPaths` are passed to `DeviceGallery.delete`.
  Keep it that way: this is the one place the app destroys user data outside
  its own storage.
- **Vault media lives in app-private storage and dies with an uninstall.**
  The automatic backup (`application/auto_backup.dart`) is the only thing
  that outlives it. When writing into the backup folder, write the new file
  completely before removing the old one — on both platforms.
- **File names read from a backup are untrusted.** Check
  `MediaStore.isSafeName` before resolving one.
- **Flows that await** (`presentation/library_flows.dart`) read everything
  they need from `ref` before the first `await`, and check `context.mounted`
  after it.

## UI rules

**Look**

- Black, white and greys only. Square corners, hairline borders, no shadows,
  no ripples. All values come from `core/theme/app_theme.dart` — no literal
  colours, font sizes or radii in widgets.
- Read styles through the context: `context.colorTokens`, `context.text`,
  `context.scheme`. Not the static `AppColors` / `AppTypography` classes —
  those are the theme's inputs, and going around the theme breaks widget
  tests (the real theme downloads fonts) and dark mode.
- **Light and dark are one definition**: `AppTheme._build(scheme, tokens)`.
  Token names describe the light theme (`canvasWhite` is the page,
  `starkPrimary` the ink) and flip in dark. For surfaces that must stay
  black over media in both modes (full screen, play overlay), use
  `AppColorTokens.mediaBackdrop` / `onMediaBackdrop`.
- **Icons are quiet**: outlined or rounded Material icons, 20 px,
  `textSecondary`. One per row at most, and only where it helps scanning.
- **The mark** is drawn by `core/widgets/logo_mark.dart`; the launcher icons
  come from the same numbers via `python3 tool/make_icons.py`. Change both
  together.

**Structure**

- **A screen is a few groups, top to bottom.** Related controls go in a
  `RowGroup` with a caption; each line is a `ListRow` (icon, title, at most
  one short subtitle, then a value, a switch or a chevron). Do not hand-roll
  rows or use `ListTile`.
- **Detail lives one level down.** A row states what a thing is and its
  current state (`Backup · On`); the page it opens holds the rest. Nothing
  is explained twice: if two screens need the same control, they share the
  widget (`BackupRow`, `RemoveOriginalsTile`).
- **Settings is the hub** for everything that is not a meme: appearance,
  import, vault upkeep (backup, storage), and the app (About, updates).
  New options go into one of its groups, not into the home bar.
- Generic widgets go in `core/widgets/` and know nothing about memes.

**Words**

- **Say it once, in a few words.** Labels are nouns or verbs, not
  sentences. A subtitle is one short sentence. No paragraph explains how
  the app works; the only running text allowed is a single line where the
  user is about to lose something (uninstalling, deleting, moving out).
- Empty states are a title; add a message only when the next step is not
  obvious.
- Sentence case everywhere. Captions and chips are upper-case mono
  (`labelSmall`/`labelMedium`); upper-casing happens in the widget, not in
  the data.
- Facts about the app and its developer live in `core/app_info.dart`.

## Changing the data model

- Adding a column: bump `version` in `data/app_database.dart`, add an
  `onUpgrade` step, and update `toJson`/`fromJson` on the model. The same
  JSON is the backup format, so old backups must still parse — make new
  fields optional in `fromJson`.
- A breaking backup change needs a new `_version` in `LibraryBackup` and a
  reader for the old one.

## Tests

- Logic is tested against a real SQLite database and real files in a temp
  directory: `test/support/test_vault.dart`.
- Widget tests use `InMemoryLibraryRepository` (real I/O never completes in
  a widget test's fake clock) and pass `MemizerApp(theme: ThemeData())`.
- New behaviour in `domain` or `application` comes with a test.
