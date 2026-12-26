# Backup

Keeps a copy of every letter in a folder the user picks, such as one in iCloud Drive or Google Drive, so the folder's own app can sync it. The copy is updated by itself whenever letters change. Owns the backup folder setting, automatic backups and how the last one went, the native code that keeps access to the folder and writes in it, and the Backup folder and Back up now rows in Settings. The app itself never goes online.

## Flows

- **Choose the first folder:** Backup folder row → warn that the file isn't encrypted and sealed letters in it can be read → system folder picker (Files on iOS, any document provider on Android) → check it for a backup, as below → keep access to it → remember it in secure storage → back up straight away.
- **Offer:** the first letter is sealed with no folder chosen → after the notifications question, if any, ask whether to choose one → Choose folder goes on as from Settings, without the encryption warning; "Ask me later" asks once more after the fifth letter, where the answer is "Not now" and the last one.
- **The folder already has a backup:** if it holds letters that aren't on this device, ask → Add letters adds them here as Import does, then uses the folder → Replace backup uses the folder and loses them → Cancel gives up access and keeps the earlier folder, if any. A file that can't be read offers only Replace and Cancel. With nothing new in it, the folder is used without asking.
- **Automatic backup:** a letter is sealed, imported, received, deleted or opened for the first time, or a reply to one is saved or deleted → wait until letters haven't changed for 3 seconds, or until the app goes to the background → write the backup as Back up now does → the Backup folder row shows when it succeeded.
- **Automatic backup fails:** the row says why, and tapping it offers to choose the folder again → a snack bar on any screen says so, each time → the next change or app start tries again.
- **Change or turn off:** Backup folder row → dialog naming the folder and the file → Change folder picks a new one with no encryption warning and gives up access to the old one → Turn off forgets the folder and gives up access; files already there stay.
- **Back up now:** shown only while a folder is chosen → every letter in the export format → write it to a temporary file in the folder → replace `laternote-backup.json` with it → say the letters were backed up.

## Rules and edge cases

- The file is the current export file ([Messages](../messages/CLAUDE.md)) with a fixed name, so Import reads it as is and each backup replaces the last one.
- The new backup goes to a temporary file first and replaces the old one only once it is complete, so a failed or partial write leaves the previous backup as it was. A partial file is deleted when the folder still allows it; a complete one that couldn't replace the old backup is kept.
- On Android the old backup is renamed aside before the new file takes its name, and renamed back if that fails. A copy left aside by a replace that never finished is put back before the next backup.
- Automatic backups never slow down or fail what changed the letters: they run afterwards, the file is built off the main isolate, and their errors are recorded and told but never passed on. Backups and folder changes run one at a time.
- The offer counts letters the user seals, not received or imported ones, nor those sealed before the app had the offer. Choosing a folder ends it for good, also if backup is turned off later; cancelling the folder picker doesn't. The offer never fails a seal. On Android it says that losing the device loses the letters; on iOS, whose device backup has them, that it could.
- Every failed automatic backup is told, also the retry at start, because a single notice is easy to miss. Back up now reports its own.
- The time of the last success, why the last backup failed and whether changes are still waiting are kept in secure storage, and start over with a new folder. Changes left waiting, by a failure or a killed app, are backed up on the next start, and so is everything when the status can't be read. Every backup holds all letters, so any success catches up.
- Whether a folder's backup has something new goes by whole letters: a reply only the backup has, to a letter that is on the device, doesn't count and is lost when the backup is replaced.
- Deleting a letter removes it from the backup too. Reading a letter again writes nothing.
- Failures say why: the folder is gone, the app may no longer write there, there is no space, or the folder can't hold backups. The first two ask the user to choose the folder again.
- Access survives restarts and reboots with no new prompt: iOS keeps a bookmark to the folder, refreshed when the system marks it stale, and Android keeps a persistable permission to it.
- On Android a provider that can't create, rename or delete files is refused when the folder is picked: the picker's folder is tested with a throwaway file, and access is given up again if it fails. iOS replaces the old file with the new one in one step.
- Picking the same folder again keeps access to it; only a different folder releases the earlier one.
- Writes run off the main thread and use file coordination on iOS, so iCloud Drive and other providers see the change.
- A backup over Import's size cap counts as one that can't be read when its folder is picked. If the check itself fails (e.g. the file is in the cloud and the device is offline), the folder isn't used.
- `BackupFolderRepository` is the only code that talks to the native side and stores the folder.

## Why

- A folder the cloud app syncs gives an off-device copy with no network code, account or cloud API in the app (decisions log, 2026-12-12). On Android it is the only automatic copy: letters are kept out of the cloud backup, which stops at 25 MB without the app knowing (decisions log, 2026-12-26).
- Backup is off until a folder is picked, and an Android phone has no other backup, so it is offered once there is a letter to lose. Two offers, not one per seal, to avoid nagging. The offer leaves out encryption to stay short; the privacy notice covers it.
- Android has no atomic replace for document providers, hence the temporary file and rename, and the check at pick time instead of a backup that can never finish.

- Picking a folder checks it first because someone who reinstalls picks their old one, and the first automatic backup would replace their only copy.
- There is no timer or background task: letters change only while the app is open.

## Related

- [App](../../app/CLAUDE.md): keeps automatic backups running, writes a waiting one when the app goes to the background and shows the failure notice.
- [Messages](../messages/CLAUDE.md): the review screen offers the folder after a seal; the export format and the letters backed up; says when letters change; Import reads the backup file.
- [Settings](../settings/CLAUDE.md): hosts the rows, under Your letters.
- [Install](../install/CLAUDE.md): a fresh install forgets the backup folder with the rest of secure storage.
