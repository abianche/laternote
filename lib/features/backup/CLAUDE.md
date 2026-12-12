# Backup

Keeps a copy of every letter in a folder the user picks, such as one in iCloud Drive or Google Drive, so the folder's own app can sync it. Owns the backup folder setting, the native code that keeps access to the folder and writes in it, and the Backup folder and Back up now rows in Settings. The app itself never goes online.

## Flows

- **Choose the first folder:** Backup folder row → warn that the file isn't encrypted and sealed letters in it can be read → system folder picker (Files on iOS, any document provider on Android) → keep access to it → remember it in secure storage.
- **Change or turn off:** Backup folder row → dialog naming the folder and the file → Change folder picks a new one with no warning and gives up access to the old one → Turn off forgets the folder and gives up access; files already there stay.
- **Back up now:** shown only while a folder is chosen → every letter in the export format → write it to a temporary file in the folder → replace `laternote-backup.json` with it → say the letters were backed up.

## Rules and edge cases

- The file is the current export file ([Messages](../messages/CLAUDE.md)) with a fixed name, so Import reads it as is and each backup replaces the last one.
- The new backup goes to a temporary file first and replaces the old one only once it is complete, so a failed or partial write leaves the previous backup as it was. A partial file is deleted when the folder still allows it; a complete one that couldn't replace the old backup is kept.
- On Android the old backup is renamed aside before the new file takes its name, and renamed back if that fails. A copy left aside by a replace that never finished is put back before the next backup.
- Failures say why: the folder is gone, the app may no longer write there, there is no space, or the folder can't hold backups. The first two ask the user to choose the folder again.
- Access survives restarts and reboots with no new prompt: iOS keeps a bookmark to the folder, refreshed when the system marks it stale, and Android keeps a persistable permission to it.
- On Android a provider that can't create, rename or delete files is refused when the folder is picked: the picker's folder is tested with a throwaway file, and access is given up again if it fails. iOS replaces the old file with the new one in one step.
- Picking the same folder again keeps access to it; only a different folder releases the earlier one.
- Writes run off the main thread and use file coordination on iOS, so iCloud Drive and other providers see the change.
- `BackupFolderRepository` is the only code that talks to the native side and stores the folder.

## Why

- A folder the cloud app syncs gives an off-device copy with no network code, account or cloud API in the app, and it isn't limited by Android Auto Backup's 25 MB cap (decisions log, 2026-12-12).
- Android has no atomic replace for document providers, hence the temporary file and rename, and the check at pick time instead of a backup that can never finish.

## Related

- [Messages](../messages/CLAUDE.md): the export format and the letters backed up; Import reads the backup file.
- [Settings](../settings/CLAUDE.md): hosts the rows, under Your letters.
- [Install](../install/CLAUDE.md): a fresh install forgets the backup folder with the rest of secure storage.
