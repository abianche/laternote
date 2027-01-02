# Laternote architecture (MVP)

Living document. Update it in the same PR as the change it describes.

Laternote is local-only: letters live on the device, with no accounts, server or push service.

## Stack

- **Flutter** (stable channel), Dart 3
- **State management:** Riverpod 3 with code generation (`riverpod_annotation` + `riverpod_generator` + `build_runner`)
- **Navigation:** go_router
- **Storage:** `drift` (SQLite) for sealed letters, `flutter_secure_storage` for the draft, a capsule still collecting letters, and small flags and preferences
- **Notifications:** `flutter_local_notifications` with `timezone`
- **Voice messages:** `record` for the microphone, `audioplayers` for playback, `app_settings` to open the device settings when the microphone is off
- **Printing:** `pdf` and `image` to build a letter's PDF on the device, `printing` for the system print dialog
- **QR codes:** `flutter_zxing` to show a letter as QR codes and scan them with the camera, on the device
- **App icon quick actions:** `quick_actions` (iOS home-screen quick actions, Android app shortcuts)
- **App lock:** `local_auth` (with `local_auth_android` for the prompt's text) to ask for the device's own unlock
- **Native code:** `pigeon` (dev dependency) generates the typed channels that hand letter files opened from other apps to Dart, write backups to the folder the user picks and cover the app in the app switcher; the Kotlin and Swift sides live in the app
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
- [Messages](../lib/features/messages/CLAUDE.md): drafts, writing prompts, sealing, the Sealed and Inbox lists, opening, replying to, deleting, images, voice messages, places, printing and PDFs, export and import, giving and receiving letters, guest-book capsules.
- [Notifications](../lib/features/notifications/CLAUDE.md): one local notification per letter or capsule, and notification permission.
- [Install](../lib/features/install/CLAUDE.md): a fresh install clears secure storage left by an earlier one.
- [Tutorial](../lib/features/tutorial/CLAUDE.md): the first-launch tutorial and its replay.
- [Backup](../lib/features/backup/CLAUDE.md): the backup folder the user picks, automatic backups and Back up now.
- [App lock](../lib/features/app_lock/CLAUDE.md): the optional lock with the device's own unlock, and the app switcher's cover.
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
- `MaterialApp` uses the generated `AppLocalizations.localizationsDelegates`: `AppLocalizations` plus `material_ui`'s Material/Cupertino/Widgets delegates. Flutter older than 3.50.2 generates `flutter_localizations`' Material delegate instead, which `material_ui` widgets don't look up, so the minimum Dart version in `pubspec.yaml` rules it out.
- Only presentation code produces text. Repositories and notifiers throw typed `AppError`s and validators return enums; widgets turn them into text (`core/error_message.dart`). Dates and times are formatted with `MaterialLocalizations`.
- Notification text is built on the device in the app's language.

## Look and feel

- "Knitted": warm, soft and homemade. A message is a letter on stitched cream fabric, in a felt envelope kept shut by a sewn-on button that comes undone when it opens.
- Light and dark: `MaterialApp` has `theme` and `darkTheme` and follows the OS setting unless the user picks Light or Dark in [Settings](../lib/features/settings/CLAUDE.md). The launch screen is native and always follows the OS. Dark mode is deep bark-brown wool with brighter tomato/sage/mustard.
- `appTheme` and `appDarkTheme` (`app/theme.dart`) are built by one function from an oat/tomato/sage/mustard `ColorScheme` (light or dark) and a `Knit` set, Fredoka for all UI text, and the component themes (stitched cards and pill buttons). Presentation widgets take colors and text styles from the theme, never inline values. A test keeps key text colors at WCAG AA contrast in both themes.
- Fredoka and Caveat (SIL OFL, variable fonts) are bundled in `assets/fonts/` with their licences, which Settings shows with the packages'; fonts are never fetched at runtime.
- Home's Inbox and Sealed are two knitted pockets at the bottom, with an envelope peeking out for each new or sealed letter and a blank page tucked behind them, starting with compose's own first words, for a new one. The lists fade out above it. The newest new letter, or the next to open, is shown large.
- An opening date is chosen by pulling a drawn tape measure; Material's date and time pickers, in the theme's colors, are only for an exact date and time.
- Read letters are the patches of a quilt, each in a fabric that comes from its ID and never changes. How they are grouped is written at the end of the "Read" line, which opens a menu.
- A letter or capsule is sealed by dragging a needle that sews its envelope shut; the gesture is the confirmation, so no dialog asks.
- Sealed letters hang on a thread that starts at a needle marked "today": the longer the wait between two, the longer the thread, with a coil past a year. Letters that open when the user chooses are cards in a row above it.
- A Sealed row stays plain; tapping it opens a stitched sheet from the bottom with its details and actions. With a date, the sheet also shows the wait as a scarf that grows until it opens. For one that opens when the user chooses, the sheet's button is the confirmation, so no dialog asks.
- A voice message is a ball of yarn that unwinds while recording, its thread following the voice; on playback a sewn button moves along an even thread, and can be dragged, or the thread tapped, to skip back and forward.
- What a screen is for stays in reach: compose's Voice, Photo, Place and Seal are in a bar at the bottom, above the keyboard, and the needle that seals is in a panel at the bottom of review and the capsule's page. Review starts with when the letter opens.
- Drawn pieces and the `Knit` extension live in `core/ui/` ([Drawn UI](../lib/core/ui/CLAUDE.md)).
- Phones stay in portrait; iPads, Android tablets and open foldables rotate. A phone in split screen is still short, so layouts fit short screens.
- Animations are skipped when the OS turns them off and never change what is saved or where the app goes.

## Storage

- Sealed letters live in one drift (SQLite) database in the app's documents directory. A letter has an ID (UUID), `body` (capped at 20,000 characters), `scheduled_for` (UTC; null while a letter that opens when the user chooses is sealed), an optional `open_when` note (trimmed, never blank, at most 80 characters), `timezone` (IANA zone at composition), `created_at`, `opened_at`, an optional `image` (blob, at most 5 MB), an optional `place` (where it was written, in the writer's words: trimmed, never blank, at most 80 characters), an optional `audio` (voice message, m4a blob, at most 2 MB), an optional `sender` (who gave it, for a letter received from someone else, or wrote it, for one in a capsule: trimmed, never blank, at most 40 characters; null for the user's own) and, for a letter sealed in a guest-book capsule, `capsule_id` (a UUID its letters share) and `capsule_name` (trimmed, never blank, at most 40 characters), both null otherwise. An opened letter of the user's own can have a `reply` to their past self (trimmed, never blank, at most 2,000 characters) with `replied_at`, when it was saved; both null otherwise. The app shows opening times in the device's current zone, not the stored one.
- A letter is ready when `scheduled_for <= now` on the device clock; opening a letter that opens when the user chooses sets `scheduled_for` to that moment; `opened_at` (null until first read) separates the inbox's new letters from the read archive and keeps the first time.
- The schema is defined only in drift tables.
- **Schema changes are migrations.** The database is the only copy of a user's letters, so every change to a drift table bumps `schemaVersion` by one and adds a step to the database's `MigrationStrategy`; a version is never edited after it is merged. Use `dart run drift_dev make-migrations` (it runs `schema dump` and `schema generate`): configured in `build.yaml`, it saves each version's snapshot in `drift_schemas/app_database/` and generates the step-by-step helpers and migration tests in `test/drift/`. Each migration has a test that migrates from every older snapshot to the new version, checks the resulting schema, and checks that existing rows survive. This, reading older export files ([Messages](../lib/features/messages/CLAUDE.md)) and deleting the old list of open Inbox groups, which can name places ([Install](../lib/features/install/CLAUDE.md)), are the only exceptions to the no-fallbacks rule.
- On iOS the database is included in the iCloud/Finder device backup, and restoring it brings the letters back. On Android it is never in a cloud backup, only in a direct transfer to a new device: `allowBackup` is on, and the backup rules exclude everything from the cloud and include only the database in a transfer (secure storage, whose Keystore key does not survive the move, is left out). Android 7 and 8 can't tell the two apart, so there nothing is transferred either. Without a backup folder or an export, letters are lost with an Android phone; the privacy notice and the backup offer say so.
- The user can also pick a backup folder (for example in iCloud Drive or Google Drive) and write every letter there as one export file, by itself whenever letters change or with Back up now; each backup replaces it, and a backup already in a newly picked folder is never replaced without asking if it holds letters that aren't on the device; the folder's own app syncs it ([Backup](../lib/features/backup/CLAUDE.md)). The file isn't encrypted, like an export.
- **A seal is a promise, not a guarantee.** Release follows the device clock and the files are readable by the device owner, so someone who changes the clock or reads the database can open a letter early. That is accepted. The same holds for a letter given as a file or as QR codes: it is compressed, not encrypted, so it can be read early with some effort, and anyone the file reaches, also by forwarding, or who scans the codes can add it.

## Privacy

Nothing leaves the device unless the user exports, shares, gives or prints it, backs it up to a folder they picked, or the OS backs it up. A cloud app that syncs that folder sends it on; the app itself doesn't. A given letter is a file the user hands to the share sheet; the app itself sends nothing. One given as QR codes goes from one screen to the other phone's camera, whose frames are never kept. The app has no analytics and no network calls.

An optional [app lock](../lib/features/app_lock/CLAUDE.md) asks for the device's own unlock, on launch and after a minute in the background. Like the seal it has a limit: it stops someone who picks up the phone, not someone who reads the app's files, which it doesn't encrypt.

The only way out to the web is a low-key "Made by Althenos" line at the bottom of Settings, which opens https://althenos.com in the external browser only when tapped ([Settings](../lib/features/settings/CLAUDE.md)).

## Environments

Android has `development` and `production` product flavors with distinct application IDs; iOS has matching schemes with distinct bundle IDs, so a development build never touches real letters. The app behaves the same in both, except that Settings in a development build can add sample letters and delete every letter ([Messages](../lib/features/messages/CLAUDE.md)); it reads the flavor from Flutter's `appFlavor`, and the samples' attachments are bundled only in that flavor. There is no runtime configuration or keys. Do not commit signing material. Android production releases are signed locally with an upload keystore kept outside the repo and read through the gitignored `android/key.properties`; without it a production release build fails. Signing, the fastlane uploads and the version scheme are in `docs/environments.md`.

Each flavor has its own launcher icon (development: sage with a "DEV" patch), with an iOS dark and tinted variant and an Android monochrome layer for themed icons, which the OS applies from its own settings; the launch screen is shared. Their source art in `assets/branding/`, and the store art, are painted by `tool/branding/` ([Tools](../tool/CLAUDE.md)).

The Play listing (text, images and screenshots, English and Italian) lives in `android/fastlane/metadata/android/` and is uploaded with fastlane, separately from the bundle (`docs/environments.md`). The App Store text and screenshots live in `ios/fastlane/` and have their own lane too; the description is shared with Play. The store screenshots are taken by `tool/screenshots/` ([Tools](../tool/CLAUDE.md)).

## Decisions

What was decided and why is in the [decisions log](DECISIONS.md). A change that makes an app-wide decision adds a row there in the same PR.
