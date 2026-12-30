# Changelog

All notable changes to Laternote are listed here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/).
Each version is tagged per platform (`<version>+<build>-android`, `<version>+<build>-ios`); its link and date are those of the newer of the two tags.

## [1.6.0] - 2026-12-30

### Added

- Sew a letter or a guest-book capsule shut to seal it, by sliding a needle along a strip.
- Choose when a letter opens by pulling a tape measure, with shortcuts from 1 month to 5 years. You can still pick an exact date and time.
- Tap a sealed letter to see its details in a sheet, with a scarf that grows as its date gets closer.
- Start a new letter from the blank page at the bottom of home, with a tap or a swipe up.

### Changed

- Letters you've read are patches of a quilt. Tap one to see its dates, place and first line, and choose how they're grouped from the "Read" line.
- Sealed letters hang on a thread that starts today: the longer the wait, the longer the thread. "Open when…" letters are in a row above it.
- Inbox and Sealed are two knitted pockets that show how many letters are new and how many are waiting.
- While you write, voice message, photo, place and "Seal…" stay in a bar at the bottom.
- Voice messages are recorded with a ball of yarn that unwinds, and played along a thread.
- An opened guest-book capsule stays together in the Inbox instead of being split into its letters.
- In Italian, the home tabs are called "Arrivate" and "Sigillate".

### Fixed

- The offer to choose a backup folder scrolls when large text doesn't fit on the screen.
- On Android, Laternote refuses a shared file that comes from its own storage.

## [1.5.0] - 2026-12-26

### Added

- Collect letters from guests in a guest-book capsule, for a wedding or a birthday. Pass your phone around, then seal all the letters together. They open together too.
- Reply to your past self below an opened letter. The reply stays with the letter and shows how much later you wrote it.
- Lock Laternote with your face, fingerprint or passcode. App lock is off until you turn it on in Settings.
- On Android, share a letter file to Laternote from another app, such as a chat, to receive it.
- When you give a letter as a file, the message with it explains how to open it from a chat.

### Changed

- On Android, letters are no longer included in your phone's cloud backup. Choose a backup folder or export your letters, or you'll lose them if you lose the phone. On Android 9 or later, a direct transfer to a new phone can still bring them along.
- Dates and times no longer show the time zone name.
- If a letter can't be given as a QR code, tapping "Show QR code" tells you why.

### Fixed

- On Android, letter files from some apps can now be opened in Laternote when you tap them.

## [1.4.0] - 2026-12-12

### Added

- Seal a letter with an "open when…" note instead of a date, and open it whenever you choose.
- Compose suggests a question to write about on an empty letter. You can ask for another, hide it, or turn prompts off in Settings.
- The app icon has dark and tinted versions on iOS, and a themed icon on Android.
- Give a sealed letter in person by showing its QR code. The other person scans it with Laternote.
- Back up all your letters to a folder you choose, such as in iCloud Drive or Google Drive, by tapping "Back up now" or automatically after changes.
- After you seal a letter, Laternote offers to choose a backup folder if you haven't.
- Long-press the app icon to seal a letter or go straight to your sealed letters.
- New users see an arrow pointing to the New message button until they open it.
- Settings ends with the Althenos logo.

### Changed

- Settings tiles are grouped under Writing, Appearance, Your letters and About.
- Compose shows voice message, image and place as one compact row of buttons.
- Choosing "On a date" or "When I choose" moved from compose to the review screen, just before sealing.

### Fixed

- Adding an image to a letter shows a loading indicator, and a failure can be retried instead of failing silently.

## [1.3.0] - 2026-12-10

### Added

- Give a sealed letter to someone as a file, from any app. They open it in Laternote, and it stays sealed until its date.
- Letters received from someone show who they're from.
- Record a voice message of up to 2 minutes with a letter. It plays when the letter opens.
- Delete a letter once you've opened it.
- Opened letters in the Inbox are grouped by year written, and you can collapse each group. You can also group them by year opened or by place.

### Changed

- Tapping Version in Settings opens the open-source licenses. The separate row is gone.

## [1.2.2] - 2026-12-08

### Added

- Print an opened letter, or save or share it as a PDF.
- Choose a light or dark look in Settings, or keep following the system.
- Settings lists the open-source licenses.

### Fixed

- Exported letters with a lot of emoji can now be imported back.
- Turning on notifications in the device settings now also covers letters you've already sealed, without restarting the app.
- If a draft's image can't be saved, the app tries again at your next edit and keeps the warning until it's saved.

## [1.2.1] - 2026-12-06

### Fixed

- The first letter you seal now notifies you when it's ready, as soon as you allow notifications.

## [1.2.0] - 2026-12-05

### Added

- Attach an image to a letter. It shows when the letter opens and is included in exports.
- Note where a letter was written, in your own words. It shows when the letter opens.

### Fixed

- The keyboard no longer reopens after picking the delivery date.
- On iPhone, reinstalling the app now starts fresh: the tutorial shows again, no old draft comes back, and notifications can be turned on.
- On iPhone, when notifications are off, tapping the setting opens the app's page in iOS Settings.

## [1.1.0] - 2026-12-03

### Added

- A short tutorial on first launch, replayable from Settings.
- Settings shows the app version.
- A "Made by Althenos" link in Settings.

## 1.0.0 - 2026-11-28

First release.

### Added

- Write a letter to your future self and seal it until a date you choose.
- Countdown to opening, with sealing and opening animations.
- A notification on the device when a letter is ready to open.
- Knitted look: stitched fabric, felt envelopes and a sewn button, in light and dark themes that follow the system.
- Everything stays on the device: no account, no server.
- Export letters to a file, save or share it, and import it back.
- English and Italian.

[1.6.0]: https://github.com/abianche/laternote/releases/tag/1.6.0%2B11-ios
[1.5.0]: https://github.com/abianche/laternote/releases/tag/1.5.0%2B10-ios
[1.4.0]: https://github.com/abianche/laternote/releases/tag/1.4.0%2B9-ios
[1.3.0]: https://github.com/abianche/laternote/releases/tag/1.3.0%2B8-ios
[1.2.2]: https://github.com/abianche/laternote/releases/tag/1.2.2%2B7-ios
[1.2.1]: https://github.com/abianche/laternote/releases/tag/1.2.1%2B6-ios
[1.2.0]: https://github.com/abianche/laternote/releases/tag/1.2.0%2B5-ios
[1.1.0]: https://github.com/abianche/laternote/releases/tag/1.1.0%2B3-ios
