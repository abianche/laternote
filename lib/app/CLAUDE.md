# App

Starts the app and wires it together: routes, opening letters from notifications, theme and localization setup. Home itself is a two-tab shell (Inbox, Sealed) in `features/home/`.

## Flows

- **Start:** register the bundled fonts' licenses ([settings](../features/settings/CLAUDE.md)) → finish the fresh-install check ([install](../features/install/CLAUDE.md)) → read the chosen appearance, so the first frame has the right theme ([settings](../features/settings/CLAUDE.md)) → start the notification sync and listen for notification taps → home, behind the [tutorial](../features/tutorial/CLAUDE.md) gate.
- **Notification tap:** whether it launched the app or came while it runs → if the letter is ready, open it → if it is gone or not ready (e.g. the clock was moved back), go to the inbox → if it can't be looked up, open the letter screen, which explains the error.

## Rules and edge cases

- Routes nest under home, so each screen's back button leads to its parent.
- Home can open on either tab; after sealing it opens on Sealed.
- Only home is behind the tutorial gate; a letter opened from a notification isn't.

## Related

- [Messages](../features/messages/CLAUDE.md), [notifications](../features/notifications/CLAUDE.md), [settings](../features/settings/CLAUDE.md), [tutorial](../features/tutorial/CLAUDE.md), [install](../features/install/CLAUDE.md): the screens and providers wired here.
- [Drawn UI](../core/ui/CLAUDE.md): the theme extension and stitched shapes the theme uses.
