# Settings

The Settings screen and the privacy notice. Settings gathers notifications, Export and Import, the tutorial replay, privacy, the installed version and a "Made by Althenos" line. Only the version, the privacy notice and the link live here; the other rows come from their features.

## Flows

- **Made by Althenos:** tap → open https://althenos.com in the external browser → if it can't be opened, say so.

## Rules and edge cases

- `ExternalLinkRepository` is the only code that opens web links, and only on a tap.
- The privacy notice is kept in sync with `PRIVACY.md`.

## Why

- The link is a quiet way to find the maker without promotion; the browser does the networking, so the app itself stays offline (decisions log, 2026-12-02).

## Related

- [Notifications](../notifications/CLAUDE.md), [messages](../messages/CLAUDE.md) (Export and Import) and [tutorial](../tutorial/CLAUDE.md): their rows.
