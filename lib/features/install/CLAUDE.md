# Install

Tells a fresh install from a later launch, so a reinstall starts like a first launch.

## Flows

- **Start:** before the app runs, look for a marker file in the app support directory → if it is there, delete only the list of open Inbox groups that versions up to 1.5.0 saved → if not, clear all of the app's secure storage (draft, appearance, app lock, backup folder, tutorial and notification flags) and write the marker.

## Rules and edge cases

- The check finishes before anything reads secure storage.
- If the check fails the app starts anyway. If storage can't be cleared, the old draft and flags stay and the next launch tries again. If only the marker can't be written, the next launch clears storage again, including a draft written since.

## Why

- The old list of open Inbox groups can name places of letters deleted since, and deleting a letter must leave none of its place behind, so it is deleted although nothing reads it any more (decisions log, 2026-12-28).
- On iOS secure storage is the Keychain, which survives uninstalling the app while the app's files don't. Without this a reinstall saw notifications as denied with no way to turn them on, skipped the tutorial and restored an old draft. A file the OS deletes with the app needs no new package (decisions log, 2026-12-05).

## Related

- [App lock](../app_lock/CLAUDE.md), [backup](../backup/CLAUDE.md), [messages](../messages/CLAUDE.md), [notifications](../notifications/CLAUDE.md), [settings](../settings/CLAUDE.md) and [tutorial](../tutorial/CLAUDE.md): their secure storage is what gets cleared.
