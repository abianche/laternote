# Tutorial

A short tutorial on first launch: a few pages on writing, sealing, opening, and letters staying on the device. Remembers in secure storage that it was seen.

## Flows

- **First launch:** home is gated → if the tutorial hasn't been seen, it shows in home's place → Skip or Finish marks it seen → home.
- **Replay:** Settings → the tutorial → Skip or Finish goes back to Settings, leaving the flag alone.

## Rules and edge cases

- Closed midway, it shows again on the next launch.
- If the flag can't be read, the app shows home. Marking it seen moves on at once; if saving fails, it shows again next launch.
- It doesn't ask for notification permission.

## Why

- People should know that sealing is final and letters stay on the device before writing one; reusing secure storage needs no new package (decisions log, 2026-12-01).
- The tutorial should never keep anyone from home, so storage failures aren't shown.

## Related

- [App](../../app/CLAUDE.md): gates home.
- [Settings](../settings/CLAUDE.md): replays it.
- [Install](../install/CLAUDE.md): a fresh install forgets it was seen.
