# Working in this repo

Memizer is a Flutter app: a private meme vault (photos, videos, sounds) with
tags, boards, search, a soundboard and zip backup. README.md describes the
features and the folder layout; this file is the rules for changing the code.

## Commands

```sh
dart run tool/check.dart --fix     # format, analyze, test: run before finishing
flutter test test/features/library/library_backup_test.dart   # one file
cd android && ./gradlew app:connectedDebugAndroidTest   # sticker code, needs a device
```

CI runs `tool/check.dart` with the Flutter version pinned in
`.github/workflows/`. If `android/gradlew` is missing, any Flutter Android
build creates it.

Material widgets come from `package:material_ui/material_ui.dart`, not
`package:flutter/material.dart`, which Flutter has deprecated.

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
- **The app has no server and sends nothing about the user.** The one
  request it makes about itself is "Check for updates" in Settings (code in
  `features/about`), which reads `AppInfo.updateFeed` only when tapped. The
  feed is untrusted: `UpdateInfo.fromJson` accepts only an `https` download.
  Besides that, the About page loads `AppInfo.profilePicture`, and that
  is all: the typeface is bundled. Anything new that touches the network
  must be added to the README's privacy table and the website's policy.
- **Text is read off pictures on the device** (`TextExtractor`,
  `data/mlkit_text_extractor.dart`, used by `MemeTextExtraction` to suggest
  a title). Do not swap in a recognizer that uploads the picture.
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
- **Kotlin sources live in** `android/app/src/main/kotlin/in/alien501/memizer/`,
  matching the package `in.alien501.memizer`.
- **Boards are links.** `Meme.boardIds` lists the boards a meme is on;
  a board owns nothing. Deleting a board unlinks it from every meme
  (`LibraryRepository.deleteBoard`). Old backups carry one `board_id`,
  which `Meme.fromJson` still reads.
- **Media leaves the app through `PublicMedia`** (`data/public_media.dart`,
  channel `memizer/public_media`, `android/.../PublicMediaChannel.kt`):
  to the gallery or a picked folder. `MemeLibrary.moveOut` deletes a meme
  only after its save has succeeded.
- **Sticker packs are WhatsApp's interface, not ours.** The packs live on the
  Android side as files (`StickerPacks.kt`), because WhatsApp reads them
  through `StickerPackProvider.kt` even when Memizer is closed. Dart changes
  them through `StickerPacks` (`application/sticker_packs.dart`) and the
  `StickerPackStore` contract, over the channel `memizer/stickers`. The
  addresses, column names, sizes and limits are WhatsApp's
  (github.com/WhatsApp/stickers); break one and it refuses the whole pack.
  The provider is exported by necessity, so it must only ever serve files
  that `StickerPacks.file` approves, and only packs that are complete.
- **A pack is still or animated, for good.** `StickerPack.idFor` gives an
  animated pack another id, because WhatsApp fixes the kind when a pack is
  added. Never change `animated` under the same id.
- **Conversion is done without native libraries.** `StickerImages.kt` makes
  the images, `AnimatedWebp.kt` writes the animation container,
  `VideoFrames.kt` reads video in one pass, `StickerSounds.kt` makes the
  AAC. Frames are a megabyte each and Android 7 has little heap: do not hold
  more than `maxFrames`, or any frame twice.
- **Auto-import must never surprise.** `AutoImport`
  (`application/auto_import.dart`) records what a folder holds when it is
  added and imports only later arrivals; it deletes an original only if the
  user turned that on and the copy is in the vault. It runs when the app
  opens or resumes, not in the background; say so wherever it is described.
- **Files from other apps are untrusted** (`IncomingMediaChannel.kt`,
  `MediaCopies.kt`): only `content://` addresses are read, and names are
  stripped of anything that could be a path.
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

[DESIGN.md](DESIGN.md) is the full description; these are the rules that
follow from it.

- Black, white and greys only. Rounded corners, quiet borders, soft fills
  for depth; no shadows, no ripples. All values come from
  `core/theme/app_theme.dart` — no literal colours, font sizes or radii in
  widgets. Radii come from `AppRadius`; buttons and chips are pills
  (`AppRadius.pill`, `AppRadius.rFull`).
- One typeface, Uncut Sans, bundled in `assets/fonts/`. It is a variable
  font: set a weight with `style.weighted(600)`, not `fontWeight` alone,
  which a variable font ignores. Its heaviest weight is 700.
- Read styles through the context: `context.colorTokens`, `context.text`,
  `context.scheme`. Not the static `AppColors` / `AppTypography` classes —
  those are the theme's inputs, and going around the theme breaks dark
  mode.
- **Light and dark are one definition**: `AppTheme._build(scheme, tokens)`.
  Token names describe the light theme (`canvasWhite` is the page,
  `starkPrimary` the ink) and flip in dark. For surfaces that must stay
  black over media in both modes (full screen, play overlay), use
  `AppColorTokens.mediaBackdrop` / `onMediaBackdrop`.
- **A tint is the ink at low opacity** (`starkPrimary.withValues(alpha:
  0.08)`), never a new colour.
- **Icons are our own**: `DuoIcon(DuoIcons.vault)` from
  `core/widgets/duo_icon.dart`, never Material's `Icons`. They are drawn in
  code in two tones of one colour. Usually 20 px in `textSecondary`. To add
  one, draw it on the 24 × 24 grid, list it in `DuoIcons.all`, and check it
  on `docs/icons.png`.
- **Let the icon carry the meaning.** Where an icon says what an action is,
  the label shrinks to a word (`MenuLine` in menus, the dock on the meme
  page) and the full sentence goes in the tooltip.
- **The mark** is drawn by `core/widgets/logo_mark.dart`; the launcher icons
  come from the same numbers via `python3 tool/make_icons.py`. Change both
  together.
- **After changing the look**, regenerate the screenshots and banner; see
  CONTRIBUTING.md.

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
- Sentence case everywhere. Captions and chips are upper-case, heavy and
  widely spaced (`labelSmall`/`labelMedium`); upper-casing happens in the widget, not in
  the data.
- Facts about the app, its developer and its repository live in
  `core/app_info.dart`.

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
- Widget tests use `InMemoryLibraryRepository` from
  `test/support/in_memory_library.dart` (real I/O never completes in a
  widget test's fake clock) and pass `MemizerApp(theme: ThemeData())`, so
  they do not depend on the look.
- `tool/screenshots/` is not a test: it draws the pictures in `docs/`.
- New behaviour in `domain` or `application` comes with a test.
