# Settings

The Settings screen and the privacy notice. Settings gathers notifications, Export and Import, the tutorial replay, privacy, the installed version and a "Made by Althenos" line. The notifications, Export and Import rows come from their features; the rest live here.

## Flows

- **Made by Althenos:** tap → open https://althenos.com in the external browser → if it can't be opened, say so.

## Rules and edge cases

- `ExternalLinkRepository` is the only code that opens web links, and only on a tap.
- The privacy notice is a short version of the published policy, which `PRIVACY.md` links to. The policy isn't in this repo, so a change to what the app stores or shares means checking both.

## Why

- The link is a quiet way to find the maker without promotion; the browser does the networking, so the app itself stays offline (decisions log, 2026-12-02).

## Related

- [Notifications](../notifications/CLAUDE.md) and [messages](../messages/CLAUDE.md) (Export and Import): their rows.
- [Tutorial](../tutorial/CLAUDE.md): replayed from here.
