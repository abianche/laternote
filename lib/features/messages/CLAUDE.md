# Messages

Writing, sealing, listing, opening and deleting letters, printing opened ones, moving them to and from a file, and giving them to someone else. Letters open at a date or, sealed with an "open when…" note, whenever the user chooses. Owns the one unsealed draft, the writing prompts and their on/off setting, the sealed letters (`MessagesRepository` is the only code that touches them), the attached image, voice message and place, the export and letter file formats, and the native code that receives letter files opened with the app. Home's Inbox (with its groups) and Sealed tabs, the compose, review and letter screens, and the Writing prompts, Export, Import and Open a letter file rows in Settings are built here.

## Flows

- **Compose:** the draft is restored → edits are autosaved on the device, and a pending edit is saved when the app goes to the background → choose "On a date" and pick the time, or "When I choose" and write an "open when…" note → "Seal…" checks the text, place and time or note and opens the review screen.
- **Writing prompt:** compose opens on an empty letter with prompts on → a card above the paper shows a question picked at random → "Another" picks a different one, the close button hides it → the first keystroke hides it until compose opens again.
- **Seal:** review → check text, place and time or note again → insert the letter with the device's time zone → refresh the Sealed list and sync notifications → delete the draft → sew the button on, offer notifications while the user hasn't decided (only for a letter with a date), and go to the Sealed tab.
- **Discard:** confirm → delete the draft, its image and its voice message from the device → home.
- **Attach an image:** pick a photo → it comes back scaled down → reject it if too large or unreadable → save it with the draft.
- **Record a voice message:** tap record → if the microphone isn't allowed yet, explain why, then show the system prompt; if denied, say how to turn it on and offer the device settings → record → stop → save it with the draft → play it back, record again or remove it.
- **Delete a sealed letter:** Sealed list → confirm → delete only if the letter isn't ready → refresh the list, also on failure → cancel its notification.
- **Delete an opened letter:** letter screen or a Read row in the Inbox → confirm, saying it can't be undone and that exports and backups keep their copies → delete only if the letter is ready and opened → refresh the Inbox, also on failure → clear its notification → from the letter screen, go home.
- **Browse the Inbox:** new letters at the top → read ones in groups by year written (the default), year opened or place, chosen from the Read header → tap a group's header to open or close it → the grouping and each opened or closed group are saved on the device.
- **Open when chosen:** a Sealed row with an "open when…" note → tap → confirm → its opening time becomes now, so it is ready and new → refresh both lists → show it, as below.
- **Open:** Inbox (new letters before read ones) → read the letter if it is ready → record the first open → show it, with the opening animation the first time only.
- **Print or save as PDF:** opened letter → Print, Share or Save → check again that it is ready → draw its pages and build the PDF → system print dialog, share sheet or save dialog.
- **Export:** warn that the file isn't encrypted → Share or Save → write every letter to one dated JSON file → system save dialog or share sheet.
- **Import:** pick a file → read the whole file → add the letters whose ID isn't stored yet, in one transaction → refresh lists and sync notifications → say how many were added.
- **Give:** an own Sealed row → Give to someone → a dialog says the file isn't encrypted and asks who it's from (the last name used is suggested) → check the name → read the letter, refusing it if it is ready or was received → write the letter file → share sheet with a file named after the sender and a line with the opening date and store links → "Keep your copy?": Keep leaves it sealed, Remove deletes it as a sealed letter.
- **Receive:** a letter file opened with the app ([app](../../app/CLAUDE.md)) or picked with Open a letter file → read it → add it if its ID isn't stored yet → refresh lists and sync notifications → say who it's from and when it opens, or that it is already here → if added, go to Sealed, or the Inbox if it is already ready.

## Rules and edge cases

- A letter's text can't be blank and holds at most 20,000 characters; a place holds at most 80 and is trimmed, with blank meaning none. Lengths count code points, as the database checks do.
- The delivery time must still be in the future when sealing, not only when reviewing. It is stored in UTC with the zone at writing time, and shown in the device's current zone.
- A letter that opens when chosen has a required "open when…" note (trimmed, never blank, at most 80 characters) and no time; it never notifies. Sealed shows the note instead of a date and countdown; the note can't be changed. Opening it sets its time to that moment, so from then on it is an ordinary ready letter; the Inbox row says "Opened" instead of "Arrived", and the letter screen and PDF show the note and when it was opened instead of "Set to open". Switching compose between the two keeps both the picked time and the note, and seals only the chosen one.
- Before a letter is ready only export and giving read its text, image, voice message or place; lists show dates, and the Inbox shows opened letters' places only as group names. The lists never load images or voice messages, and notifications never mention them.
- A prompt is only for inspiration and never goes into the letter. It shows only when compose opens on an empty letter, and once typing starts or it is dismissed it stays hidden, also if the text is cleared, until compose opens again with a new pick. The 30 prompts are ARB strings (`writingPrompt1` to `writingPrompt30`), so a new one needs `writingPromptCount` raised. Prompts are on until turned off in Settings; the setting is kept in secure storage, a setting that can't be read counts as on, and one that can't be saved still applies until the app closes.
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
- The export file is versioned JSON with every letter's fields, times in UTC, and images and voice messages in base64; the format is defined next to its reader and writer in `data/`. Import reads the current version and the five before it (letters that all have a date, then that are all the user's own, then without voice messages either, then without places, then without images). A letter with no time must have a note and not be opened.
- An unknown format or version, one invalid letter, an ID that isn't a UUID, a repeated ID or a time without a zone rejects the whole file, and nothing is added. Very large files (over 200 MB) are refused before reading. Importing the same file twice adds nothing. Imported images and voice messages are checked for size but not decoded; an image that can't be shown gets a placeholder, and a voice message that can't be played says so.
- A received letter has a sender; the user's own have none. Received letters show "From …" in Sealed, the Inbox and the letter screen, are sealed like the user's own (they can't be edited, can be deleted before they are ready) and can't be given on. The sender is a trimmed name of at most 40 characters, never blank.
- A letter file holds one never-opened letter with its sender, image, voice message and "open when…" note, as gzip of versioned JSON; the format is defined next to the export's in `data/`. Version 1 files, whose letter has a date, are still read. Anything else, a file over 12 MB compressed or unpacked, or one invalid field rejects it and adds nothing. Receiving the same file twice, or the sender opening their own, adds nothing.
- The share text and file name give only the sender and the opening date, or that it opens when the recipient chooses, never the text, place or note.
- Opened files are received one at a time, in order, also when one is picked meanwhile.
- The file, image, voice, share and print plugins are each used by one repository, which turns their failures into app errors. `OpenedFilesRepository` is the only code that talks to the native side receiving opened files: the file is read off the main thread, refused over the cap before it is read, and on iOS the copy the system made is deleted.

## Why

- Drafts stay on the device and sealing is a separate step, so people can take their time while sealed letters stay final (decisions log, 2026-11-18).
- The image and voice message live in the letter's row, so they are sealed, backed up, exported and deleted with the letter; the draft's stay in the cache to keep them out of backups (decisions log, 2026-12-04 and 2026-12-08).
- Import reads older versions because those files exist outside the app, and a letter without an image, place, voice message, sender or note is still valid. Older letter files are read for the same reason. An accepted exception to the no-fallbacks rule (decisions log, 2026-12-04).
- Export offers Save as well as Share because Android's share sheet can't save to Files. It is how to move letters to another device or keep a copy outside the OS backup.
- PDF pages are drawn by Flutter so emoji and any script look as they do in the app (decisions log, 2026-12-08). Unlike export there is no encryption warning: it is one letter the user is already reading.
- Import times must carry a zone; one without would depend on the reading device's zone.
- Import checks that IDs are UUIDs because notification IDs are derived from them; one that isn't would stop the notification sync for other letters.
- The import size cap keeps a wrong pick from loading a huge file into memory.
- A letter file is compressed so previews (Quick Look, Files, Mail) don't show the text; a key inside the same file couldn't truly protect it, so the seal stays a promise, and forwarding is accepted (decisions log, 2026-12-10). The unpacked size is capped too, so a small file can't fill memory.
- Open a letter file offers only letter files on iOS, which knows the type the app declares. Android doesn't know the extension, so its picker offers every file; that also covers files whose type a messaging app dropped. The content is checked either way.
- The sender's copy isn't removed by itself: the share sheet can't reliably tell a send from a cancel, so the user decides.
- A failed delete still refreshes the list: the letter has usually just started opening, and the list should say so.
- A letter that opens when chosen gets its time when opened, rather than a status of its own, so the Inbox, deleting, PDFs and export treat it like any ready letter (decisions log, 2026-12-11). Opening asks first, because it can't be undone.
- Opened letters are grouped automatically, with no folders or tags to manage, so a long Inbox stays easy to browse (decisions log, 2026-12-09).
- A letter is read once before it can be deleted, so the seal's promise is kept (decisions log, 2026-12-09). Deleting removes the whole row, so its image, place, voice message and anything added later go with it; anything else that shows ready letters has to refresh after a delete.

## Related

- [Notifications](../notifications/CLAUDE.md): synced after sealing, deleting and importing; offered after a seal.
- [App](../../app/CLAUDE.md): routes, and opening a letter from a notification.
- [Drawn UI](../../core/ui/CLAUDE.md): envelopes, letter paper, date patches and the sewn button.
- [Settings](../settings/CLAUDE.md): hosts the Writing prompts, Export, Import and Open a letter file rows.
- [App](../../app/CLAUDE.md): receives letter files opened with the app, shows the outcome and goes to the letter's tab.
