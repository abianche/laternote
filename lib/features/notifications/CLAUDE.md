# Notifications

Tells the user a letter is ready with one local notification at its opening time (one for a whole capsule), and handles notification permission. `LocalNotificationsRepository` is the only code that talks to the notification plugin.

## Flows

- **Sync:** on app start, after every seal and import (also of a backup found in a picked folder), and when permission is granted → take the 64 nearest letters still to open, leaving out those that open when the user chooses → cancel notifications for any other letter → schedule one for each of the 64, replacing what is pending. Syncs run one at a time.
- **Delete:** cancel the notification of each deleted letter, also one already showing → sync, so the next letter takes its slot.
- **Ask:** after sealing a letter with a date, while the user hasn't decided → explain notifications first → "Turn on" shows the system prompt → if granted, sync. "Not now" asks again after the next seal.
- **Settings row:** shows on, off or undecided → a tap asks while undecided, or opens the app's notification settings on the device once denied → the status is read again when the app resumes, and if it was turned on there, sync.
- **Tap:** the notification carries the letter ID; [app](../../app/CLAUDE.md) opens it.

## Rules and edge cases

- Notifications are best effort: failures are swallowed so they never get in the way of sealing or deleting, and the next sync retries.
- The OS refuses schedules until permission is granted, hence the sync on grant, whether in the app or in the device settings. Syncing on start also restores notifications that OS updates, reinstalls and restores drop. Without permission, ready letters still show in the inbox.
- The OS reports only on or off, so the app remembers whether this install asked, to tell "not asked yet" from "denied". A fresh install forgets it ([install](../install/CLAUDE.md)). Nothing else asks for permission, including the tutorial.
- The notification ID is derived from the letter ID; two pending letters sharing one is about one in a million.
- A capsule's letters share one notification, which carries one of them, so a capsule of many letters neither floods the user nor uses up the 64.
- The text says only that a letter is ready, and who it's from for a received letter, or a capsule's name, never its content or place, in the app's language. It is rebuilt on every sync, so it follows a change of device language. On Android it is private on the lock screen.
- Android alarms are inexact, so no exact-alarm permission is asked and a small delay is fine; they survive a reboot or app update.

## Why

- iOS keeps only 64 pending notifications per app; Android uses the same cap so both behave alike.
- Asking after a seal, with an explanation, ties the request to the moment it matters.

## Related

- [Messages](../messages/CLAUDE.md): sealing, deleting and importing trigger syncs; the review screen offers notifications.
- [App](../../app/CLAUDE.md): starts syncing and routes taps.
- [Install](../install/CLAUDE.md): a fresh install forgets the permission was asked.
- [Settings](../settings/CLAUDE.md): hosts the notifications row.
