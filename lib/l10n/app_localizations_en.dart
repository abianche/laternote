// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get errorUnexpected => 'Something went wrong. Please try again.';

  @override
  String get errorInvalidFile =>
      'This file isn\'t a Laternote export or is damaged. Nothing was imported.';

  @override
  String get errorLinkOpen => 'Couldn\'t open the link.';

  @override
  String get errorImage => 'Couldn\'t use this image. Try another one.';

  @override
  String get errorMicrophoneDenied =>
      'To record a voice message, allow the microphone for Laternote in your device\'s settings.';

  @override
  String get errorRecording =>
      'Couldn\'t record the voice message. Please try again.';

  @override
  String get errorPlayback => 'Couldn\'t play the voice message.';

  @override
  String get errorBackupFolderMissing =>
      'The backup folder can\'t be found. Choose it again.';

  @override
  String get errorBackupPermissionLost =>
      'Laternote can no longer write to the backup folder. Choose it again.';

  @override
  String get errorBackupNoSpace =>
      'There isn\'t enough space for the backup. The previous backup is unchanged.';

  @override
  String get errorBackupUnsupportedFolder =>
      'This folder can\'t hold backups. Choose another one.';

  @override
  String get errorBackupFailed =>
      'Couldn\'t write the backup. The previous backup is unchanged.';

  @override
  String get validationBodyEmpty => 'Write something to your future self.';

  @override
  String validationBodyTooLong(int max) {
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return 'Keep it under $maxString characters.';
  }

  @override
  String validationPlaceTooLong(int max) {
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return 'Keep the place under $maxString characters.';
  }

  @override
  String get validationOpenWhenEmpty => 'Write when to open it.';

  @override
  String validationOpenWhenTooLong(int max) {
    return 'Keep it under $max characters.';
  }

  @override
  String get validationDeliveryMissing => 'Pick a delivery date and time.';

  @override
  String get validationDeliveryInPast => 'Pick a time in the future.';

  @override
  String get validationAlreadyOpening =>
      'This message is already opening, so it can\'t be deleted.';

  @override
  String get validationNotOpenedYet =>
      'Read this letter once before deleting it.';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonDelete => 'Delete';

  @override
  String get homeSettingsTooltip => 'Settings';

  @override
  String get homeInboxTab => 'Inbox';

  @override
  String get homeSealedTab => 'Sealed';

  @override
  String get quickActionSealLetter => 'Seal a letter';

  @override
  String get quickActionSealedLetters => 'Sealed letters';

  @override
  String get homeNewMessage => 'New message';

  @override
  String get homeStartHere => 'Start here';

  @override
  String homeNewCount(int count) {
    return '$count new';
  }

  @override
  String homeSealedCount(int count) {
    return '$count waiting';
  }

  @override
  String get inboxLoading => 'Loading your inbox…';

  @override
  String get inboxEmpty =>
      'Nothing has opened yet. Your messages arrive here when their time comes.';

  @override
  String get inboxNewHeader => 'New';

  @override
  String get inboxForYou => 'A letter for you';

  @override
  String get inboxTapToOpen => 'Tap the envelope to open it';

  @override
  String get inboxReadHeader => 'Read';

  @override
  String inboxArrived(String date) {
    return 'Arrived $date';
  }

  @override
  String inboxOpened(String date) {
    return 'Opened $date';
  }

  @override
  String inboxWrittenOn(String date) {
    return 'Written on $date';
  }

  @override
  String inboxGroupCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count letters',
      one: '1 letter',
    );
    return '$_temp0';
  }

  @override
  String get inboxNoPlace => 'No place';

  @override
  String get inboxGroupingLabel => 'Group read letters';

  @override
  String get inboxGroupingYearWritten => 'By year written';

  @override
  String get inboxGroupingYearOpened => 'By year opened';

  @override
  String get inboxGroupingPlace => 'By place';

  @override
  String get inboxWithPhoto => 'with a photo';

  @override
  String get inboxWithVoice => 'with a voice message';

  @override
  String get inboxCapsule => 'Capsule';

  @override
  String get inboxReadAgain => 'Read again';

  @override
  String get sealedLoading =>
      'Loading your sealed messages… You can start a new one meanwhile.';

  @override
  String get sealedEmpty =>
      'Nothing sealed yet. Tap the page below to write to your future self.';

  @override
  String get sealedOpeningSoon => 'Opening soon';

  @override
  String get sealedNext => 'Next to open';

  @override
  String get sealedToday => 'today';

  @override
  String get sealedWhenever => 'Open whenever you like';

  @override
  String get sealedOpens => 'Opens';

  @override
  String sealedOpensAt(String time) {
    return 'at $time';
  }

  @override
  String get sealedOpensWhenChosen => 'when you choose';

  @override
  String get sealedOpenContent =>
      'It moves to your Inbox. This can\'t be undone.';

  @override
  String get sealedOpenNow => 'Open now';

  @override
  String messagePlace(String place) {
    return 'Written from $place';
  }

  @override
  String get sealedOn => 'Sealed on';

  @override
  String get sealedWrittenBy => 'Written by';

  @override
  String get sealedWrittenOn => 'Written on';

  @override
  String sealedDateRange(String first, String last) {
    return '$first – $last';
  }

  @override
  String sealedCountdown(String duration) {
    return 'in $duration';
  }

  @override
  String countdownYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count years',
      one: '1 year',
    );
    return '$_temp0';
  }

  @override
  String countdownMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count months',
      one: '1 month',
    );
    return '$_temp0';
  }

  @override
  String countdownDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String countdownHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String countdownMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String get countdownUnderMinute => 'less than a minute';

  @override
  String get sealedDeleted => 'Message deleted.';

  @override
  String get sealedDeleteTitle => 'Delete this sealed message?';

  @override
  String get sealedDeleteContent =>
      'It will never open. This can\'t be undone.';

  @override
  String get messageTitle => 'Message';

  @override
  String get messageOpeningEnvelope => 'Opening the envelope. Tap to skip.';

  @override
  String get letterImageLabel => 'Image attached to the letter';

  @override
  String get messageUnavailable =>
      'This message isn\'t available. It may not have opened yet, or it was deleted.';

  @override
  String get messageOpening => 'Opening your message…';

  @override
  String get messageDeleteTitle => 'Delete this letter?';

  @override
  String get messageDeleteContent =>
      'It will be deleted from this device for good, with everything attached to it. This can\'t be undone. Copies in files you exported or in device backups stay as they are.';

  @override
  String get replyAction => 'Reply to your past self';

  @override
  String get replyHint => 'Dear past me,';

  @override
  String get replyFinalNote =>
      'Once saved, your reply can\'t be edited, only deleted.';

  @override
  String get replySave => 'Save reply';

  @override
  String replyLater(String duration) {
    return 'Replied $duration later';
  }

  @override
  String replyWrittenOn(String date) {
    return 'Written on $date';
  }

  @override
  String get replyDelete => 'Delete reply';

  @override
  String get replyDeleteTitle => 'Delete this reply?';

  @override
  String get replyDeleteContent => 'The letter stays. This can\'t be undone.';

  @override
  String get replyDeleted => 'Reply deleted.';

  @override
  String get replyDiscardTitle => 'Discard your reply?';

  @override
  String get replyDiscardContent => 'It hasn\'t been saved.';

  @override
  String get messageDeleted => 'Letter deleted.';

  @override
  String messageWrittenOn(String date) {
    return 'Written on $date';
  }

  @override
  String messageSetToOpen(String delivery) {
    return 'Set to open $delivery';
  }

  @override
  String messageOpenedWhenChosen(String delivery) {
    return 'Opened $delivery';
  }

  @override
  String deliveryDateTime(String date, String time) {
    return '$date at $time';
  }

  @override
  String get composeTitle => 'New message';

  @override
  String get composeDiscardTooltip => 'Discard draft';

  @override
  String get composeDiscardTitle => 'Discard draft?';

  @override
  String get composeDiscardContent => 'It will be deleted from this device.';

  @override
  String get composeKeep => 'Keep';

  @override
  String get composeDiscard => 'Discard';

  @override
  String get composeBodyHint => 'Dear future me,';

  @override
  String get composeDeliverOn => 'Deliver on';

  @override
  String get composeOpensOnDate => 'On a date';

  @override
  String get composeOpensWhenChosen => 'When I choose';

  @override
  String get composeOpenWhenHint => 'Open when…';

  @override
  String get composePickDateTime => 'Pick a date and time';

  @override
  String get composeSeal => 'Seal…';

  @override
  String get composePlaceHint => 'Where are you writing from?';

  @override
  String get composeVoice => 'Voice';

  @override
  String get composePhoto => 'Photo';

  @override
  String get composePlace => 'Place';

  @override
  String get composeAddImage => 'Add an image';

  @override
  String get composeAddingImage => 'Adding the image…';

  @override
  String get composeAddPlace => 'Add a place';

  @override
  String get composeShowVoice => 'Show the voice message';

  @override
  String get composeShowImage => 'Show the image';

  @override
  String get composeShowPlace => 'Show the place';

  @override
  String get composeInLetter => 'in the letter';

  @override
  String get composeRemoveImage => 'Remove image';

  @override
  String get voiceTitle => 'Voice message';

  @override
  String get voicePlay => 'Play voice message';

  @override
  String get voicePause => 'Pause voice message';

  @override
  String voiceProgress(String position, String duration) {
    return '$position / $duration';
  }

  @override
  String get voiceSeek => 'Playback position';

  @override
  String voicePosition(String position, String duration) {
    return '$position of $duration';
  }

  @override
  String get voiceRecord => 'Record a voice message';

  @override
  String get voiceListening => 'Listening';

  @override
  String voiceTimeLeft(String time) {
    return '$time of yarn left';
  }

  @override
  String voiceTimeUsed(String time) {
    return '$time recorded';
  }

  @override
  String get voiceCut => 'Cut';

  @override
  String get voiceCutLabel => 'Cut: stop and keep the recording';

  @override
  String get voiceRecordAgain => 'Record again';

  @override
  String get voiceRemove => 'Remove recording';

  @override
  String get microphoneExplainTitle => 'Record your voice';

  @override
  String get microphoneExplainBody =>
      'Laternote needs the microphone to record a voice message for your letter. It listens only while you record, and the recording stays on this device.';

  @override
  String get microphoneExplainContinue => 'Continue';

  @override
  String get microphoneDeniedTitle => 'The microphone is off';

  @override
  String get microphoneOpenSettings => 'Open settings';

  @override
  String get composeSaveFailed =>
      'Not saved on this device. Keep the app open or try again.';

  @override
  String get composeSavedLocally => 'Your draft is saved on this device only.';

  @override
  String get openingDateTitle => 'When does it open?';

  @override
  String get openingDateTape => 'Tape measure for the opening date';

  @override
  String get openingDateTapeHint => 'Pull the tape: each big mark is a month';

  @override
  String get openingDateToday => 'Today';

  @override
  String get openingDateDayBefore => '−1 day';

  @override
  String get openingDateDayAfter => '+1 day';

  @override
  String get openingDateExact => 'Pick the date';

  @override
  String get openingDateDay => 'Date';

  @override
  String get openingDateMorning => 'Morning';

  @override
  String get openingDateAfternoon => 'Afternoon';

  @override
  String get openingDateEvening => 'Evening';

  @override
  String get openingDateTime => 'Time';

  @override
  String get openingDateDone => 'Done';

  @override
  String get reviewTitle => 'Review';

  @override
  String get reviewSealing => 'Sealing your message';

  @override
  String get sewToSeal => 'Slide the needle to sew it shut';

  @override
  String get reviewSealedHint =>
      'Once sealed, you can\'t read it until it opens.';

  @override
  String get reviewOpens => 'When does it open?';

  @override
  String get reviewLetter => 'Your letter';

  @override
  String get reviewSealedWhenChosenHint =>
      'Once sealed, you can\'t read it until you choose to open it.';

  @override
  String get reviewSealButton => 'Seal message';

  @override
  String get reviewEdit => 'Edit';

  @override
  String reviewSealedUntil(String delivery) {
    return 'Sealed until $delivery.';
  }

  @override
  String get reviewSealedWhenChosen => 'Sealed. Open it when you choose.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSectionWriting => 'Writing';

  @override
  String get settingsSectionAppearance => 'Appearance';

  @override
  String get settingsSectionLetters => 'Your letters';

  @override
  String get settingsSectionAbout => 'About';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get appearanceSystem => 'System';

  @override
  String get appearanceLight => 'Light';

  @override
  String get appearanceDark => 'Dark';

  @override
  String get settingsPrivacy => 'Privacy & data';

  @override
  String get settingsTutorial => 'How Laternote works';

  @override
  String get settingsExport => 'Export letters';

  @override
  String get settingsExportSubtitle =>
      'Save a copy of all your letters as a file';

  @override
  String get settingsImport => 'Import letters';

  @override
  String get settingsImportSubtitle => 'Add letters from an exported file';

  @override
  String get settingsVersion => 'Version';

  @override
  String settingsVersionValue(String version, String build) {
    return '$version ($build)';
  }

  @override
  String get settingsVersionUnavailable => 'Unavailable';

  @override
  String get settingsMadeBy => 'Made by Althenos';

  @override
  String get settingsMadeByHint => 'Opens althenos.com in the browser';

  @override
  String get exportWarningTitle => 'Export your letters?';

  @override
  String get exportWarningBody =>
      'The file isn\'t encrypted. It holds the text of all your letters, including sealed ones, and anyone with the file can read them.';

  @override
  String get exportSave => 'Save to device';

  @override
  String get exportShare => 'Share';

  @override
  String get exportSaved => 'Letters saved';

  @override
  String get settingsBackupFolder => 'Backup folder';

  @override
  String get settingsBackupFolderOff =>
      'Off. Keep a copy of your letters in a folder like iCloud Drive or Google Drive';

  @override
  String settingsBackupFolderOn(String folder) {
    return 'Backing up to $folder';
  }

  @override
  String settingsBackupLast(String when) {
    return 'Last backup: $when';
  }

  @override
  String settingsBackupFailed(String folder, String reason) {
    return 'Backup to $folder isn\'t working. $reason';
  }

  @override
  String get settingsBackUpNow => 'Back up now';

  @override
  String settingsBackUpNowSubtitle(String file, String folder) {
    return 'Replace $file in $folder with all your letters';
  }

  @override
  String get backupWarningTitle => 'Back up to a folder?';

  @override
  String get backupWarningBody =>
      'The backup file isn\'t encrypted. It holds the text of all your letters, including sealed ones, and anyone who can open the folder can read them. Laternote updates it whenever your letters change.';

  @override
  String get backupChooseFolder => 'Choose folder';

  @override
  String backupFolderBody(String file, String folder) {
    return 'Laternote replaces $file in $folder whenever your letters change. It never goes online: the app that owns the folder, like iCloud Drive, syncs it.';
  }

  @override
  String get backupChangeFolder => 'Change folder';

  @override
  String get backupChooseAgain => 'Choose folder again';

  @override
  String get backupTurnOff => 'Turn off';

  @override
  String get backupFoundTitle => 'This folder already has a backup';

  @override
  String backupFoundBody(int count, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'The backup in $folder has $count letters that aren\'t on this device. Add them here, or replace the backup and lose them.',
      one:
          'The backup in $folder has 1 letter that isn\'t on this device. Add it here, or replace the backup and lose it.',
    );
    return '$_temp0';
  }

  @override
  String backupFoundUnreadable(String folder) {
    return 'Laternote can\'t read the backup in $folder. If you use this folder, it will be replaced.';
  }

  @override
  String get backupFoundAdd => 'Add letters';

  @override
  String get backupFoundReplace => 'Replace backup';

  @override
  String backupFailedNotice(String reason) {
    return 'Automatic backup failed. $reason';
  }

  @override
  String get backupPromptTitle => 'Keep a copy of your letters?';

  @override
  String get backupPromptBody =>
      'Your letters are on this device, so losing it could mean losing them. Choose a folder, like one in iCloud Drive or Google Drive, and Laternote keeps a copy there up to date. You can also do this later in Settings.';

  @override
  String get backupPromptBodyAndroid =>
      'Your letters are only on this device, so if you lose it, you lose them. Choose a folder, like one in Google Drive, and Laternote keeps a copy there up to date. You can also do this later in Settings, or export your letters there.';

  @override
  String get backupPromptLater => 'Ask me later';

  @override
  String get backupPromptNotNow => 'Not now';

  @override
  String get backupDone => 'Letters backed up';

  @override
  String get pdfAction => 'Print or save as PDF';

  @override
  String get pdfPrint => 'Print';

  @override
  String get pdfPreparing => 'Preparing the PDF…';

  @override
  String get pdfSaved => 'PDF saved';

  @override
  String importAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count letters added',
      one: '1 letter added',
      zero: 'No new letters in this file',
    );
    return '$_temp0';
  }

  @override
  String get tutorialSkip => 'Skip';

  @override
  String get tutorialBack => 'Back';

  @override
  String get tutorialNext => 'Next';

  @override
  String get tutorialFinish => 'Finish';

  @override
  String tutorialStep(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get tutorialWriteTitle => 'Write to your future self';

  @override
  String get tutorialWriteBody =>
      'Write a message, then choose the day and time it should open, or keep it to open whenever you choose.';

  @override
  String get tutorialSealTitle => 'Seal it';

  @override
  String get tutorialSealBody =>
      'Once sealed, you can\'t read or edit a message until it opens. You can only delete it.';

  @override
  String get tutorialOpenTitle => 'Open it when it\'s ready';

  @override
  String get tutorialOpenBody =>
      'When its time comes, it arrives in your inbox. Turn on notifications to hear about it.';

  @override
  String get tutorialDeviceTitle => 'It stays on this device';

  @override
  String get tutorialDeviceBody =>
      'There are no accounts or servers. From Settings you can keep a copy of your messages in a backup folder, or export them.';

  @override
  String get privacyTitle => 'Privacy & data';

  @override
  String get privacyDraftsTitle => 'Drafts stay on this device';

  @override
  String get privacyDraftsBody =>
      'While you write, your draft\'s text is saved encrypted on this device only, and an image or voice message you add is kept with it in the app\'s own folder. They are all deleted when you seal or discard the draft, and they are never included in backups. Letters guests write for a capsule are saved the same way until you seal or discard it.';

  @override
  String get privacySealedTitle => 'Sealed messages stay on this device';

  @override
  String get privacySealedBody =>
      'Laternote has no accounts and no servers. Sealed messages are stored on this device with their opening time and time zone, or their \"open when…\" note, and never leave it except in backups of your iPhone or iPad, a transfer to a new device, the backup folder you choose, exports you make or letters you give to someone as a file or a QR code. A given letter isn\'t encrypted, and anyone its file reaches, or who scans its code, can add it. The camera is used only to scan a letter someone shows you, and nothing it sees is saved.';

  @override
  String get privacyNotificationsTitle => 'Notifications';

  @override
  String get privacyNotificationsBody =>
      'A notification only says \"A message is ready\", and who it\'s from when someone gave it to you, or the name of the capsule that opened. It never contains what was written, so nothing private shows on your lock screen. Your phone schedules it itself when you seal a message, so nothing is sent anywhere.';

  @override
  String get privacyAppLockTitle => 'App lock';

  @override
  String get privacyAppLockBody =>
      'You can turn on App lock in Settings. Your device checks your face, fingerprint or passcode itself and only tells Laternote whether it worked; Laternote never sees or stores them. The lock keeps out someone who picks up your phone, but it doesn\'t encrypt the app\'s files.';

  @override
  String get privacyTrackingTitle => 'No tracking';

  @override
  String get privacyTrackingBody =>
      'Laternote has no analytics, ads or crash reporting.';

  @override
  String get privacyDeletionTitle => 'Deleting your messages';

  @override
  String get privacyDeletionBody =>
      'Uninstalling Laternote deletes your messages from this device. On iPhone and iPad, your draft can stay after uninstalling, so discard it first. Copies in your device backups or in files you exported stay until you delete them.';

  @override
  String get privacyBackupsTitle => 'Backups';

  @override
  String get privacyBackupsBody =>
      'On iPhone and iPad, your sealed messages are included in your device\'s backup, so restoring it brings them back. On Android they are never in your phone\'s cloud backup: if you lose the phone, you lose them, unless you chose a backup folder or exported them. On Android 9 or later, a direct transfer to a new phone can bring them along. If you choose a backup folder, all your letters are written there whenever they change, as one file that isn\'t encrypted, and the app that owns the folder, like iCloud Drive or Google Drive, may sync it. The seal follows this device\'s clock: anyone who changes the clock or reads the app\'s files can open a message early.';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsOn => 'On. You\'ll hear when a message opens.';

  @override
  String get notificationsDenied =>
      'Off. Tap to turn them on in your device settings.';

  @override
  String get notificationsUndecided => 'Off. Tap to turn on.';

  @override
  String get notificationsUnavailable => 'Not available on this device.';

  @override
  String get notificationsPromptTitle => 'Know when it opens';

  @override
  String get notificationsPromptContent =>
      'We\'ll send a notification when a message is ready to read. It never shows what you wrote.';

  @override
  String get notificationsNotNow => 'Not now';

  @override
  String get notificationsTurnOn => 'Turn on';

  @override
  String get notificationReadyTitle => 'A message is ready';

  @override
  String get notificationReadyBody => 'Tap to open it.';

  @override
  String get notificationChannelName => 'Ready messages';

  @override
  String get errorInvalidLetterFile =>
      'This isn\'t a Laternote letter, or it\'s damaged. Nothing was added.';

  @override
  String get errorOwnLetterFile =>
      'This file comes from Laternote itself, so it wasn\'t added. To give the letter, share it with another app.';

  @override
  String get validationSenderEmpty => 'Write who the letter is from.';

  @override
  String validationSenderTooLong(int max) {
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return 'Keep the name under $maxString characters.';
  }

  @override
  String inboxFrom(String sender, String date) {
    return 'From $sender, written on $date';
  }

  @override
  String messageFrom(String sender) {
    return 'From $sender';
  }

  @override
  String notificationReadyFromTitle(String sender) {
    return 'A message from $sender is ready';
  }

  @override
  String get sealedGive => 'Give';

  @override
  String get giveTitle => 'Give this letter to someone';

  @override
  String get giveBody =>
      'Share it as a file, or show a QR code if they\'re with you. In their Laternote it stays sealed until its date. Neither is encrypted.';

  @override
  String get giveBodyWhenChosen =>
      'Share it as a file, or show a QR code if they\'re with you. In their Laternote it stays sealed until they choose to open it. Neither is encrypted.';

  @override
  String get giveFromLabel => 'From';

  @override
  String get giveFromHint => 'Your name';

  @override
  String get giveShare => 'Share file';

  @override
  String get giveShowCode => 'Show QR code';

  @override
  String giveFileName(String sender) {
    return 'Letter from $sender';
  }

  @override
  String giveShareText(
    String sender,
    String date,
    String appStore,
    String googlePlay,
  ) {
    return 'A letter from $sender, sealed until $date. Open it with Laternote:\nApp Store: $appStore\nGoogle Play: $googlePlay\nWith the app installed, tap the file, then Share › Laternote.';
  }

  @override
  String giveShareTextWhenChosen(
    String sender,
    String appStore,
    String googlePlay,
  ) {
    return 'A letter from $sender, to open when you choose. Open it with Laternote:\nApp Store: $appStore\nGoogle Play: $googlePlay\nWith the app installed, tap the file, then Share › Laternote.';
  }

  @override
  String get giveKeepTitle => 'Keep your copy?';

  @override
  String get giveKeepBody =>
      'Keep it in Sealed to have it open for you too, or remove it from this device. The letter you gave stays as it is.';

  @override
  String get giveKeep => 'Keep';

  @override
  String get giveRemove => 'Remove';

  @override
  String get settingsOpenLetter => 'Open a letter file';

  @override
  String get settingsOpenLetterSubtitle => 'Add a letter someone gave you';

  @override
  String get settingsScanLetter => 'Scan a letter';

  @override
  String get settingsScanLetterSubtitle => 'Add a letter shown as a QR code';

  @override
  String get codesTitle => 'Show this letter';

  @override
  String get codesLabel => 'QR code of your letter';

  @override
  String get codesBody =>
      'On their phone, open Laternote, go to Settings, tap Scan a letter and point the camera here.';

  @override
  String codesMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'This letter takes $countString codes, shown one after another. Keep both phones steady until theirs has them all.';
  }

  @override
  String get codesDone => 'They have it';

  @override
  String get scanTitle => 'Scan a letter';

  @override
  String get scanCameraLabel => 'Camera view';

  @override
  String get scanHint => 'Point the camera at the QR code on the other phone.';

  @override
  String scanProgress(int found, int total) {
    final intl.NumberFormat foundNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String foundString = foundNumberFormat.format(found);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$foundString of $totalString codes read. Keep the camera on them.';
  }

  @override
  String get scanUnknownCode => 'This QR code isn\'t a Laternote letter.';

  @override
  String get scanOpenSettings => 'Open settings';

  @override
  String get errorCameraDenied =>
      'To scan a letter, allow the camera for Laternote in your device\'s settings.';

  @override
  String get errorCamera => 'The camera can\'t be used right now. Try again.';

  @override
  String get validationReplyEmpty => 'Write something to your past self.';

  @override
  String validationReplyTooLong(int max) {
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return 'Keep it under $maxString characters.';
  }

  @override
  String get validationReplyRefused =>
      'This letter can\'t take a reply now. Copy your text, then close the letter and open it again.';

  @override
  String get validationAttachmentInCode =>
      'A QR code can\'t hold an image or voice message, so give this letter as a file.';

  @override
  String receiveAdded(String sender, String delivery) {
    return 'A letter from $sender arrived. It opens $delivery.';
  }

  @override
  String receiveAddedWhenChosen(String sender) {
    return 'A letter from $sender arrived. Open it when you choose.';
  }

  @override
  String receiveAddedReady(String sender) {
    return 'A letter from $sender arrived, ready to open.';
  }

  @override
  String get receiveAlreadyHave => 'You already have this letter.';

  @override
  String get composePromptLabel => 'Need a start?';

  @override
  String get composePromptAnother => 'Another';

  @override
  String get composePromptDismiss => 'Hide the question';

  @override
  String get settingsAppLock => 'App lock';

  @override
  String get settingsAppLockSubtitle =>
      'Ask for your face, fingerprint or passcode to open Laternote. This hides your letters from someone holding your phone; it doesn\'t encrypt the app\'s files.';

  @override
  String get settingsAppLockNeedsDeviceLock =>
      'To use this, first set a passcode, fingerprint or face unlock in your device\'s settings.';

  @override
  String get appLockedTitle => 'Laternote is locked';

  @override
  String get appLockUnlock => 'Unlock';

  @override
  String get appLockUnlockReason => 'Unlock to see your letters';

  @override
  String get appLockTurnOnReason => 'Confirm it\'s you to turn on App lock';

  @override
  String get appLockTurnOffReason => 'Confirm it\'s you to turn off App lock';

  @override
  String get appLockRemovedTitle => 'App lock is off';

  @override
  String get appLockRemovedBody =>
      'Your device no longer has a passcode, fingerprint or face unlock, so Laternote can\'t lock itself. Set one up again to turn App lock back on in Settings.';

  @override
  String get appLockContinue => 'Continue';

  @override
  String get errorUnlock => 'Couldn\'t unlock. Please try again.';

  @override
  String get settingsWritingPrompts => 'Writing prompts';

  @override
  String get settingsWritingPromptsSubtitle =>
      'Suggest a question when a letter is empty';

  @override
  String get writingPrompt1 => 'What made you smile today?';

  @override
  String get writingPrompt2 =>
      'What are you hoping will have changed by the time you read this?';

  @override
  String get writingPrompt3 =>
      'Who are you most grateful for right now, and why?';

  @override
  String get writingPrompt4 =>
      'What is worrying you lately that you\'d like to see from a distance?';

  @override
  String get writingPrompt5 =>
      'Describe an ordinary morning in your life right now.';

  @override
  String get writingPrompt6 =>
      'What song keeps playing in your head these days?';

  @override
  String get writingPrompt7 =>
      'What is something you\'re proud of that nobody else noticed?';

  @override
  String get writingPrompt8 =>
      'What would you like to remember about this year?';

  @override
  String get writingPrompt9 =>
      'What advice would you give yourself on a hard day?';

  @override
  String get writingPrompt10 => 'Which small habit do you hope you\'ve kept?';

  @override
  String get writingPrompt11 => 'What does home feel like at the moment?';

  @override
  String get writingPrompt12 =>
      'Who did you talk to today, and what did they mean to you?';

  @override
  String get writingPrompt13 => 'What are you learning right now?';

  @override
  String get writingPrompt14 => 'What is a decision you\'re unsure about?';

  @override
  String get writingPrompt15 => 'What made you laugh until it hurt recently?';

  @override
  String get writingPrompt16 => 'What do you want to forgive yourself for?';

  @override
  String get writingPrompt17 =>
      'Which place makes you feel most like yourself?';

  @override
  String get writingPrompt18 => 'What is a dream you haven\'t told anyone?';

  @override
  String get writingPrompt19 =>
      'What does a perfect weekend look like for you now?';

  @override
  String get writingPrompt20 =>
      'What are you reading, watching or listening to?';

  @override
  String get writingPrompt21 =>
      'What is something kind someone did for you lately?';

  @override
  String get writingPrompt22 => 'What would you like to ask your future self?';

  @override
  String get writingPrompt23 =>
      'What do you hope you\'ve stopped worrying about?';

  @override
  String get writingPrompt24 => 'Describe the view from where you\'re sitting.';

  @override
  String get writingPrompt25 =>
      'What is a promise you want to keep to yourself?';

  @override
  String get writingPrompt26 =>
      'Which smell or taste reminds you of this season of your life?';

  @override
  String get writingPrompt27 => 'What are you looking forward to?';

  @override
  String get writingPrompt28 => 'What is something you\'re still figuring out?';

  @override
  String get writingPrompt29 =>
      'Who do you hope is still close to you when you read this?';

  @override
  String get writingPrompt30 =>
      'What would you like your future self to know about today?';

  @override
  String get homeCapsuleTooltip => 'Guest-book capsule';

  @override
  String get homeCapsuleInProgressTooltip =>
      'Guest-book capsule, collecting letters';

  @override
  String get capsuleTitle => 'Guest-book capsule';

  @override
  String get capsuleIntro =>
      'Pass this phone around: each guest writes a letter and signs it. You then seal them all together, and they open together.';

  @override
  String get capsuleNameLabel => 'Capsule name';

  @override
  String get capsuleNameHint => 'A special day';

  @override
  String get capsuleStart => 'Start the capsule';

  @override
  String get capsuleFirstGuest => 'Hand the phone to the first guest.';

  @override
  String get capsulePass =>
      'Thank you! Your letter is tucked away. Pass the phone to the next guest.';

  @override
  String capsuleLettersSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count letters so far',
      one: '1 letter so far',
      zero: 'No letters yet',
    );
    return '$_temp0';
  }

  @override
  String get capsuleWrite => 'Write a letter';

  @override
  String get capsuleBodyHint => 'Write your letter here';

  @override
  String get capsuleBodyEmpty => 'Write something first.';

  @override
  String get capsuleDone => 'Done';

  @override
  String get capsuleDropLetterTitle => 'Discard this letter?';

  @override
  String get capsuleDropLetterContent => 'It won\'t be added to the capsule.';

  @override
  String get capsuleForOwner => 'End guest mode';

  @override
  String get capsuleUnlockReason => 'Confirm it\'s you to end guest mode';

  @override
  String get capsuleLeaveTitle => 'End guest mode?';

  @override
  String get capsuleLeaveContent =>
      'Only for the owner of this phone. You can hand it to guests again until the capsule is sealed.';

  @override
  String get capsuleLeave => 'End guest mode';

  @override
  String get capsuleNotSealedYet =>
      'Not sealed yet. Until then the letters are saved on this device only and aren\'t in backups.';

  @override
  String get capsuleHandToGuests => 'Hand the phone to guests';

  @override
  String get capsuleSeal => 'Seal the capsule';

  @override
  String capsuleSealHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count letters will be sealed together. Nobody can add letters or read them until it opens.',
      one: '1 letter will be sealed. Nobody can add letters or read them until it opens.',
      zero: 'Once sealed, nobody can add letters or read them until it opens.',
    );
    return '$_temp0';
  }

  @override
  String get capsuleSealing => 'Sealing the capsule';

  @override
  String capsuleSealedUntil(String delivery) {
    return 'Capsule sealed until $delivery.';
  }

  @override
  String get capsuleSealedWhenChosen =>
      'Capsule sealed. Open it when you choose.';

  @override
  String get capsuleDiscard => 'Discard the capsule';

  @override
  String get capsuleDiscardTitle => 'Discard the capsule?';

  @override
  String get capsuleDiscardContent =>
      'All its letters will be deleted from this device. This can\'t be undone.';

  @override
  String get capsuleOpenContent =>
      'All its letters move to your Inbox. This can\'t be undone.';

  @override
  String get capsuleDeleteTitle => 'Delete this sealed capsule?';

  @override
  String capsuleDeleteContent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Its $count letters will never open.',
      one: 'Its letter will never open.',
    );
    return '$_temp0 This can\'t be undone.';
  }

  @override
  String get capsuleDeleted => 'Capsule deleted.';

  @override
  String get capsuleOpening => 'Opening the capsule…';

  @override
  String get capsuleUnavailable =>
      'This capsule isn\'t available. It may still be sealed, or its letters were deleted.';

  @override
  String capsuleLetterFrom(String sender) {
    return 'From $sender';
  }

  @override
  String get validationCapsuleNameEmpty => 'Give the capsule a name.';

  @override
  String validationCapsuleNameTooLong(int max) {
    return 'Keep the capsule\'s name under $max characters.';
  }

  @override
  String get validationCapsuleEmpty => 'The capsule has no letters yet.';

  @override
  String notificationReadyCapsuleTitle(String name) {
    return 'The capsule “$name” is ready';
  }

  @override
  String get settingsSectionDevelopment => 'Development';

  @override
  String get settingsAddSamples => 'Add sample letters';

  @override
  String get settingsAddSamplesSubtitle => 'One of every kind, to test with';

  @override
  String get settingsDeleteAll => 'Delete all letters';

  @override
  String get settingsDeleteAllSubtitle =>
      'Sealed and opened ones, and capsules';

  @override
  String get deleteAllTitle => 'Delete all letters?';

  @override
  String get deleteAllContent =>
      'Every letter on this device will be deleted for good, sealed or opened. This can\'t be undone. If you chose a backup folder, the next automatic backup will hold no letters either.';

  @override
  String deleteAllDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count letters deleted',
      one: '1 letter deleted',
      zero: 'No letters to delete',
    );
    return '$_temp0';
  }
}
