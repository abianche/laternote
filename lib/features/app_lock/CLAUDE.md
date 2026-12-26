# App lock

An optional lock, off by default, that keeps someone holding the unlocked phone from reading letters or the draft. It asks for the device's own unlock: face, fingerprint or the device passcode. Owns the lock screen, the App lock row in Settings and the native cover that hides the app in the app switcher. `AppLockRepository` is the only code that asks for an unlock or talks to the cover.

## Flows

- **Turn on or off:** App lock row → the system's unlock prompt → if it succeeds, save the choice in secure storage. A cancelled prompt changes nothing.
- **Launch:** read the setting before the first frame → if the lock is on, show the lock screen and ask to unlock → build the app once unlocked.
- **Come back:** the app went to the background → if it was away for 1 minute or more, lock before anything is drawn → ask to unlock → go on where the user was.
- **Cancelled or failed unlock:** stay on the lock screen, which says if it failed → Unlock asks again.
- **Take the phone back from guests:** ending a capsule's guest mode while the lock is on → the system's unlock prompt → go on only if it succeeds, or if the device no longer has an unlock, which turns the lock off as below ([Messages](../messages/CLAUDE.md)).
- **Device lock removed:** the prompt finds no passcode or biometrics on the device → turn the lock off → say so in place of the lock screen → Continue opens the app.

## Rules and edge cases

- The lock screen covers the whole navigator, so every screen and dialog is behind it. Hidden screens aren't drawn, read by screen readers, focused or moved by back, but they are kept, so a letter being written isn't lost.
- Whatever would open a screen or show a notice waits for the unlock ([App](../../app/CLAUDE.md)). A letter built behind the lock would count as opened and play its animation unseen.
- The system prompt is shown by itself once each time the app locks, when the app is in use; after that only on a tap, since the prompt itself can send the app to the background.
- If the clock was moved back while the app was away, it locks, because the time away is unknown.
- If the setting can't be read the app asks to unlock, as the lock may be on.
- Without a passcode or biometrics on the device the row says what is needed and can't be turned on. It is checked again when the app comes back.
- While the lock is on, the app switcher shows a cover. On iOS it is the launch screen, put up natively whenever the app stops being active, also under the system's unlock prompt, and taken down only after the app has drawn what may be seen. On Android the window is marked secure, which also blocks screenshots and screen sharing. If the cover can't be set, the lock still works.
- Export has no unlock of its own.
- The app never sees or stores a face, fingerprint or passcode, and has no PIN of its own.
- It guards against someone picking up the phone, not against reading the app's files, which aren't encrypted. The row and the privacy notice say so.
- A fresh install starts with the lock off ([Install](../install/CLAUDE.md)).

## Why

- The device's own unlock leaves nothing to forget, so the lock can't cost anyone their letters. Removing the device's passcode takes the passcode, so turning the lock off then gives nothing away (decisions log, 2026-12-13).
- A minute away without locking lets people pick a photo or share a letter without unlocking again each time.
- The iOS cover is native because the system takes its picture of the app without waiting for Flutter to draw.

## Related

- [Messages](../messages/CLAUDE.md): asks for the owner when guest mode ends.
- [App](../../app/CLAUDE.md): reads the setting at start, puts the lock over every screen and holds notification taps, quick actions and notices.
- [Settings](../settings/CLAUDE.md): hosts the row, under Your letters, and the privacy notice.
- [Install](../install/CLAUDE.md): a fresh install turns the lock off.
