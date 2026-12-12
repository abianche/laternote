# Laternote architecture (MVP)

Living document. Update it in the same PR as the change it describes.

Laternote is local-only: letters live on the device, with no accounts, server or push service.

## Stack

- **Flutter** (stable channel), Dart 3
- **State management:** Riverpod 3 with code generation (`riverpod_annotation` + `riverpod_generator` + `build_runner`)
- **Navigation:** go_router
- **Storage:** `drift` (SQLite) for sealed letters, `flutter_secure_storage` for the draft and small flags and preferences
- **Notifications:** `flutter_local_notifications` with `timezone`
- **Voice messages:** `record` for the microphone, `audioplayers` for playback, `app_settings` to open the device settings when the microphone is off
- **Printing:** `pdf` and `image` to build a letter's PDF on the device, `printing` for the system print dialog
- **Native code:** `pigeon` (dev dependency) generates the typed channel that hands letter files opened from other apps to Dart; the Kotlin and Swift sides live in the app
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

## Areas

Each area has a `CLAUDE.md` with its flows, rules and reasons.

- [App](../lib/app/CLAUDE.md): startup, routes, opening letters from notifications and letter files opened with the app.
- [Drawn UI](../lib/core/ui/CLAUDE.md): the `Knit` theme extension, stitched shapes and the painted envelopes, button, patches, paper and app icon.
- [Messages](../lib/features/messages/CLAUDE.md): drafts, writing prompts, sealing, the Sealed and Inbox lists, opening, deleting, images, voice messages, places, printing and PDFs, export and import, giving and receiving letters.
- [Notifications](../lib/features/notifications/CLAUDE.md): one local notification per letter, and notification permission.
- [Install](../lib/features/install/CLAUDE.md): a fresh install clears secure storage left by an earlier one.
- [Tutorial](../lib/features/tutorial/CLAUDE.md): the first-launch tutorial and its replay.
- [Settings](../lib/features/settings/CLAUDE.md): the Settings screen, appearance, privacy notice, open-source licenses and "Made by Althenos" link.
- [Tools](../tool/CLAUDE.md): paint the icons and store art, and take the store screenshots.

## App rules

- Widgets never touch the database, files or notification plugin directly. Flow: widget → provider/notifier → repository.
- Repositories are exposed through providers so tests can override them with fakes; drift tests use an in-memory database.
- Use `@riverpod` code generation, not hand-written providers.
- Async UI uses `AsyncValue` (`.when` / pattern matching); always handle loading and error.
- Errors from storage and plugins are caught in the repository and mapped to app-level errors in `core/`.
- There are no accounts. On first launch a short tutorial takes home's place until it is skipped or finished, and it never keeps anyone from home.

## Localization

- Flutter `gen-l10n` with ARB files in `lib/l10n/` (`app_en.arb` is the template, `app_it.arb` the Italian translation); the generated `AppLocalizations` is committed. Every user-facing string is an ARB key, and both files have the same keys.
- Supported locales: English and Italian. The app follows the device locale; any other locale gets English.
- `MaterialApp` uses `appLocalizationsDelegates` (`lib/app/localization.dart`): `AppLocalizations` plus `material_ui`'s Material/Cupertino/Widgets delegates, not the generated list, which points at `flutter_localizations`' Material delegate.
- Only presentation code produces text. Repositories and notifiers throw typed `AppError`s and validators return enums; widgets turn them into text (`core/error_message.dart`). Dates and times are formatted with `MaterialLocalizations`.
- Notification text is built on the device in the app's language.

## Look and feel

- "Knitted": warm, soft and homemade. A message is a letter on stitched cream fabric, in a felt envelope kept shut by a sewn-on button that comes undone when it opens.
- Light and dark: `MaterialApp` has `theme` and `darkTheme` and follows the OS setting unless the user picks Light or Dark in [Settings](../lib/features/settings/CLAUDE.md). The launch screen is native and always follows the OS. Dark mode is deep bark-brown wool with brighter tomato/sage/mustard.
- `appTheme` and `appDarkTheme` (`app/theme.dart`) are built by one function from an oat/tomato/sage/mustard `ColorScheme` (light or dark) and a `Knit` set, Fredoka for all UI text, and the component themes (stitched cards, pill buttons and tabs). Presentation widgets take colors and text styles from the theme, never inline values. A test keeps key text colors at WCAG AA contrast in both themes.
- Fredoka and Caveat (SIL OFL, variable fonts) are bundled in `assets/fonts/` with their licences, which Settings shows with the packages'; fonts are never fetched at runtime.
- Drawn pieces and the `Knit` extension live in `core/ui/` ([Drawn UI](../lib/core/ui/CLAUDE.md)).
- Animations are skipped when the OS turns them off and never change what is saved or where the app goes.

## Storage

- Sealed letters live in one drift (SQLite) database in the app's documents directory. A letter has an ID (UUID), `body` (capped at 20,000 characters), `scheduled_for` (UTC; null while a letter that opens when the user chooses is sealed), an optional `open_when` note (trimmed, never blank, at most 80 characters), `timezone` (IANA zone at composition), `created_at`, `opened_at`, an optional `image` (blob, at most 5 MB), an optional `place` (where it was written, in the writer's words: trimmed, never blank, at most 80 characters), an optional `audio` (voice message, m4a blob, at most 2 MB) and an optional `sender` (who gave it, for a letter received from someone else: trimmed, never blank, at most 40 characters; null for the user's own). The app shows opening times in the device's current zone, not the stored one.
- A letter is ready when `scheduled_for <= now` on the device clock; opening a letter that opens when the user chooses sets `scheduled_for` to that moment; `opened_at` (null until first read) separates the inbox's new letters from the read archive and keeps the first time.
- The schema is defined only in drift tables.
- **Schema changes are migrations.** The database is the only copy of a user's letters, so every change to a drift table bumps `schemaVersion` by one and adds a step to the database's `MigrationStrategy`; a version is never edited after it is merged. Use `dart run drift_dev make-migrations` (it runs `schema dump` and `schema generate`): configured in `build.yaml`, it saves each version's snapshot in `drift_schemas/app_database/` and generates the step-by-step helpers and migration tests in `test/drift/`. Each migration has a test that migrates from every older snapshot to the new version, checks the resulting schema, and checks that existing rows survive. This and reading older export files ([Messages](../lib/features/messages/CLAUDE.md)) are the only exceptions to the no-fallbacks rule.
- The database is included in the OS backup: iCloud/Finder device backup on iOS, Auto Backup and device transfer on Android (`allowBackup` on; the backup rules include only the database, so secure storage, whose Keystore key does not survive a restore, is left out). Restoring a backup brings the letters back.
- **A seal is a promise, not a guarantee.** Release follows the device clock and the files are readable by the device owner, so someone who changes the clock or reads the database can open a letter early. That is accepted. The same holds for a letter given as a file: it is compressed, not encrypted, so it can be read early with some effort, and anyone the file reaches, also by forwarding, can add it.

## Privacy

Nothing leaves the device unless the user exports, shares, gives or prints it, or the OS backs it up. A given letter is a file the user hands to the share sheet; the app itself sends nothing. The app has no analytics and no network calls.

The only way out to the web is a low-key "Made by Althenos" line at the bottom of Settings, which opens https://althenos.com in the external browser only when tapped ([Settings](../lib/features/settings/CLAUDE.md)).

## Environments

Android has `development` and `production` product flavors with distinct application IDs; iOS has matching schemes with distinct bundle IDs, so a development build never touches real letters. There is no runtime configuration or keys. Do not commit signing material. Android production releases are signed locally with an upload keystore kept outside the repo and read through the gitignored `android/key.properties`; without it a production release build fails. Signing, the fastlane uploads and the version scheme are in `docs/environments.md`.

Each flavor has its own launcher icon (development: sage with a "DEV" patch), with an iOS dark and tinted variant and an Android monochrome layer for themed icons, which the OS applies from its own settings; the launch screen is shared. Their source art in `assets/branding/`, and the store art, are painted by `tool/branding/` ([Tools](../tool/CLAUDE.md)).

The Play listing (text, images and screenshots, English and Italian) lives in `android/fastlane/metadata/android/` and is uploaded with fastlane, separately from the bundle (`docs/environments.md`). The App Store text and screenshots live in `ios/fastlane/` and have their own lane too; the description is shared with Play. The store screenshots are taken by `tool/screenshots/` ([Tools](../tool/CLAUDE.md)).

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
| 2026-12-06 | Android uploads to Play closed testing use fastlane, run locally; the Play key stays outside the repo, with its path in the gitignored `android/fastlane/.env` | Flutter's documented approach, and fastlane maintains the Play API code; running locally keeps store keys and signing out of CI |
| 2026-12-07 | The Play listing lives in `android/fastlane/metadata/android/` and has its own fastlane lane; the bundle lane skips it | One source for each text and image, reviewed in PRs instead of edited by hand in Play Console; a release never changes the listing by accident |
| 2026-12-07 | Store screenshots come from an `integration_test` run on throwaway simulators and an emulator, captured by a host script; `integration_test` and `image` are dev dependencies | One command replaces 48 manual shots. Widget tests are faster but have no status bar; only a device screenshot has the real one. `image` drops the alpha channel the stores reject |
| 2026-12-08 | TestFlight uploads use a fastlane lane that also builds, run locally with a pinned `Gemfile.lock`; the App Store Connect API key stays outside the repo, with its path and IDs in the gitignored `ios/fastlane/.env`. Signing stays automatic and cloud-managed, without `match`. Both upload lanes run only on a clean `main` | Building in the lane means the flavor and file can't be mixed up, and the git checks mean a store build always matches a commit on `main`. `match` only pays off on CI or with several machines |
| 2026-12-08 | The App Store text and screenshots live in `ios/fastlane/` and have their own fastlane lane, which reads the description from the Play listing and never submits for review | Same reasons as the Play listing; one description can't drift between stores |
| 2026-12-08 | Appearance (System, Light or Dark) is chosen in Settings, kept in `flutter_secure_storage` and read before the first frame; the launch screen keeps following the OS | Some people want the app's look to differ from the device's. Reusing secure storage needs no new package, and reading it first avoids a flash of the wrong theme |
| 2026-12-08 | An opened letter can be printed, shared or saved as a PDF whose pages are images drawn by Flutter; `pdf` and `image` build it on the device and `printing` opens the print dialog | `pdf` draws only characters in the fonts it is given, so emoji and many scripts would print as boxes, and it ignores variable font weights. Drawn pages look like the app and reuse its paper; text that can't be selected and larger files are accepted for a keepsake. JPEG pages keep files and memory small |
| 2026-12-08 | One optional voice message per letter, up to 2 minutes, a nullable `audio` blob (schema v4); text is still required. Recorded with `record` as mono AAC at 64 kbps and played with `audioplayers` from a temporary file; export format version 4 carries it in base64 and import still reads versions 1 to 3 | Stored like the image, for the same reasons. AAC in m4a plays on both platforms, and 2 minutes take about 1 MB. Voice-only letters would have an empty page and PDF. `just_audio` brings streaming modules the app doesn't need, and plays from memory through a local web server. `app_settings` opens the app's settings page; the notifications plugin only opens the notification one |
| 2026-12-09 | A letter can be deleted after it has been opened, from its screen or its Inbox row, after a confirmation and with no undo; a ready letter not yet opened can't be | Letters someone no longer wants shouldn't stay forever, but a seal promises the letter is read once. A confirmation needs no delayed delete or re-insert, which an undo would |
| 2026-12-09 | The Inbox groups opened letters by year written, year opened or place, computed on the device from existing fields; the chosen grouping and each group's open or closed state live in `flutter_secure_storage`. Opened letters' places now appear in the list as group names | Keeps hundreds of letters easy to browse with no schema change or manual sorting. Reusing secure storage needs no new package. A place is shown only once its letter has been read, so the seal still hides it |
| 2026-12-10 | A sealed letter can be given as a one-letter `.laternote` file through the share sheet: gzip of versioned JSON with the letter's fields, its image and voice message, and a required "from" name, never opened. Received letters keep the name in a nullable `sender` column (schema v5); export format version 5 carries it and import still reads versions 1 to 4. The file has its own MIME type (`application/vnd.laternote.letter`) and iOS type (`com.althenos.laternote.letter`); "Open a letter file" in Settings offers only letter files on iOS and every file on Android, which doesn't know the extension. The sender's copy is theirs to keep or remove. Forwarded files are accepted, and the same ID is added once | Letters for someone else need no network, account or pairing: any messaging app can carry a file. Compression keeps previews and text editors from showing the text at a glance; a key in the same file couldn't truly protect it, so the seal stays a promise, as on the device. Android apps often drop custom types, hence the picker |
| 2026-12-10 | Letter files opened from other apps reach Dart through an in-app `pigeon` API (platform channels): Android reads the `ACTION_VIEW` content URI in `MainActivity`, iOS takes it through a scene life-cycle delegate registered as an app plugin, each off the main thread with a size cap. Dart takes the pending file at start and when told one arrived | Flutter recommends Pigeon over hand-written channels for new native code: one typed contract, generated for both sides. It is a dev dependency, so nothing ships with it. Existing packages either don't read Android content URIs or are poorly maintained |
| 2026-12-10 | Dark app icons follow the OS: an iOS 18 dark and tinted variant in each flavor's icon set and an Android monochrome layer, generated by `flutter_launcher_icons`; the app has no icon setting and the store icons stay light | Uses what each OS offers with no native code or package. Android has no dark launcher icon, only themed ones, and switching icons from the app needs activity aliases that can close the app and drop home-screen shortcuts |
| 2026-12-10 | Compose offers a random writing prompt on an empty letter, until the first keystroke; the 30 prompts are bundled ARB strings and only their on/off setting is stored, in `flutter_secure_storage` | Helps people past an empty page with no network or schema change. A plain random pick keeps it simple; reusing secure storage needs no new package |
| 2026-12-11 | A letter can be sealed to open when the user chooses, with a required "open when…" note instead of a date: `scheduled_for` becomes nullable and a nullable `open_when` column is added (schema v6, a table rebuild). Opening it, after a confirmation, sets `scheduled_for` to that moment. It never notifies. Export format version 6 and letter file version 2 carry the note; import still reads versions 1 to 5 and letter file version 1 | Some letters are for a moment, not a date. Giving them a time when opened keeps one notion of "ready", so the Inbox, deleting, PDFs and export need no special case. SQLite can't drop `NOT NULL` in place, hence the rebuild |
