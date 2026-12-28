# Drawn UI

The drawn pieces of the "knitted" look and the theme extension they share: felt envelopes, the sewn-on button, date patches, a tape measure that chooses a date, a strip to sew that seals an envelope, a sewn label pulled out from a card or a letter, a scarf that grows with a wait, a thread of time that letters hang on, quilt patches, knitted pockets with envelopes peeking out, a ball of yarn that unwinds while recording, a thread that a button moves along on playback, ruled letter paper, the wordmark, the app icon, stitched shapes, the stitched progress line, a stitched hint arrow and the wool texture behind the main screens. The drawings are painted in code; there are no image assets. Plain form pieces live here too: a submit button that shows progress, a form error line, and scrolling to an error.

## Rules and edge cases

- `Knit`, the theme extension, holds what Material has no role for: felt, button, thread and stitch colors, the handwritten letter style, the wordmark and labels, in a light and a dark set. Without the app theme, as in widget tests, the light set is used.
- Drawings are decorative to screen readers unless given a label. A date patch is always decorative, since the date is written out nearby; its text doesn't grow with the user's text size, so it stays on the patch.
- The tape measure is pulled sideways under a fixed needle, one day at a time, up to 10 years from today. Its big marks are whole months from today (on the month's last day when it is shorter), and pulling past one vibrates lightly. A quick pull runs on and stops on a whole day; with animations off it jumps to the same day. To screen readers it is a slider that moves from mark to mark. Large text names fewer months.
- The thread of time starts at a needle marked "today". The thread before each letter is 24 dp for a wait of up to a week, growing evenly to 160 dp at a year (366 days, so a leap year is no coil); a longer wait is a coil of that same height. The first letter is large in the middle, the others alternate right and left, and the label's tab is always at the right edge. Each list row draws its own piece of thread, from where the row above left it, so the list stays lazy; a letter's envelope sits at the top of its row, where the thread reaches it also with large text. The thread, needle and pin are decorative.
- An envelope stack stands for several letters that belong together; it always shows three envelopes, whatever the count.
- A quilt patch's fabric is picked by a hash of an ID that must never change, nor may the order of the fabrics: a letter keeps its fabric for good. A lifted patch is drawn larger and tilted, past its own box.
- The sewn label's tab sticks out at the card's edge and is a button that screen readers announce as expanded or collapsed. What is on the label is there for them only while it is out. Once out it scrolls into view; with animations off it comes out at once. Large text puts each value below its name. A drawing can go at the top of it.
- The growing scarf's knitted part is the share of the wait that has passed, and the ball's area is what is left. Nothing is knitted while the clock is before the start. A stripe is a calendar month from the start, or a year when the wait is over two years; the last can be shorter. Once the wait is over the scarf is finished, with a fringe at both ends and no needle or ball. Its yarn is picked by the same hash of an ID as a patch's fabric, so the order of the yarns must not change either. It is decorative and has no animation.
- The recording ball's area is the time left, inside a dashed outline of the full ball. Its thread shows the latest sound levels, newest at the ball and moving away from it; without levels it is nearly flat, and with animations off it is an even, still wave. The playback thread is the same even wave, red up to the button. Both are decorative.
- The sewing strip has a needle to drag towards an envelope at its end, whose button is sewn on as far as the needle got. Reaching the end seals, without waiting for the finger to lift; letting go earlier pulls the thread out, and so does a failed seal. Every drag starts from no thread, also one that catches the needle on its way back, so a short flick never seals. A tap only nudges the needle, to show it can be dragged. The needle starts clear of the screen edge, where a drag would go back. To screen readers it is one button, and a hardware keyboard can focus it and seal with Enter or Space. With animations off the thread jumps and a tap does nothing.
- A knitted pocket shows one envelope per letter inside, at most five, and the full count on its label. The selected one has a mustard label and sits a little higher. Its label grows with the user's text size up to a point, then the text shrinks to fit. It is lower, with its label on one line, on short screens such as a phone in landscape. Only the pocket and its envelopes take taps, so what is behind them can be tapped beside them. Screen readers hear one button: name, count and whether it is selected.
- Home's lists fade out over their last 24 dp. A list there ends with room to scroll clear of it, and what scrolls itself into view (the sewn label, a patch's details) goes that much further; new code that does either must do the same.
- One envelope drawing covers every state the app shows: open or closed, its button being sewn on, sewn or coming undone, glowing when about to open, stamped once delivered, calm while on its way, with a letter tucked in or rising out.
- The app icon is the production launcher icon in the light colors, also in dark mode. The branding tool paints the launcher icons, including the dark ones, with the same code, so changing it means regenerating them.
- Letter paper's lines are spaced to the letter style, so handwritten text sits on them. A letter's PDF is ruled with the same drawing.

## Why

- Drawing in code needs no packages or image assets (decisions log, 2026-11-24).

## Related

- [App](../../app/CLAUDE.md): the theme that carries `Knit` and the stitched shapes.
- [Messages](../../features/messages/CLAUDE.md) and [tutorial](../../features/tutorial/CLAUDE.md): the main users of the drawings.
- [Settings](../../features/settings/CLAUDE.md): shows the app icon on the license page.
- [Tools](../../../tool/CLAUDE.md): paints the icons and store art with the same painters.
