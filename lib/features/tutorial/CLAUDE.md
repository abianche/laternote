# Tutorial

A short tutorial on first launch: a few pages on writing, sealing, opening, and letters staying on the device, then an arrow on home pointing at the blank page that starts a letter. Remembers both in secure storage.

## Flows

- **First launch:** home is gated → if the tutorial hasn't been seen, it shows in home's place → Skip or Finish marks it seen → home.
- **New message arrow:** home after the tutorial, with no letters → a stitched arrow with a handwritten "Start here" above the blank page behind home's pockets, on both tabs → compose opens, by any route (page, quick action) → the arrow is dismissed for good.
- **Replay:** Settings → the tutorial → Skip or Finish goes back to Settings, leaving the flag alone.

## Rules and edge cases

- Closed midway, it shows again on the next launch.
- If the flag can't be read, the app shows home. Marking it seen moves on at once; if saving fails, it shows again next launch.
- It doesn't ask for notification permission.
- The arrow shows only once both lists have loaded empty, so a device with letters (e.g. restored from a backup) never sees it, and one that gets a letter hides it. If all letters are deleted before compose was ever opened, it shows: the user still hasn't written one. Reloading the lists leaves it as it was; a list that fails to load hides it. If its flag can't be read it doesn't show; if dismissing can't be saved it still goes away, and shows again next launch.
- Home's lists end above the arrow, so it doesn't cover the empty-state text; empty states scroll when large text doesn't fit. It nudges a few times then rests, is still with OS animations off and takes no taps. Screen readers skip the arrow and its words, since the page says what it does; large words shrink so they stay above the page. On short screens the arrow is smaller.
- Replaying the tutorial doesn't bring the arrow back.

## Why

- People should know that sealing is final and letters stay on the device before writing one; reusing secure storage needs no new package (decisions log, 2026-12-01).
- The tutorial should never keep anyone from home, so storage failures aren't shown.
- The tutorial explains; the arrow shows where to start. It is dismissed on reaching compose rather than on a tap, so every way in counts.

## Related

- [App](../../app/CLAUDE.md): gates home; its compose route dismisses the arrow.
- [Drawn UI](../../core/ui/CLAUDE.md): the arrow drawing.
- [Settings](../settings/CLAUDE.md): replays it.
- [Install](../install/CLAUDE.md): a fresh install forgets it was seen.
