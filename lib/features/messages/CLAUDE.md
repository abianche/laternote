# Messages

Writing, sealing, listing, opening and deleting letters, printing opened ones, and moving them to and from a file. Owns the one unsealed draft, the sealed letters (`MessagesRepository` is the only code that touches them), the attached image, voice message and place, and the export file format. Home's Inbox (with its groups) and Sealed tabs, the compose, review and letter screens, and the Export and Import rows in Settings are built here.

## Flows

- **Compose:** the draft is restored → edits are autosaved on the device, and a pending edit is saved when the app goes to the background → "Seal…" checks the text, place and time and opens the review screen.
- **Seal:** review → check text, place and time again → insert the letter with the device's time zone → refresh the Sealed list and sync notifications → delete the draft → sew the button on, offer notifications while the user hasn't decided, and go to the Sealed tab.
- **Discard:** confirm → delete the draft, its image and its voice message from the device → home.
- **Attach an image:** pick a photo → it comes back scaled down → reject it if too large or unreadable → save it with the draft.
- **Record a voice message:** tap record → if the microphone isn't allowed yet, explain why, then show the system prompt; if denied, say how to turn it on and offer the device settings → record → stop → save it with the draft → play it back, record again or remove it.
- **Delete a sealed letter:** Sealed list → confirm → delete only if the letter isn't ready → refresh the list, also on failure → cancel its notification.
- **Delete an opened letter:** letter screen or a Read row in the Inbox → confirm, saying it can't be undone and that exports and backups keep their copies → delete only if the letter is ready and opened → refresh the Inbox, also on failure → clear its notification → from the letter screen, go home.
- **Browse the Inbox:** new letters at the top → read ones in groups by year written (the default), year opened or place, chosen from the Read header → tap a group's header to open or close it → the grouping and each opened or closed group are saved on the device.
- **Open:** Inbox (new letters before read ones) → read the letter if it is ready → record the first open → show it, with the opening animation the first time only.
- **Print or save as PDF:** opened letter → Print, Share or Save → check again that it is ready → draw its pages and build the PDF → system print dialog, share sheet or save dialog.
- **Export:** warn that the file isn't encrypted → Share or Save → write every letter to one dated JSON file → system save dialog or share sheet.
- **Import:** pick a file → read the whole file → add the letters whose ID isn't stored yet, in one transaction → refresh lists and sync notifications → say how many were added.

## Rules and edge cases

- A letter's text can't be blank and holds at most 20,000 characters; a place holds at most 80 and is trimmed, with blank meaning none. Lengths count code points, as the database checks do.
- The delivery time must still be in the future when sealing, not only when reviewing. It is stored in UTC with the zone at writing time, and shown in the device's current zone.
- Before a letter is ready only export reads its text, image, voice message or place; lists show dates, and the Inbox shows opened letters' places only as group names. The lists never load images or voice messages, and notifications never mention them.
- A sealed letter can't be edited. It can be deleted only before it is ready; past its time the Sealed entry shows "opening soon" with no delete button until the next refresh moves it to the inbox. A ready letter can be deleted only once it has been opened, so New rows in the Inbox have no delete button; a letter whose first open failed to be recorded is refused until it is opened again.
- Once the insert succeeds the letter counts as sealed even if deleting the draft fails, so it is never sealed twice. A failed notification never fails a seal.
- Back is blocked while sealing; a failed seal takes the letter back out and shows why.
- A failed draft save leaves the draft editable and sealable; compose says it isn't saved until its text, image and voice message all are, and the next edit retries whichever failed.
- A draft that can't be read, including one the device can no longer decrypt, is deleted. If the OS empties the cache the draft loses only its image and voice message.
- Failing to record the first open never blocks reading; the letter stays new until the next open. A tap skips the opening animation.
- Images come only from the device's photos, through the system picker, so no photo permission is asked (iOS still needs a usage description). Images are scaled down when picked and rejected over 5 MB or if they can't be decoded.
- A letter has at most one voice message, of up to 2 minutes, and still needs text. Recording again replaces the old one only once the new one ends.
- Recording stops, and keeps what was recorded, at 2 minutes, when a call interrupts it, when the app goes to the background (also when the screen locks) and when compose is left. Discarding the draft drops it. "Seal…" is off while recording.
- A voice message is loaded only when played, and pauses in the background. It is recorded to and played from a temporary file in the cache, deleted afterwards; one left by a killed app goes with the next recording or playback, or with the draft.
- `LetterVoiceRepository` owns both the recorder and the player, and closes the player before recording: on iOS a closing player turns off the audio session they share.
- The place is typed by hand; there is no location permission or GPS. The review screen, the opened letter and its PDF show it, handwritten at the top of the paper. The Inbox shows opened letters' places only as group names; the list never gets a new letter's place, and notifications never show it.
- Inbox groups are made on the device from the dates and place, in the device's current zone, newest first; a year with more than 20 letters is split into months. Places match ignoring case and outer spaces, are named as the newest letter writes them, and are ordered by their newest letter, with "No place" last. A group starts open if its year (for a place, the year its newest letter arrived) is the current one, and stays as the user leaves it. Closed groups build no rows, and rows build as they scroll into view.
- The grouping and the groups the user opened or closed are kept in secure storage; if they can't be read every group gets its default, and if saving fails the choice still applies until the app closes. A saved place group is forgotten whenever the Inbox loads and no opened letter has that place, so deleting a letter leaves none of its place behind.
- The draft is kept in the device's secure storage (on iOS this device only, never in backups); its image and voice message are files in the cache directory, also left out of backups.
- Only a ready letter can become a PDF, one at a time. It holds the dates as the letter screen words them but without the time zone (the opening date is the one it was set to), the place, the text over as many pages as it needs, and the image, under the text if it fits or on its own page. An image that can't be shown gets a placeholder. The voice message is left out.
- The PDF is always in the light colors, on US Letter paper where the device's country uses it and A4 elsewhere. Each page has a small "Laternote" at the foot. Its pages are images, so the text can't be selected. Closing the letter while its PDF is being made cancels it.
- The export file is versioned JSON with every letter's fields, times in UTC, and images and voice messages in base64; the format is defined next to its reader and writer in `data/`. Import reads the current version and the three before it (letters without voice messages, then without places, then without images either).
- An unknown format or version, one invalid letter, an ID that isn't a UUID, a repeated ID or a time without a zone rejects the whole file, and nothing is added. Very large files (over 200 MB) are refused before reading. Importing the same file twice adds nothing. Imported images and voice messages are checked for size but not decoded; an image that can't be shown gets a placeholder, and a voice message that can't be played says so.
- The file, image, voice, share and print plugins are each used by one repository, which turns their failures into app errors.

## Why

- Drafts stay on the device and sealing is a separate step, so people can take their time while sealed letters stay final (decisions log, 2026-11-18).
- The image and voice message live in the letter's row, so they are sealed, backed up, exported and deleted with the letter; the draft's stay in the cache to keep them out of backups (decisions log, 2026-12-04 and 2026-12-08).
- Import reads older versions because those files exist outside the app, and a letter without an image, place or voice message is still valid. An accepted exception to the no-fallbacks rule (decisions log, 2026-12-04).
- Export offers Save as well as Share because Android's share sheet can't save to Files. It is how to move letters to another device or keep a copy outside the OS backup.
- PDF pages are drawn by Flutter so emoji and any script look as they do in the app (decisions log, 2026-12-08). Unlike export there is no encryption warning: it is one letter the user is already reading.
- Import times must carry a zone; one without would depend on the reading device's zone.
- Import checks that IDs are UUIDs because notification IDs are derived from them; one that isn't would stop the notification sync for other letters.
- The import size cap keeps a wrong pick from loading a huge file into memory.
- A failed delete still refreshes the list: the letter has usually just started opening, and the list should say so.
- Opened letters are grouped automatically, with no folders or tags to manage, so a long Inbox stays easy to browse (decisions log, 2026-12-09).
- A letter is read once before it can be deleted, so the seal's promise is kept (decisions log, 2026-12-09). Deleting removes the whole row, so its image, place, voice message and anything added later go with it; anything else that shows ready letters has to refresh after a delete.

## Related

- [Notifications](../notifications/CLAUDE.md): synced after sealing, deleting and importing; offered after a seal.
- [App](../../app/CLAUDE.md): routes, and opening a letter from a notification.
- [Drawn UI](../../core/ui/CLAUDE.md): envelopes, letter paper, date patches and the sewn button.
- [Settings](../settings/CLAUDE.md): hosts the Export and Import rows.
