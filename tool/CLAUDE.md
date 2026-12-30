# Tools

Command-line tools that make the app's icons, launch screen and store images from the app's own code. Nothing here ships in the app. `branding/` paints the art; `screenshots/` takes the store screenshots.

## Flows

- **Branding:** paint the launcher icons, the launch screen, the Play icon and feature graphic, and the App Store header and search art → write them over the committed files → the launcher icon and splash generators turn the source art into platform assets ([how to run](../assets/branding/README.md)).
- **Screenshots:** create a throwaway emulator or simulator → run the integration test in `integration_test/` on it → the test shows each screen with sample letters, in English and Italian, does what a user would do there (scroll, tap or start sewing), and asks for a screenshot → set a clean status bar and capture the whole device → check the count and sizes → write the files to the store folders → remove the device ([how to run](../docs/store/listing.md#screenshots)).

## Rules and edge cases

- Branding runs as a Flutter test, because painting needs the Flutter engine. It uses the light colors, except the iOS dark icons.
- The development icon has a sage background and a "DEV" patch, so the two flavors can't be confused. Its dark icon has a sage rim and the same patch.
- Each flavor also gets an iOS dark icon (the dark colors on a transparent background, which iOS fills) and an Android monochrome layer (a white mask whose opacity follows the mark's brightness). iOS tints the dark icon's grayscale copy. The OS picks them from the Home Screen settings; the app has no icon setting.
- The store icons stay light: each store takes one icon.
- Banners have no tagline, so one image serves every language, and their content stays centred because the stores crop them.
- Banners and screenshots are written without an alpha channel, which the stores reject.
- Screenshots never touch an existing device or its letters: the tool creates its own devices and removes them afterwards, also on failure or Ctrl+C. The sample letters, draft and flags live in memory, and every screen shows the same letters: enough read ones for a quilt, and sealed ones with waits from days to years.
- The voice message being recorded stands still, so every run is the same and the microphone is never used. The half-sewn seam is made without a touch, because a test on a device draws a cross under a finger it holds down.
- The dark screenshot puts the device in dark mode, not the app's setting; the others are in light.
- The sample app's clock is fixed to the time the status bar shows, so every run has the same dates.
- One emulator is resized for all the Android sizes; each iOS size has its own simulator.
- A device's files are written only once all its screenshots are taken, and then any other screenshot of its size is deleted, because fastlane uploads whatever is in the store folders. A run that takes none is tried once more, since the first launch on a new emulator can lose its connection; a test that goes silent is stopped.
- Tests in `test/tool/` check the sizes of the icons, launch screen and Play art, that dark icons are transparent around the mark and monochrome ones are white, that each sample screen shows its sample content on the shortest screenshot size, and that the store folders hold exactly the tool's screenshots, so an app change that breaks them fails in CI. The App Store art has no test.

## Why

- Painting with the app's own painters keeps the icons and store art in step with the app's look.
- Screenshots come from a real device because only that has the real status bar (decisions log, 2026-12-07).

## Related

- [Drawn UI](../lib/core/ui/CLAUDE.md): the painters and colors used for the art.
- [App](../lib/app/CLAUDE.md): the app and routes the screenshots show.
