# App

Starts the app and wires it together: routes, opening letters from notifications, theme and localization setup. Home itself, in `features/home/`, is a shell with two knitted pockets at the bottom (Inbox, Sealed) and a blank page tucked behind them to write a new letter.

## Flows

- **Start:** register the bundled fonts' licenses ([settings](../features/settings/CLAUDE.md)) → finish the fresh-install check ([install](../features/install/CLAUDE.md)) → read the chosen appearance, so the first frame has the right theme ([settings](../features/settings/CLAUDE.md)) → read whether the app is locked ([app lock](../features/app_lock/CLAUDE.md)) → start the notification sync and listen for notification taps → receive a letter file the app was opened with, and listen for more → offer the app icon's quick actions → home, behind the app lock and the [tutorial](../features/tutorial/CLAUDE.md) gate.
- **Letter file opened:** another app opens a `.laternote` file with Laternote or, on Android, shares one to it, at launch or while it runs → [messages](../features/messages/CLAUDE.md) receives it → a snack bar on any screen says who it's from and when it opens, that it is already here, or why it was refused → an added letter is shown in Sealed, or in the Inbox if it is already ready. Letters picked or scanned in Settings are reported the same way.
- **Quick action:** long-press the app icon → *Seal a letter* opens compose, *Sealed letters* opens home on Sealed → at launch or while the app runs → before the tutorial is done, it shows first and the action follows once it is finished or skipped. Titles follow the device language; icons are a pen and an envelope, an iOS asset catalog image and an Android drawable with the same name.
- **Notification tap:** whether it launched the app or came while it runs → if the letter is ready, open it, or its whole capsule → if it is gone or not ready (e.g. the clock was moved back), go to the inbox → if it can't be looked up, open the letter screen, which explains the error.
- **Automatic backup:** kept running here, so changes left from the last run are backed up after start → a waiting backup is written when the app goes to the background → each failure shows a snack bar on any screen ([backup](../features/backup/CLAUDE.md)).

## Rules and edge cases

- Routes nest under home, so each screen's back button leads to its parent.
- Home can open on either tab; after sealing it opens on Sealed. A tap on a pocket or a sideways swipe switches. A tap selects the pocket at once; a swipe selects it once its list passes the middle, before the lists settle, and dragging back selects the first again. With OS animations off a tap switches at once.
- The pockets count new letters (Inbox) and sealed ones (Sealed), with a capsule as one. While a list first loads, or after it fails, its pocket shows no count and no envelopes.
- The pockets and the page are always visible below the lists and never cover them; snack bars show above them. The lists fade out just above, and end with room to scroll the last row clear of the fade.
- Tapping or swiping up on anything that shows of the page opens compose, also between the pockets and beside their envelopes; an envelope belongs to its pocket, so a swipe that starts there does nothing. A swipe up is a quick flick or a slow pull of at least 48 dp; a short slow drag, or one that goes sideways, down or back down, does nothing. The page doesn't follow the finger. The page's words are compose's own hint, always above the pockets and envelopes. Large words shrink to fit the line. Screen readers hear one button, "New message", without the words.
- Every route is behind the [app lock](../features/app_lock/CLAUDE.md). While it is locked, notification taps, quick actions and notices wait for the unlock. A letter file opened meanwhile is added straight away, so a second one can't replace it, but is shown and told only after the unlock.
- While guests have the phone to write letters for a capsule ([messages](../features/messages/CLAUDE.md)), notification taps, quick actions, notices and showing a received letter wait too, until the owner takes it back.
- Only home is behind the tutorial gate; a letter opened from a notification isn't.
- Reaching compose by any route dismisses home's New message arrow ([tutorial](../features/tutorial/CLAUDE.md)).
- *Seal a letter* while compose or its review screen is open does nothing, so a letter being written or sealed isn't lost.
- Quick actions are best effort: if the OS refuses them, the app starts as usual.
- The received-letter and failed-backup snack bars go to the app's messenger, since both can happen on any screen.
- Both platforms register the letter file type, so apps that keep it offer Laternote to open it. Android doesn't know the extension, so there Laternote is also offered for files of unknown type (`application/octet-stream`), and it is in the share list too, for one file at a time, because chat apps' previews can't show a letter; anything that isn't a letter is refused as usual. A file that points into Laternote's own storage is refused unread ([messages](../features/messages/CLAUDE.md)). Flutter's deep linking is off on Android, or an opened file's address would be taken for a route. Android keeps one copy of the app (`singleTask`), so a file always reaches the running one; coming back through the app icon closes a system screen left open over it, such as the photo picker, as if cancelled. Opening the app again after Android recreates it, or from Recents, doesn't hand the same file over twice.

## Related

- [Messages](../features/messages/CLAUDE.md), [notifications](../features/notifications/CLAUDE.md), [settings](../features/settings/CLAUDE.md), [tutorial](../features/tutorial/CLAUDE.md), [install](../features/install/CLAUDE.md), [backup](../features/backup/CLAUDE.md), [app lock](../features/app_lock/CLAUDE.md): the screens and providers wired here.
- [Drawn UI](../core/ui/CLAUDE.md): the theme extension and stitched shapes the theme uses.
