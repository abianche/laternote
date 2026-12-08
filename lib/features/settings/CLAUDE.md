# Settings

The Settings screen, the app's appearance and the privacy notice. Settings gathers notifications, appearance, Export and Import, the tutorial replay, privacy, the installed version and a "Made by Althenos" line. The notifications, Export and Import rows come from their features; the rest live here.

## Flows

- **Appearance:** tap → choose System, Light or Dark → the whole app changes at once → the choice is saved in secure storage.
- **Made by Althenos:** tap → open https://althenos.com in the external browser → if it can't be opened, say so.

## Rules and edge cases

- Appearance is System until the user chooses, and when the saved choice can't be read or isn't recognised. If a choice can't be saved, an error is shown and it lasts until the app closes.
- `ExternalLinkRepository` is the only code that opens web links, and only on a tap.
- The privacy notice is a short version of the published policy, which `PRIVACY.md` links to. The policy isn't in this repo, so a change to what the app stores or shares means checking both.

## Why

- The link is a quiet way to find the maker without promotion; the browser does the networking, so the app itself stays offline (decisions log, 2026-12-02).

## Related

- [App](../../app/CLAUDE.md): reads the appearance before the first frame and applies it.
- [Install](../install/CLAUDE.md): a fresh install goes back to System.
- [Notifications](../notifications/CLAUDE.md) and [messages](../messages/CLAUDE.md) (Export and Import): their rows.
- [Tutorial](../tutorial/CLAUDE.md): replayed from here.
