# Drawn UI

The drawn pieces of the "knitted" look and the theme extension they share: felt envelopes, the sewn-on button, date patches, a tape measure that chooses a date, a sewn label pulled out from a card, ruled letter paper, the wordmark, the app icon, stitched shapes, the stitched progress line, a stitched hint arrow and the wool texture behind the main screens. The drawings are painted in code; there are no image assets. Two plain form widgets live here too: a submit button that shows progress, and a form error line.

## Rules and edge cases

- `Knit`, the theme extension, holds what Material has no role for: felt, button, thread and stitch colors, the handwritten letter style, the wordmark and labels, in a light and a dark set. Without the app theme, as in widget tests, the light set is used.
- Drawings are decorative to screen readers unless given a label. A date patch is always decorative, since the date is written out nearby; its text doesn't grow with the user's text size, so it stays on the patch.
- The tape measure is pulled sideways under a fixed needle, one day at a time, up to 10 years from today. Its big marks are whole months from today (on the month's last day when it is shorter), and pulling past one vibrates lightly. A quick pull runs on and stops on a whole day; with animations off it jumps to the same day. To screen readers it is a slider that moves from mark to mark. Large text names fewer months.
- The sewn label's tab sticks out at the card's edge and is a button that screen readers announce as expanded or collapsed. What is on the label is there for them only while it is out. Once out it scrolls into view, clear of a button floating over the list; with animations off it comes out at once. Large text puts each value below its name.
- One envelope drawing covers every state the app shows: open or closed, buttoned or coming undone, glowing when about to open, stamped once delivered, calm while on its way, with a letter tucked in or rising out.
- The envelope tells where its button sits, so the sealing animation can sew a button exactly onto it.
- The app icon is the production launcher icon in the light colors, also in dark mode. The branding tool paints the launcher icons, including the dark ones, with the same code, so changing it means regenerating them.
- Letter paper's lines are spaced to the letter style, so handwritten text sits on them. A letter's PDF is ruled with the same drawing.

## Why

- Drawing in code needs no packages or image assets (decisions log, 2026-11-24).

## Related

- [App](../../app/CLAUDE.md): the theme that carries `Knit` and the stitched shapes.
- [Messages](../../features/messages/CLAUDE.md) and [tutorial](../../features/tutorial/CLAUDE.md): the main users of the drawings.
- [Settings](../../features/settings/CLAUDE.md): shows the app icon on the license page.
- [Tools](../../../tool/CLAUDE.md): paints the icons and store art with the same painters.
