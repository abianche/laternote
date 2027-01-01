# Settings

The Settings screen, the app's appearance, the privacy notice and the open-source licenses. Settings groups its rows under four headers, in this order: Writing (notifications and writing prompts), Appearance, Your letters (App lock, Export, Import, Open a letter file, Scan a letter, Backup folder and Back up now) and About (the tutorial replay, privacy, the installed version, which opens the licenses, and the Althenos logo above a "Made by Althenos" line). A development build has a fifth, Development, at the end (Add sample letters and Delete all letters). The notifications, Writing prompts, App lock, Export, Import, Open a letter file, Scan a letter, backup and Development rows come from their features; the rest live here.

## Flows

- **Appearance:** tap → choose System, Light or Dark → the whole app changes at once → the choice is saved in secure storage.
- **Version:** the row shows the version and build → tap → Flutter's license page, with the app's icon, name and version. It still opens when the version can't be read.
- **Made by Althenos:** tap the logo or the line (one tap target) → open https://althenos.com in the external browser → if it can't be opened, say so.

## Rules and edge cases

- The headers are plain text, no dividers, styled from the theme and announced by screen readers as headings. A new row goes under the header it belongs to.
- The Development header and its rows are in the `development` flavor only. In production, or with no flavor, as in tests, they aren't there.
- Appearance is System until the user chooses, and when the saved choice can't be read or isn't recognised. If a choice can't be saved, an error is shown and it lasts until the app closes.
- Flutter lists every package's license by itself. The fonts aren't packages, so their license files are bundled and registered at startup; a new font needs the same.
- The license page shows the production icon in both flavors. The license texts stay in English.
- The logo follows the app's theme, so also the Appearance choice: the dark mark on a light theme, the light mark on a dark one. It is a bundled PNG in `assets/althenos/` (1x–3x), and screen readers skip it and announce only the line.
- `ExternalLinkRepository` is the only code that opens web links, and only on a tap.
- The privacy notice is a short version of the published policy, which `PRIVACY.md` links to. The policy isn't in this repo, so a change to what the app stores or shares means checking both.

## Why

- The link is a quiet way to find the maker without promotion; the browser does the networking, so the app itself stays offline (decisions log, 2026-12-02).

## Related

- [App](../../app/CLAUDE.md): registers the font licenses, then reads the appearance before the first frame and applies it.
- [Drawn UI](../../core/ui/CLAUDE.md): the app icon on the license page.
- [Install](../install/CLAUDE.md): a fresh install goes back to System and turns writing prompts back on.
- [Notifications](../notifications/CLAUDE.md) and [messages](../messages/CLAUDE.md) (Writing prompts, Export, Import, Open a letter file, Scan a letter and the Development rows): their rows.
- [Backup](../backup/CLAUDE.md): the Backup folder row, which shows the last backup or why it failed, and Back up now.
- [App lock](../app_lock/CLAUDE.md): its row.
- [Tutorial](../tutorial/CLAUDE.md): replayed from here.
