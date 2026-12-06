# Laternote architecture (MVP)

Living document. Update it in the same PR as the change it describes.

Laternote is local-only: letters live on the device, with no accounts, server or push service.

## Stack

- **Flutter** (stable channel), Dart 3
- **State management:** Riverpod 3 with code generation (`riverpod_annotation` + `riverpod_generator` + `build_runner`)
- **Navigation:** go_router
- **Storage:** `drift` (SQLite) for sealed letters, `flutter_secure_storage` for the draft and small flags
- **Notifications:** `flutter_local_notifications` with `timezone`
- **Models:** plain Dart classes, `sealed` classes for states/results, records where handy

## Folder structure (feature-first)

```
lib/
  main.dart
  app/                 # app widget, router, theme
  core/                # shared utils, errors, database provider
    ui/                # drawn widgets and their theme extension
  features/
    <feature>/
      data/            # repositories: the ONLY place that touches storage and the OS
      application/     # Riverpod providers / notifiers (business logic)
      presentation/    # screens & widgets (UI only)
test/                  # mirrors lib/
```

## App rules

- Widgets never touch the database, files or notification plugin directly. Flow: widget → provider/notifier → repository.
- Repositories are exposed through providers so tests can override them with fakes; drift tests use an in-memory database.
- Use `@riverpod` code generation, not hand-written providers.
- Async UI uses `AsyncValue` (`.when` / pattern matching); always handle loading and error.
- Errors from storage and plugins are caught in the repository and mapped to app-level errors in `core/`.
- There are no accounts. On first launch a short tutorial takes home's place (`features/tutorial/`) until it is skipped or finished; closed midway, it shows again. That it was seen is a flag in `flutter_secure_storage`; if it can't be read the app shows home, and a failed save still goes home. Settings replays the tutorial without touching the flag.

## Localization

- Flutter `gen-l10n` with ARB files in `lib/l10n/` (`app_en.arb` is the template, `app_it.arb` the Italian translation); the generated `AppLocalizations` is committed. Every user-facing string is an ARB key, and both files have the same keys.
- Supported locales: English and Italian. The app follows the device locale; any other locale gets English.
- `MaterialApp` uses `appLocalizationsDelegates` (`lib/app/localization.dart`): `AppLocalizations` plus `material_ui`'s Material/Cupertino/Widgets delegates, not the generated list, which points at `flutter_localizations`' Material delegate.
- Only presentation code produces text. Repositories and notifiers throw typed `AppError`s and validators return enums; widgets turn them into text (`core/error_message.dart`). Dates and times are formatted with `MaterialLocalizations`.
- Notification text is built on the device in the app's language.

## Look and feel

- "Knitted": warm, soft and homemade. A message is a letter on stitched cream fabric, in a felt envelope kept shut by a sewn-on button that comes undone when it opens.
- Light and dark: `MaterialApp` has `theme` and `darkTheme` and follows the OS setting (`ThemeMode.system`, no in-app toggle). Dark mode is deep bark-brown wool with brighter tomato/sage/mustard.
- `appTheme` and `appDarkTheme` (`app/theme.dart`) are built by one function from an oat/tomato/sage/mustard `ColorScheme` (light or dark) and a `Knit` set, Fredoka for all UI text, and the component themes (stitched cards, pill buttons and tabs). Presentation widgets take colors and text styles from the theme, never inline values. A test keeps key text colors at WCAG AA contrast in both themes.
- Fredoka and Caveat (SIL OFL, variable fonts) are bundled in `assets/fonts/` with their licences; fonts are never fetched at runtime.
- `Knit` (`core/ui/knit.dart`, `Knit.light` and `Knit.dark`) is a `ThemeExtension` for what Material has no role for: button, felt, thread and stitch colors, the handwritten letter style (Caveat), the wordmark and labels.
- `core/ui/stitches.dart` has the stitched shapes the theme uses (`StitchedBorder`, `StitchedPill`) and `Woven`, the fabric texture behind the main screens.
- `core/ui/` holds the drawn pieces (`ButtonSeal`, `Envelope`, `DatePatch`, `LetterPaper`, `Wordmark`), all `CustomPainter`, decorative to screen readers unless given a label.
- Sealing (review) and the first opening of a message are animated. Animations are skipped when the OS turns them off, a tap skips the opening, and neither changes what is saved or where the app goes.

## Storage

- Sealed letters live in one drift (SQLite) database in the app's documents directory. A letter has an ID (UUID), `body` (capped at 20,000 characters), `scheduled_for` (UTC), `timezone` (IANA zone at composition), `created_at`, `opened_at`, an optional `image` (blob, at most 5 MB) and an optional `place` (where it was written, in the writer's words: trimmed, never blank, at most 80 characters). The app shows opening times in the device's current zone, not the stored one.
- A letter is ready when `scheduled_for <= now` on the device clock; `opened_at` (null until first read) separates the inbox's new letters from the read archive and keeps the first time.
- Sealed letters are delete-only: the repository has no update for `body`, `image`, `place` or `scheduled_for`. The schema is defined only in drift tables.
- **Schema changes are migrations.** The database is the only copy of a user's letters, so every change to a drift table bumps `schemaVersion` by one and adds a step to the database's `MigrationStrategy`; a version is never edited after it is merged. Use `dart run drift_dev make-migrations` (it runs `schema dump` and `schema generate`): configured in `build.yaml`, it saves each version's snapshot in `drift_schemas/app_database/` and generates the step-by-step helpers and migration tests in `test/drift/`. Each migration has a test that migrates from every older snapshot to the new version, checks the resulting schema, and checks that existing rows survive. This is the only exception to the no-fallbacks rule.
- The database is included in the OS backup: iCloud/Finder device backup on iOS, Auto Backup and device transfer on Android (`allowBackup` on; the backup rules include only the database, so secure storage, whose Keystore key does not survive a restore, is left out). Restoring a backup brings the letters back.

### Fresh install

`flutter_secure_storage` on iOS is the Keychain, which survives uninstalling the app, while the app's files don't. Before the app starts (`main.dart` awaits `installReady`), `InstallRepository` (`features/install/`) looks for a marker file in the app support directory: if it is missing, this is a fresh install, so it clears the app's secure storage (draft, tutorial and notification flags) and writes the marker. A reinstall then starts like a first launch. If the check fails, the app starts anyway.

### Images

A letter can carry one image, picked from the device's photos (no camera) with `image_picker`, which `LetterImageRepository` is the only code to use. It uses the system photo picker, so no photo permission is asked (`requestFullMetadata: false`; iOS still needs the usage description in `Info.plist`). A picked image is scaled to at most 2048 px on its long side at JPEG quality 85, and rejected with an `ImageError` if it can't be decoded or is still over 5 MB. It is stored in the letter's row, so it is sealed, backed up, exported and deleted with the letter; the inbox and sealed lists never read it.

### Place

A letter can say where it was written, typed by hand in one line on the compose screen (no location permission, GPS or geocoding). A blank place is saved as none. Only the review screen and the opened letter show it, handwritten at the top right of the paper; lists, sealed entries and notifications never do.

### Drafts (pre-seal)

A letter starts as a draft: `DraftRepository` stores one draft per device (body, place, device-local delivery time) with `flutter_secure_storage` (encrypted at rest; on iOS Keychain `first_unlock_this_device`, so never in backups or moved to another device), keeps the draft's image as one file in the app's cache directory (`path_provider`; not backed up on either platform, and if the OS empties it the draft loses only its image), and the compose screen autosaves every edit to it, saves pending edits when the app is backgrounded, and says so when a save fails. Sealing is an explicit action; it validates a future time, inserts the letter, schedules its notification, then deletes the draft and its image. Once the insert succeeds the letter counts as sealed even if deleting the draft fails, so it is never sealed twice. A draft that can't be read is deleted.

## Ready notifications

- Each letter gets one local notification at `scheduled_for` (`zonedSchedule`, ID derived from the letter ID). iOS keeps only 64 pending per app, so only the 64 nearest letters are scheduled (on both platforms); the list is topped up on every start, after sealing, when notification permission is granted (the OS refuses schedules until then) and after deleting, which cancels that letter's notification. Starting also restores notifications that OS updates, reinstalls and restores drop.
- Android uses inexact alarms (`inexactAllowWhileIdle`), so no exact-alarm permission is asked and a small delay is fine; notifications are rescheduled after a reboot or app update.
- The notification says only that a letter is ready, in the device's language (resolved like the app's); the payload is the letter ID. Android notifications are `PRIVATE`. A tap opens the letter, or the inbox if it is gone, both when it launches the app and while it runs.
- The app asks for notification permission after the first seal, with an explanation first. The OS only reports on or off, so the app remembers that it asked to tell "not asked yet" from "denied". Once denied, the Settings row opens the app's notification settings on the device (`openAppNotificationSettings`), and the status is re-read when the app resumes. Without permission, ready letters still show in the inbox.
- **A seal is a promise, not a guarantee.** Release follows the device clock and the files are readable by the device owner, so someone who changes the clock or reads the database can open a letter early. That is accepted.

## Export and import

- Export writes all sealed letters (including `opened_at`) to one versioned JSON file that the user saves or shares through the OS. It is how to move letters to another device or keep a copy outside the OS backup. The file is not encrypted, and the app says so before exporting.
- Import reads such a file and adds the letters it does not have yet, matched by letter ID, then schedules their notifications. A file of an unknown version or invalid content is rejected as a whole.
- Format: UTF-8 JSON `{"format": "laternote-letters", "version": 3, "exportedAt", "letters": [...]}`, each letter with all its columns, times in ISO 8601 UTC, `image` in base64 or null and `place` as text or null (`features/messages/data/letters_file.dart`). The import runs in one transaction, so a failure adds nothing. Files are read up to 200 MB.
- Import also reads version 2 files (from before places) as letters with no place, and version 1 files (from before images) as letters with no image or place. This is an accepted exception to the no-fallbacks rule: those files exist outside the app, and a letter without an image or place is still a valid letter.
- Export and Import are in Settings. Export saves the file through the system save dialog or hands it to the share sheet (Android's share sheet can't save to Files). `file_picker` saves and picks files and `share_plus` shares them; `LetterFileRepository` is the only code that uses them.

## Privacy

Nothing leaves the device unless the user exports it or the OS backs it up. The app has no analytics and no network calls.

The only way out to the web is a low-key "Made by Althenos" line at the bottom of Settings: a tap opens https://althenos.com in the external browser (`url_launcher`, used only by `ExternalLinkRepository` in `features/settings/data/`), and a link that can't be opened shows a message.

## Environments

Android has `development` and `production` product flavors with distinct application IDs; iOS has matching schemes with distinct bundle IDs, so a development build never touches real letters. There is no runtime configuration or keys. Do not commit signing material. Android production releases are signed locally with an upload keystore kept outside the repo and read through the gitignored `android/key.properties`; without it a production release build fails. Signing and the version scheme are in `docs/environments.md`.

Each flavor has its own launcher icon (development: sage with a "DEV" patch); the launch screen is shared. Their source art in `assets/branding/` is painted by `tool/branding/` with the app's own painters; regenerate it and the native assets as described in `assets/branding/README.md`. The same tool paints the Play feature graphic and the App Store header and search results art in `docs/store/`.

## Decisions log

| Date | Decision | Why |
|------|----------|-----|
| 2026-11-15 | Riverpod 3 + codegen, go_router | Low boilerplate, testable without BuildContext, community default |
| 2026-11-18 | Unsealed drafts live only on the device (`flutter_secure_storage`), deleted on seal and discard; sealing is a separate explicit step | Lets people take their time writing while sealed letters stay final |
| 2026-11-22 | Localize with `gen-l10n` ARB files (English, Italian), following the device locale | Flutter's standard approach; typed errors keep strings out of data and application code |
| 2026-11-24 | "Knitted" look: theme plus `Knit` extension, drawn widgets in `core/ui/`, bundled Fredoka and Caveat | Letters to your future self should feel cozy, not formal; drawing in code needs no packages or image assets, and bundled fonts keep the app offline-safe |
| 2026-11-24 | Local-only: letters in a drift database included in OS backups, release by the device clock with `flutter_local_notifications`, no accounts, export/import to a file; Supabase and Firebase removed (last backend at tag `supabase-backend`) | A hobby app with no revenue can't pay for a hosted backend, and the free plan pauses and has no backups. drift gives typed queries, tested migrations and in-memory tests (over `sqflite`'s untyped SQL and unmaintained Isar/Hive); `flutter_local_notifications` is the standard for scheduled local notifications. Early opening by changing the clock is accepted |
| 2026-11-25 | Every drift schema change is a new `schemaVersion` with a migration tested against schema snapshots, from before the first release | Letters exist only on the device; a schema change without a migration would lose them |
| 2026-11-28 | Android production releases are signed locally from a keystore outside the repo via `android/key.properties`, with no debug-key fallback; development stays on the debug key | Signing material never enters the repo or CI; a production build signed with the debug key could not be uploaded or updated |
| 2026-12-01 | A short tutorial on first launch, replayable from Settings; its "seen" flag lives in `flutter_secure_storage` and never blocks home | People should know that sealing is final and letters stay on the device before writing one; reusing secure storage needs no new package, and Settings replays it |
| 2026-12-02 | A "Made by Althenos" line in Settings opens althenos.com in the external browser via `url_launcher`, only when tapped | A quiet way to find the maker without promotion; the browser does the networking, so the app itself stays offline. `url_launcher` is Flutter's standard plugin for this |
| 2026-12-04 | One optional image per letter, picked with `image_picker`, scaled down and stored as a blob in the letter's row; the draft's image is a file in the cache directory; export format version 2 carries it in base64 and import still reads version 1 | `image_picker` is Flutter's own plugin and uses the system photo picker, so no permission is asked. A blob in the row is inserted, backed up, exported and deleted with its letter, with no orphan files; secure storage isn't meant for megabytes, and the cache directory keeps the draft out of backups |
| 2026-12-04 | An optional typed place per letter, a nullable `place` column (schema v3) sealed with it and shown only when opened; export format version 3 carries it and import still reads versions 1 and 2 as letters with no place | Lets the writer say where they were without asking for location; free text needs no permission or package. Older export files exist outside the app, and a letter without a place is still valid |
| 2026-12-05 | A marker file in the app support directory detects a fresh install, which clears secure storage before anything reads it; a denied notification row opens the device settings via `flutter_local_notifications` | The iOS Keychain survives uninstall but notification permission doesn't, so a reinstall saw notifications as denied with no way to turn them on, skipped the tutorial and restored an old draft. A file the OS deletes with the app needs no new package |
