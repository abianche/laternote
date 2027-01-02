import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_it.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('it'),
  ];

  /// No description provided for @errorUnexpected.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorUnexpected;

  /// No description provided for @errorInvalidFile.
  ///
  /// In en, this message translates to:
  /// **'This file isn\'t a Laternote export or is damaged. Nothing was imported.'**
  String get errorInvalidFile;

  /// No description provided for @errorLinkOpen.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the link.'**
  String get errorLinkOpen;

  /// No description provided for @errorImage.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t use this image. Try another one.'**
  String get errorImage;

  /// No description provided for @errorMicrophoneDenied.
  ///
  /// In en, this message translates to:
  /// **'To record a voice message, allow the microphone for Laternote in your device\'s settings.'**
  String get errorMicrophoneDenied;

  /// No description provided for @errorRecording.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t record the voice message. Please try again.'**
  String get errorRecording;

  /// No description provided for @errorPlayback.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t play the voice message.'**
  String get errorPlayback;

  /// No description provided for @errorBackupFolderMissing.
  ///
  /// In en, this message translates to:
  /// **'The backup folder can\'t be found. Choose it again.'**
  String get errorBackupFolderMissing;

  /// No description provided for @errorBackupPermissionLost.
  ///
  /// In en, this message translates to:
  /// **'Laternote can no longer write to the backup folder. Choose it again.'**
  String get errorBackupPermissionLost;

  /// No description provided for @errorBackupNoSpace.
  ///
  /// In en, this message translates to:
  /// **'There isn\'t enough space for the backup. The previous backup is unchanged.'**
  String get errorBackupNoSpace;

  /// No description provided for @errorBackupUnsupportedFolder.
  ///
  /// In en, this message translates to:
  /// **'This folder can\'t hold backups. Choose another one.'**
  String get errorBackupUnsupportedFolder;

  /// No description provided for @errorBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t write the backup. The previous backup is unchanged.'**
  String get errorBackupFailed;

  /// No description provided for @validationBodyEmpty.
  ///
  /// In en, this message translates to:
  /// **'Write something to your future self.'**
  String get validationBodyEmpty;

  /// No description provided for @validationBodyTooLong.
  ///
  /// In en, this message translates to:
  /// **'Keep it under {max} characters.'**
  String validationBodyTooLong(int max);

  /// No description provided for @validationPlaceTooLong.
  ///
  /// In en, this message translates to:
  /// **'Keep the place under {max} characters.'**
  String validationPlaceTooLong(int max);

  /// No description provided for @validationOpenWhenEmpty.
  ///
  /// In en, this message translates to:
  /// **'Write when to open it.'**
  String get validationOpenWhenEmpty;

  /// No description provided for @validationOpenWhenTooLong.
  ///
  /// In en, this message translates to:
  /// **'Keep it under {max} characters.'**
  String validationOpenWhenTooLong(int max);

  /// No description provided for @validationDeliveryMissing.
  ///
  /// In en, this message translates to:
  /// **'Pick a delivery date and time.'**
  String get validationDeliveryMissing;

  /// No description provided for @validationDeliveryInPast.
  ///
  /// In en, this message translates to:
  /// **'Pick a time in the future.'**
  String get validationDeliveryInPast;

  /// No description provided for @validationAlreadyOpening.
  ///
  /// In en, this message translates to:
  /// **'This message is already opening, so it can\'t be deleted.'**
  String get validationAlreadyOpening;

  /// No description provided for @validationNotOpenedYet.
  ///
  /// In en, this message translates to:
  /// **'Read this letter once before deleting it.'**
  String get validationNotOpenedYet;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @homeSettingsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get homeSettingsTooltip;

  /// No description provided for @homeInboxTab.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get homeInboxTab;

  /// No description provided for @homeSealedTab.
  ///
  /// In en, this message translates to:
  /// **'Sealed'**
  String get homeSealedTab;

  /// No description provided for @quickActionSealLetter.
  ///
  /// In en, this message translates to:
  /// **'Seal a letter'**
  String get quickActionSealLetter;

  /// No description provided for @quickActionSealedLetters.
  ///
  /// In en, this message translates to:
  /// **'Sealed letters'**
  String get quickActionSealedLetters;

  /// No description provided for @homeNewMessage.
  ///
  /// In en, this message translates to:
  /// **'New message'**
  String get homeNewMessage;

  /// No description provided for @homeStartHere.
  ///
  /// In en, this message translates to:
  /// **'Start here'**
  String get homeStartHere;

  /// On the Inbox pocket: how many letters are new.
  ///
  /// In en, this message translates to:
  /// **'{count} new'**
  String homeNewCount(int count);

  /// On the Sealed pocket: how many letters are sealed.
  ///
  /// In en, this message translates to:
  /// **'{count} waiting'**
  String homeSealedCount(int count);

  /// No description provided for @inboxLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your inbox…'**
  String get inboxLoading;

  /// No description provided for @inboxEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing has opened yet. Your messages arrive here when their time comes.'**
  String get inboxEmpty;

  /// No description provided for @inboxNewHeader.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get inboxNewHeader;

  /// No description provided for @inboxForYou.
  ///
  /// In en, this message translates to:
  /// **'A letter for you'**
  String get inboxForYou;

  /// No description provided for @inboxTapToOpen.
  ///
  /// In en, this message translates to:
  /// **'Tap the envelope to open it'**
  String get inboxTapToOpen;

  /// No description provided for @inboxReadHeader.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get inboxReadHeader;

  /// No description provided for @inboxArrived.
  ///
  /// In en, this message translates to:
  /// **'Arrived {date}'**
  String inboxArrived(String date);

  /// No description provided for @inboxOpened.
  ///
  /// In en, this message translates to:
  /// **'Opened {date}'**
  String inboxOpened(String date);

  /// No description provided for @inboxWrittenOn.
  ///
  /// In en, this message translates to:
  /// **'Written on {date}'**
  String inboxWrittenOn(String date);

  /// No description provided for @inboxGroupCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 letter} other{{count} letters}}'**
  String inboxGroupCount(int count);

  /// No description provided for @inboxNoPlace.
  ///
  /// In en, this message translates to:
  /// **'No place'**
  String get inboxNoPlace;

  /// Screen reader name of the menu that chooses how read letters are grouped; the current choice is read after it.
  ///
  /// In en, this message translates to:
  /// **'Group read letters'**
  String get inboxGroupingLabel;

  /// No description provided for @inboxGroupingYearWritten.
  ///
  /// In en, this message translates to:
  /// **'By year written'**
  String get inboxGroupingYearWritten;

  /// No description provided for @inboxGroupingYearOpened.
  ///
  /// In en, this message translates to:
  /// **'By year opened'**
  String get inboxGroupingYearOpened;

  /// No description provided for @inboxGroupingPlace.
  ///
  /// In en, this message translates to:
  /// **'By place'**
  String get inboxGroupingPlace;

  /// No description provided for @inboxWithPhoto.
  ///
  /// In en, this message translates to:
  /// **'with a photo'**
  String get inboxWithPhoto;

  /// No description provided for @inboxWithVoice.
  ///
  /// In en, this message translates to:
  /// **'with a voice message'**
  String get inboxWithVoice;

  /// No description provided for @inboxCapsule.
  ///
  /// In en, this message translates to:
  /// **'Capsule'**
  String get inboxCapsule;

  /// No description provided for @inboxReadAgain.
  ///
  /// In en, this message translates to:
  /// **'Read again'**
  String get inboxReadAgain;

  /// No description provided for @sealedLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your sealed messages… You can start a new one meanwhile.'**
  String get sealedLoading;

  /// No description provided for @sealedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing sealed yet. Tap the page below to write to your future self.'**
  String get sealedEmpty;

  /// No description provided for @sealedOpeningSoon.
  ///
  /// In en, this message translates to:
  /// **'Opening soon'**
  String get sealedOpeningSoon;

  /// No description provided for @sealedNext.
  ///
  /// In en, this message translates to:
  /// **'Next to open'**
  String get sealedNext;

  /// No description provided for @sealedToday.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get sealedToday;

  /// No description provided for @sealedWhenever.
  ///
  /// In en, this message translates to:
  /// **'Open whenever you like'**
  String get sealedWhenever;

  /// No description provided for @sealedOpens.
  ///
  /// In en, this message translates to:
  /// **'Opens'**
  String get sealedOpens;

  /// No description provided for @sealedOpensAt.
  ///
  /// In en, this message translates to:
  /// **'at {time}'**
  String sealedOpensAt(String time);

  /// No description provided for @sealedOpensWhenChosen.
  ///
  /// In en, this message translates to:
  /// **'when you choose'**
  String get sealedOpensWhenChosen;

  /// No description provided for @sealedOpenContent.
  ///
  /// In en, this message translates to:
  /// **'It moves to your Inbox. This can\'t be undone.'**
  String get sealedOpenContent;

  /// No description provided for @sealedOpenNow.
  ///
  /// In en, this message translates to:
  /// **'Open now'**
  String get sealedOpenNow;

  /// Read by screen readers for the place a letter was written, which is shown on its own.
  ///
  /// In en, this message translates to:
  /// **'Written from {place}'**
  String messagePlace(String place);

  /// No description provided for @sealedOn.
  ///
  /// In en, this message translates to:
  /// **'Sealed on'**
  String get sealedOn;

  /// No description provided for @sealedWrittenBy.
  ///
  /// In en, this message translates to:
  /// **'Written by'**
  String get sealedWrittenBy;

  /// No description provided for @sealedWrittenOn.
  ///
  /// In en, this message translates to:
  /// **'Written on'**
  String get sealedWrittenOn;

  /// No description provided for @sealedDateRange.
  ///
  /// In en, this message translates to:
  /// **'{first} – {last}'**
  String sealedDateRange(String first, String last);

  /// No description provided for @sealedCountdown.
  ///
  /// In en, this message translates to:
  /// **'in {duration}'**
  String sealedCountdown(String duration);

  /// No description provided for @countdownYears.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 year} other{{count} years}}'**
  String countdownYears(int count);

  /// No description provided for @countdownMonths.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 month} other{{count} months}}'**
  String countdownMonths(int count);

  /// No description provided for @countdownDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String countdownDays(int count);

  /// No description provided for @countdownHours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour} other{{count} hours}}'**
  String countdownHours(int count);

  /// No description provided for @countdownMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute} other{{count} minutes}}'**
  String countdownMinutes(int count);

  /// No description provided for @countdownUnderMinute.
  ///
  /// In en, this message translates to:
  /// **'less than a minute'**
  String get countdownUnderMinute;

  /// No description provided for @sealedDeleted.
  ///
  /// In en, this message translates to:
  /// **'Message deleted.'**
  String get sealedDeleted;

  /// No description provided for @sealedDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this sealed message?'**
  String get sealedDeleteTitle;

  /// No description provided for @sealedDeleteContent.
  ///
  /// In en, this message translates to:
  /// **'It will never open. This can\'t be undone.'**
  String get sealedDeleteContent;

  /// No description provided for @messageTitle.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get messageTitle;

  /// No description provided for @messageOpeningEnvelope.
  ///
  /// In en, this message translates to:
  /// **'Opening the envelope. Tap to skip.'**
  String get messageOpeningEnvelope;

  /// No description provided for @letterImageLabel.
  ///
  /// In en, this message translates to:
  /// **'Image attached to the letter'**
  String get letterImageLabel;

  /// No description provided for @messageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This message isn\'t available. It may not have opened yet, or it was deleted.'**
  String get messageUnavailable;

  /// No description provided for @messageOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening your message…'**
  String get messageOpening;

  /// No description provided for @messageDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this letter?'**
  String get messageDeleteTitle;

  /// No description provided for @messageDeleteContent.
  ///
  /// In en, this message translates to:
  /// **'It will be deleted from this device for good, with everything attached to it. This can\'t be undone. Copies in files you exported or in device backups stay as they are.'**
  String get messageDeleteContent;

  /// No description provided for @replyAction.
  ///
  /// In en, this message translates to:
  /// **'Reply to your past self'**
  String get replyAction;

  /// No description provided for @replyHint.
  ///
  /// In en, this message translates to:
  /// **'Dear past me,'**
  String get replyHint;

  /// No description provided for @replyFinalNote.
  ///
  /// In en, this message translates to:
  /// **'Once saved, your reply can\'t be edited, only deleted.'**
  String get replyFinalNote;

  /// No description provided for @replySave.
  ///
  /// In en, this message translates to:
  /// **'Save reply'**
  String get replySave;

  /// How long after writing the letter the reply came, e.g. 'Replied 2 years, 3 months later'.
  ///
  /// In en, this message translates to:
  /// **'Replied {duration} later'**
  String replyLater(String duration);

  /// No description provided for @replyWrittenOn.
  ///
  /// In en, this message translates to:
  /// **'Written on {date}'**
  String replyWrittenOn(String date);

  /// No description provided for @replyDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete reply'**
  String get replyDelete;

  /// No description provided for @replyDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this reply?'**
  String get replyDeleteTitle;

  /// No description provided for @replyDeleteContent.
  ///
  /// In en, this message translates to:
  /// **'The letter stays. This can\'t be undone.'**
  String get replyDeleteContent;

  /// No description provided for @replyDeleted.
  ///
  /// In en, this message translates to:
  /// **'Reply deleted.'**
  String get replyDeleted;

  /// No description provided for @replyDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard your reply?'**
  String get replyDiscardTitle;

  /// No description provided for @replyDiscardContent.
  ///
  /// In en, this message translates to:
  /// **'It hasn\'t been saved.'**
  String get replyDiscardContent;

  /// No description provided for @messageDeleted.
  ///
  /// In en, this message translates to:
  /// **'Letter deleted.'**
  String get messageDeleted;

  /// No description provided for @messageWrittenOn.
  ///
  /// In en, this message translates to:
  /// **'Written on {date}'**
  String messageWrittenOn(String date);

  /// No description provided for @messageSetToOpen.
  ///
  /// In en, this message translates to:
  /// **'Set to open {delivery}'**
  String messageSetToOpen(String delivery);

  /// No description provided for @messageOpenedWhenChosen.
  ///
  /// In en, this message translates to:
  /// **'Opened {delivery}'**
  String messageOpenedWhenChosen(String delivery);

  /// Full date and time a message opens, e.g. 'Saturday, December 20, 2027 at 9:00 AM'.
  ///
  /// In en, this message translates to:
  /// **'{date} at {time}'**
  String deliveryDateTime(String date, String time);

  /// No description provided for @composeTitle.
  ///
  /// In en, this message translates to:
  /// **'New message'**
  String get composeTitle;

  /// No description provided for @composeDiscardTooltip.
  ///
  /// In en, this message translates to:
  /// **'Discard draft'**
  String get composeDiscardTooltip;

  /// No description provided for @composeDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard draft?'**
  String get composeDiscardTitle;

  /// No description provided for @composeDiscardContent.
  ///
  /// In en, this message translates to:
  /// **'It will be deleted from this device.'**
  String get composeDiscardContent;

  /// No description provided for @composeKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get composeKeep;

  /// No description provided for @composeDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get composeDiscard;

  /// No description provided for @composeBodyHint.
  ///
  /// In en, this message translates to:
  /// **'Dear future me,'**
  String get composeBodyHint;

  /// No description provided for @composeDeliverOn.
  ///
  /// In en, this message translates to:
  /// **'Deliver on'**
  String get composeDeliverOn;

  /// No description provided for @composeOpensOnDate.
  ///
  /// In en, this message translates to:
  /// **'On a date'**
  String get composeOpensOnDate;

  /// No description provided for @composeOpensWhenChosen.
  ///
  /// In en, this message translates to:
  /// **'When I choose'**
  String get composeOpensWhenChosen;

  /// No description provided for @composeOpenWhenHint.
  ///
  /// In en, this message translates to:
  /// **'Open when…'**
  String get composeOpenWhenHint;

  /// No description provided for @composePickDateTime.
  ///
  /// In en, this message translates to:
  /// **'Pick a date and time'**
  String get composePickDateTime;

  /// No description provided for @composeSeal.
  ///
  /// In en, this message translates to:
  /// **'Seal…'**
  String get composeSeal;

  /// No description provided for @composePlaceHint.
  ///
  /// In en, this message translates to:
  /// **'Where are you writing from?'**
  String get composePlaceHint;

  /// No description provided for @composeVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get composeVoice;

  /// No description provided for @composePhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get composePhoto;

  /// No description provided for @composePlace.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get composePlace;

  /// No description provided for @composeAddImage.
  ///
  /// In en, this message translates to:
  /// **'Add an image'**
  String get composeAddImage;

  /// No description provided for @composeAddingImage.
  ///
  /// In en, this message translates to:
  /// **'Adding the image…'**
  String get composeAddingImage;

  /// No description provided for @composeAddPlace.
  ///
  /// In en, this message translates to:
  /// **'Add a place'**
  String get composeAddPlace;

  /// No description provided for @composeShowVoice.
  ///
  /// In en, this message translates to:
  /// **'Show the voice message'**
  String get composeShowVoice;

  /// No description provided for @composeShowImage.
  ///
  /// In en, this message translates to:
  /// **'Show the image'**
  String get composeShowImage;

  /// No description provided for @composeShowPlace.
  ///
  /// In en, this message translates to:
  /// **'Show the place'**
  String get composeShowPlace;

  /// Said by screen readers after Voice, Photo or Place once the letter has one.
  ///
  /// In en, this message translates to:
  /// **'in the letter'**
  String get composeInLetter;

  /// No description provided for @composeRemoveImage.
  ///
  /// In en, this message translates to:
  /// **'Remove image'**
  String get composeRemoveImage;

  /// No description provided for @voiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice message'**
  String get voiceTitle;

  /// No description provided for @voicePlay.
  ///
  /// In en, this message translates to:
  /// **'Play voice message'**
  String get voicePlay;

  /// No description provided for @voicePause.
  ///
  /// In en, this message translates to:
  /// **'Pause voice message'**
  String get voicePause;

  /// How far a voice message is and how long it is, e.g. '0:12 / 1:30'.
  ///
  /// In en, this message translates to:
  /// **'{position} / {duration}'**
  String voiceProgress(String position, String duration);

  /// Said by screen readers for the thread that moves back and forward in a voice message.
  ///
  /// In en, this message translates to:
  /// **'Playback position'**
  String get voiceSeek;

  /// Said by screen readers: how far a voice message is and how long it is, e.g. '0:12 of 1:30'.
  ///
  /// In en, this message translates to:
  /// **'{position} of {duration}'**
  String voicePosition(String position, String duration);

  /// No description provided for @voiceRecord.
  ///
  /// In en, this message translates to:
  /// **'Record a voice message'**
  String get voiceRecord;

  /// No description provided for @voiceListening.
  ///
  /// In en, this message translates to:
  /// **'Listening'**
  String get voiceListening;

  /// How much longer a voice message can be, drawn as a ball of yarn that unwinds, e.g. '1:13 of yarn left'.
  ///
  /// In en, this message translates to:
  /// **'{time} of yarn left'**
  String voiceTimeLeft(String time);

  /// For screen readers: how long the recording is so far, e.g. '0:47 recorded'.
  ///
  /// In en, this message translates to:
  /// **'{time} recorded'**
  String voiceTimeUsed(String time);

  /// Button that cuts the yarn: it stops the recording and keeps it.
  ///
  /// In en, this message translates to:
  /// **'Cut'**
  String get voiceCut;

  /// The same button for screen readers; starts with its visible text.
  ///
  /// In en, this message translates to:
  /// **'Cut: stop and keep the recording'**
  String get voiceCutLabel;

  /// No description provided for @voiceRecordAgain.
  ///
  /// In en, this message translates to:
  /// **'Record again'**
  String get voiceRecordAgain;

  /// No description provided for @voiceRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove recording'**
  String get voiceRemove;

  /// No description provided for @microphoneExplainTitle.
  ///
  /// In en, this message translates to:
  /// **'Record your voice'**
  String get microphoneExplainTitle;

  /// No description provided for @microphoneExplainBody.
  ///
  /// In en, this message translates to:
  /// **'Laternote needs the microphone to record a voice message for your letter. It listens only while you record, and the recording stays on this device.'**
  String get microphoneExplainBody;

  /// No description provided for @microphoneExplainContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get microphoneExplainContinue;

  /// No description provided for @microphoneDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'The microphone is off'**
  String get microphoneDeniedTitle;

  /// No description provided for @microphoneOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get microphoneOpenSettings;

  /// No description provided for @composeSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Not saved on this device. Keep the app open or try again.'**
  String get composeSaveFailed;

  /// No description provided for @composeSavedLocally.
  ///
  /// In en, this message translates to:
  /// **'Your draft is saved on this device only.'**
  String get composeSavedLocally;

  /// No description provided for @openingDateTitle.
  ///
  /// In en, this message translates to:
  /// **'When does it open?'**
  String get openingDateTitle;

  /// No description provided for @openingDateTape.
  ///
  /// In en, this message translates to:
  /// **'Tape measure for the opening date'**
  String get openingDateTape;

  /// No description provided for @openingDateTapeHint.
  ///
  /// In en, this message translates to:
  /// **'Pull the tape: each big mark is a month'**
  String get openingDateTapeHint;

  /// No description provided for @openingDateToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get openingDateToday;

  /// No description provided for @openingDateDayBefore.
  ///
  /// In en, this message translates to:
  /// **'−1 day'**
  String get openingDateDayBefore;

  /// No description provided for @openingDateDayAfter.
  ///
  /// In en, this message translates to:
  /// **'+1 day'**
  String get openingDateDayAfter;

  /// No description provided for @openingDateExact.
  ///
  /// In en, this message translates to:
  /// **'Pick the date'**
  String get openingDateExact;

  /// No description provided for @openingDateDay.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get openingDateDay;

  /// No description provided for @openingDateMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get openingDateMorning;

  /// No description provided for @openingDateAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Afternoon'**
  String get openingDateAfternoon;

  /// No description provided for @openingDateEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get openingDateEvening;

  /// No description provided for @openingDateTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get openingDateTime;

  /// No description provided for @openingDateDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get openingDateDone;

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get reviewTitle;

  /// No description provided for @reviewSealing.
  ///
  /// In en, this message translates to:
  /// **'Sealing your message'**
  String get reviewSealing;

  /// No description provided for @sewToSeal.
  ///
  /// In en, this message translates to:
  /// **'Slide the needle to sew it shut'**
  String get sewToSeal;

  /// No description provided for @reviewSealedHint.
  ///
  /// In en, this message translates to:
  /// **'Once sealed, you can\'t read it until it opens.'**
  String get reviewSealedHint;

  /// No description provided for @reviewOpens.
  ///
  /// In en, this message translates to:
  /// **'When does it open?'**
  String get reviewOpens;

  /// No description provided for @reviewLetter.
  ///
  /// In en, this message translates to:
  /// **'Your letter'**
  String get reviewLetter;

  /// No description provided for @reviewSealedWhenChosenHint.
  ///
  /// In en, this message translates to:
  /// **'Once sealed, you can\'t read it until you choose to open it.'**
  String get reviewSealedWhenChosenHint;

  /// No description provided for @reviewSealButton.
  ///
  /// In en, this message translates to:
  /// **'Seal message'**
  String get reviewSealButton;

  /// No description provided for @reviewEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get reviewEdit;

  /// No description provided for @reviewSealedUntil.
  ///
  /// In en, this message translates to:
  /// **'Sealed until {delivery}.'**
  String reviewSealedUntil(String delivery);

  /// No description provided for @reviewSealedWhenChosen.
  ///
  /// In en, this message translates to:
  /// **'Sealed. Open it when you choose.'**
  String get reviewSealedWhenChosen;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsSectionWriting.
  ///
  /// In en, this message translates to:
  /// **'Writing'**
  String get settingsSectionWriting;

  /// No description provided for @settingsSectionAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsSectionAppearance;

  /// No description provided for @settingsSectionLetters.
  ///
  /// In en, this message translates to:
  /// **'Your letters'**
  String get settingsSectionLetters;

  /// No description provided for @settingsSectionAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsSectionAbout;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @appearanceSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get appearanceSystem;

  /// No description provided for @appearanceLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get appearanceLight;

  /// No description provided for @appearanceDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get appearanceDark;

  /// No description provided for @settingsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy & data'**
  String get settingsPrivacy;

  /// No description provided for @settingsTutorial.
  ///
  /// In en, this message translates to:
  /// **'How Laternote works'**
  String get settingsTutorial;

  /// No description provided for @settingsExport.
  ///
  /// In en, this message translates to:
  /// **'Export letters'**
  String get settingsExport;

  /// No description provided for @settingsExportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Save a copy of all your letters as a file'**
  String get settingsExportSubtitle;

  /// No description provided for @settingsImport.
  ///
  /// In en, this message translates to:
  /// **'Import letters'**
  String get settingsImport;

  /// No description provided for @settingsImportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add letters from an exported file'**
  String get settingsImportSubtitle;

  /// No description provided for @settingsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get settingsVersion;

  /// No description provided for @settingsVersionValue.
  ///
  /// In en, this message translates to:
  /// **'{version} ({build})'**
  String settingsVersionValue(String version, String build);

  /// No description provided for @settingsVersionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get settingsVersionUnavailable;

  /// No description provided for @settingsMadeBy.
  ///
  /// In en, this message translates to:
  /// **'Made by Althenos'**
  String get settingsMadeBy;

  /// No description provided for @settingsMadeByHint.
  ///
  /// In en, this message translates to:
  /// **'Opens althenos.com in the browser'**
  String get settingsMadeByHint;

  /// No description provided for @exportWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Export your letters?'**
  String get exportWarningTitle;

  /// No description provided for @exportWarningBody.
  ///
  /// In en, this message translates to:
  /// **'The file isn\'t encrypted. It holds the text of all your letters, including sealed ones, and anyone with the file can read them.'**
  String get exportWarningBody;

  /// No description provided for @exportSave.
  ///
  /// In en, this message translates to:
  /// **'Save to device'**
  String get exportSave;

  /// No description provided for @exportShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get exportShare;

  /// No description provided for @exportSaved.
  ///
  /// In en, this message translates to:
  /// **'Letters saved'**
  String get exportSaved;

  /// No description provided for @settingsBackupFolder.
  ///
  /// In en, this message translates to:
  /// **'Backup folder'**
  String get settingsBackupFolder;

  /// No description provided for @settingsBackupFolderOff.
  ///
  /// In en, this message translates to:
  /// **'Off. Keep a copy of your letters in a folder like iCloud Drive or Google Drive'**
  String get settingsBackupFolderOff;

  /// No description provided for @settingsBackupFolderOn.
  ///
  /// In en, this message translates to:
  /// **'Backing up to {folder}'**
  String settingsBackupFolderOn(String folder);

  /// No description provided for @settingsBackupLast.
  ///
  /// In en, this message translates to:
  /// **'Last backup: {when}'**
  String settingsBackupLast(String when);

  /// No description provided for @settingsBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup to {folder} isn\'t working. {reason}'**
  String settingsBackupFailed(String folder, String reason);

  /// No description provided for @settingsBackUpNow.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get settingsBackUpNow;

  /// No description provided for @settingsBackUpNowSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Replace {file} in {folder} with all your letters'**
  String settingsBackUpNowSubtitle(String file, String folder);

  /// No description provided for @backupWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Back up to a folder?'**
  String get backupWarningTitle;

  /// No description provided for @backupWarningBody.
  ///
  /// In en, this message translates to:
  /// **'The backup file isn\'t encrypted. It holds the text of all your letters, including sealed ones, and anyone who can open the folder can read them. Laternote updates it whenever your letters change.'**
  String get backupWarningBody;

  /// No description provided for @backupChooseFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get backupChooseFolder;

  /// No description provided for @backupFolderBody.
  ///
  /// In en, this message translates to:
  /// **'Laternote replaces {file} in {folder} whenever your letters change. It never goes online: the app that owns the folder, like iCloud Drive, syncs it.'**
  String backupFolderBody(String file, String folder);

  /// No description provided for @backupChangeFolder.
  ///
  /// In en, this message translates to:
  /// **'Change folder'**
  String get backupChangeFolder;

  /// No description provided for @backupChooseAgain.
  ///
  /// In en, this message translates to:
  /// **'Choose folder again'**
  String get backupChooseAgain;

  /// No description provided for @backupTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get backupTurnOff;

  /// No description provided for @backupFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'This folder already has a backup'**
  String get backupFoundTitle;

  /// No description provided for @backupFoundBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The backup in {folder} has 1 letter that isn\'t on this device. Add it here, or replace the backup and lose it.} other{The backup in {folder} has {count} letters that aren\'t on this device. Add them here, or replace the backup and lose them.}}'**
  String backupFoundBody(int count, String folder);

  /// No description provided for @backupFoundUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Laternote can\'t read the backup in {folder}. If you use this folder, it will be replaced.'**
  String backupFoundUnreadable(String folder);

  /// No description provided for @backupFoundAdd.
  ///
  /// In en, this message translates to:
  /// **'Add letters'**
  String get backupFoundAdd;

  /// No description provided for @backupFoundReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace backup'**
  String get backupFoundReplace;

  /// No description provided for @backupFailedNotice.
  ///
  /// In en, this message translates to:
  /// **'Automatic backup failed. {reason}'**
  String backupFailedNotice(String reason);

  /// No description provided for @backupPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep a copy of your letters?'**
  String get backupPromptTitle;

  /// No description provided for @backupPromptBody.
  ///
  /// In en, this message translates to:
  /// **'Your letters are on this device, so losing it could mean losing them. Choose a folder, like one in iCloud Drive or Google Drive, and Laternote keeps a copy there up to date. You can also do this later in Settings.'**
  String get backupPromptBody;

  /// No description provided for @backupPromptBodyAndroid.
  ///
  /// In en, this message translates to:
  /// **'Your letters are only on this device, so if you lose it, you lose them. Choose a folder, like one in Google Drive, and Laternote keeps a copy there up to date. You can also do this later in Settings, or export your letters there.'**
  String get backupPromptBodyAndroid;

  /// No description provided for @backupPromptLater.
  ///
  /// In en, this message translates to:
  /// **'Ask me later'**
  String get backupPromptLater;

  /// No description provided for @backupPromptNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get backupPromptNotNow;

  /// No description provided for @backupDone.
  ///
  /// In en, this message translates to:
  /// **'Letters backed up'**
  String get backupDone;

  /// No description provided for @pdfAction.
  ///
  /// In en, this message translates to:
  /// **'Print or save as PDF'**
  String get pdfAction;

  /// No description provided for @pdfPrint.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get pdfPrint;

  /// No description provided for @pdfPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing the PDF…'**
  String get pdfPreparing;

  /// No description provided for @pdfSaved.
  ///
  /// In en, this message translates to:
  /// **'PDF saved'**
  String get pdfSaved;

  /// No description provided for @importAdded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No new letters in this file} =1{1 letter added} other{{count} letters added}}'**
  String importAdded(int count);

  /// No description provided for @tutorialSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get tutorialSkip;

  /// No description provided for @tutorialBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get tutorialBack;

  /// No description provided for @tutorialNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get tutorialNext;

  /// No description provided for @tutorialFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get tutorialFinish;

  /// No description provided for @tutorialStep.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String tutorialStep(int step, int total);

  /// No description provided for @tutorialWriteTitle.
  ///
  /// In en, this message translates to:
  /// **'Write to your future self'**
  String get tutorialWriteTitle;

  /// No description provided for @tutorialWriteBody.
  ///
  /// In en, this message translates to:
  /// **'Write a message, then choose the day and time it should open, or keep it to open whenever you choose.'**
  String get tutorialWriteBody;

  /// No description provided for @tutorialSealTitle.
  ///
  /// In en, this message translates to:
  /// **'Seal it'**
  String get tutorialSealTitle;

  /// No description provided for @tutorialSealBody.
  ///
  /// In en, this message translates to:
  /// **'Once sealed, you can\'t read or edit a message until it opens. You can only delete it.'**
  String get tutorialSealBody;

  /// No description provided for @tutorialOpenTitle.
  ///
  /// In en, this message translates to:
  /// **'Open it when it\'s ready'**
  String get tutorialOpenTitle;

  /// No description provided for @tutorialOpenBody.
  ///
  /// In en, this message translates to:
  /// **'When its time comes, it arrives in your inbox. Turn on notifications to hear about it.'**
  String get tutorialOpenBody;

  /// No description provided for @tutorialDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'It stays on this device'**
  String get tutorialDeviceTitle;

  /// No description provided for @tutorialDeviceBody.
  ///
  /// In en, this message translates to:
  /// **'There are no accounts or servers. From Settings you can keep a copy of your messages in a backup folder, or export them.'**
  String get tutorialDeviceBody;

  /// No description provided for @privacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy & data'**
  String get privacyTitle;

  /// No description provided for @privacyDraftsTitle.
  ///
  /// In en, this message translates to:
  /// **'Drafts stay on this device'**
  String get privacyDraftsTitle;

  /// No description provided for @privacyDraftsBody.
  ///
  /// In en, this message translates to:
  /// **'While you write, your draft\'s text is saved encrypted on this device only, and an image or voice message you add is kept with it in the app\'s own folder. They are all deleted when you seal or discard the draft, and they are never included in backups. Letters guests write for a capsule are saved the same way until you seal or discard it.'**
  String get privacyDraftsBody;

  /// No description provided for @privacySealedTitle.
  ///
  /// In en, this message translates to:
  /// **'Sealed messages stay on this device'**
  String get privacySealedTitle;

  /// No description provided for @privacySealedBody.
  ///
  /// In en, this message translates to:
  /// **'Laternote has no accounts and no servers. Sealed messages are stored on this device with their opening time and time zone, or their \"open when…\" note, and never leave it except in backups of your iPhone or iPad, a transfer to a new device, the backup folder you choose, exports you make or letters you give to someone as a file or a QR code. A given letter isn\'t encrypted, and anyone its file reaches, or who scans its code, can add it. The camera is used only to scan a letter someone shows you, and nothing it sees is saved.'**
  String get privacySealedBody;

  /// No description provided for @privacyNotificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get privacyNotificationsTitle;

  /// No description provided for @privacyNotificationsBody.
  ///
  /// In en, this message translates to:
  /// **'A notification only says \"A message is ready\", and who it\'s from when someone gave it to you, or the name of the capsule that opened. It never contains what was written, so nothing private shows on your lock screen. Your phone schedules it itself when you seal a message, so nothing is sent anywhere.'**
  String get privacyNotificationsBody;

  /// No description provided for @privacyAppLockTitle.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get privacyAppLockTitle;

  /// No description provided for @privacyAppLockBody.
  ///
  /// In en, this message translates to:
  /// **'You can turn on App lock in Settings. Your device checks your face, fingerprint or passcode itself and only tells Laternote whether it worked; Laternote never sees or stores them. The lock keeps out someone who picks up your phone, but it doesn\'t encrypt the app\'s files.'**
  String get privacyAppLockBody;

  /// No description provided for @privacyTrackingTitle.
  ///
  /// In en, this message translates to:
  /// **'No tracking'**
  String get privacyTrackingTitle;

  /// No description provided for @privacyTrackingBody.
  ///
  /// In en, this message translates to:
  /// **'Laternote has no analytics, ads or crash reporting.'**
  String get privacyTrackingBody;

  /// No description provided for @privacyDeletionTitle.
  ///
  /// In en, this message translates to:
  /// **'Deleting your messages'**
  String get privacyDeletionTitle;

  /// No description provided for @privacyDeletionBody.
  ///
  /// In en, this message translates to:
  /// **'Uninstalling Laternote deletes your messages from this device. On iPhone and iPad, your draft can stay after uninstalling, so discard it first. Copies in your device backups or in files you exported stay until you delete them.'**
  String get privacyDeletionBody;

  /// No description provided for @privacyBackupsTitle.
  ///
  /// In en, this message translates to:
  /// **'Backups'**
  String get privacyBackupsTitle;

  /// No description provided for @privacyBackupsBody.
  ///
  /// In en, this message translates to:
  /// **'On iPhone and iPad, your sealed messages are included in your device\'s backup, so restoring it brings them back. On Android they are never in your phone\'s cloud backup: if you lose the phone, you lose them, unless you chose a backup folder or exported them. On Android 9 or later, a direct transfer to a new phone can bring them along. If you choose a backup folder, all your letters are written there whenever they change, as one file that isn\'t encrypted, and the app that owns the folder, like iCloud Drive or Google Drive, may sync it. The seal follows this device\'s clock: anyone who changes the clock or reads the app\'s files can open a message early.'**
  String get privacyBackupsBody;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @notificationsOn.
  ///
  /// In en, this message translates to:
  /// **'On. You\'ll hear when a message opens.'**
  String get notificationsOn;

  /// No description provided for @notificationsDenied.
  ///
  /// In en, this message translates to:
  /// **'Off. Tap to turn them on in your device settings.'**
  String get notificationsDenied;

  /// No description provided for @notificationsUndecided.
  ///
  /// In en, this message translates to:
  /// **'Off. Tap to turn on.'**
  String get notificationsUndecided;

  /// No description provided for @notificationsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not available on this device.'**
  String get notificationsUnavailable;

  /// No description provided for @notificationsPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Know when it opens'**
  String get notificationsPromptTitle;

  /// No description provided for @notificationsPromptContent.
  ///
  /// In en, this message translates to:
  /// **'We\'ll send a notification when a message is ready to read. It never shows what you wrote.'**
  String get notificationsPromptContent;

  /// No description provided for @notificationsNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notificationsNotNow;

  /// No description provided for @notificationsTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get notificationsTurnOn;

  /// No description provided for @notificationReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'A message is ready'**
  String get notificationReadyTitle;

  /// No description provided for @notificationReadyBody.
  ///
  /// In en, this message translates to:
  /// **'Tap to open it.'**
  String get notificationReadyBody;

  /// No description provided for @notificationChannelName.
  ///
  /// In en, this message translates to:
  /// **'Ready messages'**
  String get notificationChannelName;

  /// No description provided for @errorInvalidLetterFile.
  ///
  /// In en, this message translates to:
  /// **'This isn\'t a Laternote letter, or it\'s damaged. Nothing was added.'**
  String get errorInvalidLetterFile;

  /// No description provided for @errorOwnLetterFile.
  ///
  /// In en, this message translates to:
  /// **'This file comes from Laternote itself, so it wasn\'t added. To give the letter, share it with another app.'**
  String get errorOwnLetterFile;

  /// No description provided for @validationSenderEmpty.
  ///
  /// In en, this message translates to:
  /// **'Write who the letter is from.'**
  String get validationSenderEmpty;

  /// No description provided for @validationSenderTooLong.
  ///
  /// In en, this message translates to:
  /// **'Keep the name under {max} characters.'**
  String validationSenderTooLong(int max);

  /// No description provided for @inboxFrom.
  ///
  /// In en, this message translates to:
  /// **'From {sender}, written on {date}'**
  String inboxFrom(String sender, String date);

  /// No description provided for @messageFrom.
  ///
  /// In en, this message translates to:
  /// **'From {sender}'**
  String messageFrom(String sender);

  /// No description provided for @notificationReadyFromTitle.
  ///
  /// In en, this message translates to:
  /// **'A message from {sender} is ready'**
  String notificationReadyFromTitle(String sender);

  /// No description provided for @sealedGive.
  ///
  /// In en, this message translates to:
  /// **'Give'**
  String get sealedGive;

  /// No description provided for @giveTitle.
  ///
  /// In en, this message translates to:
  /// **'Give this letter to someone'**
  String get giveTitle;

  /// No description provided for @giveBody.
  ///
  /// In en, this message translates to:
  /// **'Share it as a file, or show a QR code if they\'re with you. In their Laternote it stays sealed until its date. Neither is encrypted.'**
  String get giveBody;

  /// No description provided for @giveBodyWhenChosen.
  ///
  /// In en, this message translates to:
  /// **'Share it as a file, or show a QR code if they\'re with you. In their Laternote it stays sealed until they choose to open it. Neither is encrypted.'**
  String get giveBodyWhenChosen;

  /// No description provided for @giveFromLabel.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get giveFromLabel;

  /// No description provided for @giveFromHint.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get giveFromHint;

  /// No description provided for @giveShare.
  ///
  /// In en, this message translates to:
  /// **'Share file'**
  String get giveShare;

  /// No description provided for @giveShowCode.
  ///
  /// In en, this message translates to:
  /// **'Show QR code'**
  String get giveShowCode;

  /// File name of a given letter, without extension. Never the letter's content.
  ///
  /// In en, this message translates to:
  /// **'Letter from {sender}'**
  String giveFileName(String sender);

  /// Sent with the letter file. Never the letter's content or place.
  ///
  /// In en, this message translates to:
  /// **'A letter from {sender}, sealed until {date}. Open it with Laternote:\nApp Store: {appStore}\nGoogle Play: {googlePlay}\nWith the app installed, tap the file, then Share › Laternote.'**
  String giveShareText(
    String sender,
    String date,
    String appStore,
    String googlePlay,
  );

  /// No description provided for @giveShareTextWhenChosen.
  ///
  /// In en, this message translates to:
  /// **'A letter from {sender}, to open when you choose. Open it with Laternote:\nApp Store: {appStore}\nGoogle Play: {googlePlay}\nWith the app installed, tap the file, then Share › Laternote.'**
  String giveShareTextWhenChosen(
    String sender,
    String appStore,
    String googlePlay,
  );

  /// No description provided for @giveKeepTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep your copy?'**
  String get giveKeepTitle;

  /// No description provided for @giveKeepBody.
  ///
  /// In en, this message translates to:
  /// **'Keep it in Sealed to have it open for you too, or remove it from this device. The letter you gave stays as it is.'**
  String get giveKeepBody;

  /// No description provided for @giveKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get giveKeep;

  /// No description provided for @giveRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get giveRemove;

  /// No description provided for @settingsOpenLetter.
  ///
  /// In en, this message translates to:
  /// **'Open a letter file'**
  String get settingsOpenLetter;

  /// No description provided for @settingsOpenLetterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add a letter someone gave you'**
  String get settingsOpenLetterSubtitle;

  /// No description provided for @settingsScanLetter.
  ///
  /// In en, this message translates to:
  /// **'Scan a letter'**
  String get settingsScanLetter;

  /// No description provided for @settingsScanLetterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add a letter shown as a QR code'**
  String get settingsScanLetterSubtitle;

  /// No description provided for @codesTitle.
  ///
  /// In en, this message translates to:
  /// **'Show this letter'**
  String get codesTitle;

  /// No description provided for @codesLabel.
  ///
  /// In en, this message translates to:
  /// **'QR code of your letter'**
  String get codesLabel;

  /// No description provided for @codesBody.
  ///
  /// In en, this message translates to:
  /// **'On their phone, open Laternote, go to Settings, tap Scan a letter and point the camera here.'**
  String get codesBody;

  /// No description provided for @codesMany.
  ///
  /// In en, this message translates to:
  /// **'This letter takes {count} codes, shown one after another. Keep both phones steady until theirs has them all.'**
  String codesMany(int count);

  /// No description provided for @codesDone.
  ///
  /// In en, this message translates to:
  /// **'They have it'**
  String get codesDone;

  /// No description provided for @scanTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan a letter'**
  String get scanTitle;

  /// No description provided for @scanCameraLabel.
  ///
  /// In en, this message translates to:
  /// **'Camera view'**
  String get scanCameraLabel;

  /// No description provided for @scanHint.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the QR code on the other phone.'**
  String get scanHint;

  /// No description provided for @scanProgress.
  ///
  /// In en, this message translates to:
  /// **'{found} of {total} codes read. Keep the camera on them.'**
  String scanProgress(int found, int total);

  /// No description provided for @scanUnknownCode.
  ///
  /// In en, this message translates to:
  /// **'This QR code isn\'t a Laternote letter.'**
  String get scanUnknownCode;

  /// No description provided for @scanOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get scanOpenSettings;

  /// No description provided for @errorCameraDenied.
  ///
  /// In en, this message translates to:
  /// **'To scan a letter, allow the camera for Laternote in your device\'s settings.'**
  String get errorCameraDenied;

  /// No description provided for @errorCamera.
  ///
  /// In en, this message translates to:
  /// **'The camera can\'t be used right now. Try again.'**
  String get errorCamera;

  /// No description provided for @validationReplyEmpty.
  ///
  /// In en, this message translates to:
  /// **'Write something to your past self.'**
  String get validationReplyEmpty;

  /// No description provided for @validationReplyTooLong.
  ///
  /// In en, this message translates to:
  /// **'Keep it under {max} characters.'**
  String validationReplyTooLong(int max);

  /// No description provided for @validationReplyRefused.
  ///
  /// In en, this message translates to:
  /// **'This letter can\'t take a reply now. Copy your text, then close the letter and open it again.'**
  String get validationReplyRefused;

  /// No description provided for @validationAttachmentInCode.
  ///
  /// In en, this message translates to:
  /// **'A QR code can\'t hold an image or voice message, so give this letter as a file.'**
  String get validationAttachmentInCode;

  /// No description provided for @receiveAdded.
  ///
  /// In en, this message translates to:
  /// **'A letter from {sender} arrived. It opens {delivery}.'**
  String receiveAdded(String sender, String delivery);

  /// No description provided for @receiveAddedWhenChosen.
  ///
  /// In en, this message translates to:
  /// **'A letter from {sender} arrived. Open it when you choose.'**
  String receiveAddedWhenChosen(String sender);

  /// No description provided for @receiveAddedReady.
  ///
  /// In en, this message translates to:
  /// **'A letter from {sender} arrived, ready to open.'**
  String receiveAddedReady(String sender);

  /// No description provided for @receiveAlreadyHave.
  ///
  /// In en, this message translates to:
  /// **'You already have this letter.'**
  String get receiveAlreadyHave;

  /// No description provided for @composePromptLabel.
  ///
  /// In en, this message translates to:
  /// **'Need a start?'**
  String get composePromptLabel;

  /// No description provided for @composePromptAnother.
  ///
  /// In en, this message translates to:
  /// **'Another'**
  String get composePromptAnother;

  /// No description provided for @composePromptDismiss.
  ///
  /// In en, this message translates to:
  /// **'Hide the question'**
  String get composePromptDismiss;

  /// Settings switch that asks for the device's own unlock before showing the app
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get settingsAppLock;

  /// No description provided for @settingsAppLockSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Ask for your face, fingerprint or passcode to open Laternote. This hides your letters from someone holding your phone; it doesn\'t encrypt the app\'s files.'**
  String get settingsAppLockSubtitle;

  /// No description provided for @settingsAppLockNeedsDeviceLock.
  ///
  /// In en, this message translates to:
  /// **'To use this, first set a passcode, fingerprint or face unlock in your device\'s settings.'**
  String get settingsAppLockNeedsDeviceLock;

  /// No description provided for @appLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Laternote is locked'**
  String get appLockedTitle;

  /// No description provided for @appLockUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get appLockUnlock;

  /// Shown by the system's unlock prompt
  ///
  /// In en, this message translates to:
  /// **'Unlock to see your letters'**
  String get appLockUnlockReason;

  /// Shown by the system's unlock prompt
  ///
  /// In en, this message translates to:
  /// **'Confirm it\'s you to turn on App lock'**
  String get appLockTurnOnReason;

  /// Shown by the system's unlock prompt
  ///
  /// In en, this message translates to:
  /// **'Confirm it\'s you to turn off App lock'**
  String get appLockTurnOffReason;

  /// No description provided for @appLockRemovedTitle.
  ///
  /// In en, this message translates to:
  /// **'App lock is off'**
  String get appLockRemovedTitle;

  /// No description provided for @appLockRemovedBody.
  ///
  /// In en, this message translates to:
  /// **'Your device no longer has a passcode, fingerprint or face unlock, so Laternote can\'t lock itself. Set one up again to turn App lock back on in Settings.'**
  String get appLockRemovedBody;

  /// No description provided for @appLockContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get appLockContinue;

  /// No description provided for @errorUnlock.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t unlock. Please try again.'**
  String get errorUnlock;

  /// No description provided for @settingsWritingPrompts.
  ///
  /// In en, this message translates to:
  /// **'Writing prompts'**
  String get settingsWritingPrompts;

  /// No description provided for @settingsWritingPromptsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Suggest a question when a letter is empty'**
  String get settingsWritingPromptsSubtitle;

  /// No description provided for @writingPrompt1.
  ///
  /// In en, this message translates to:
  /// **'What made you smile today?'**
  String get writingPrompt1;

  /// No description provided for @writingPrompt2.
  ///
  /// In en, this message translates to:
  /// **'What are you hoping will have changed by the time you read this?'**
  String get writingPrompt2;

  /// No description provided for @writingPrompt3.
  ///
  /// In en, this message translates to:
  /// **'Who are you most grateful for right now, and why?'**
  String get writingPrompt3;

  /// No description provided for @writingPrompt4.
  ///
  /// In en, this message translates to:
  /// **'What is worrying you lately that you\'d like to see from a distance?'**
  String get writingPrompt4;

  /// No description provided for @writingPrompt5.
  ///
  /// In en, this message translates to:
  /// **'Describe an ordinary morning in your life right now.'**
  String get writingPrompt5;

  /// No description provided for @writingPrompt6.
  ///
  /// In en, this message translates to:
  /// **'What song keeps playing in your head these days?'**
  String get writingPrompt6;

  /// No description provided for @writingPrompt7.
  ///
  /// In en, this message translates to:
  /// **'What is something you\'re proud of that nobody else noticed?'**
  String get writingPrompt7;

  /// No description provided for @writingPrompt8.
  ///
  /// In en, this message translates to:
  /// **'What would you like to remember about this year?'**
  String get writingPrompt8;

  /// No description provided for @writingPrompt9.
  ///
  /// In en, this message translates to:
  /// **'What advice would you give yourself on a hard day?'**
  String get writingPrompt9;

  /// No description provided for @writingPrompt10.
  ///
  /// In en, this message translates to:
  /// **'Which small habit do you hope you\'ve kept?'**
  String get writingPrompt10;

  /// No description provided for @writingPrompt11.
  ///
  /// In en, this message translates to:
  /// **'What does home feel like at the moment?'**
  String get writingPrompt11;

  /// No description provided for @writingPrompt12.
  ///
  /// In en, this message translates to:
  /// **'Who did you talk to today, and what did they mean to you?'**
  String get writingPrompt12;

  /// No description provided for @writingPrompt13.
  ///
  /// In en, this message translates to:
  /// **'What are you learning right now?'**
  String get writingPrompt13;

  /// No description provided for @writingPrompt14.
  ///
  /// In en, this message translates to:
  /// **'What is a decision you\'re unsure about?'**
  String get writingPrompt14;

  /// No description provided for @writingPrompt15.
  ///
  /// In en, this message translates to:
  /// **'What made you laugh until it hurt recently?'**
  String get writingPrompt15;

  /// No description provided for @writingPrompt16.
  ///
  /// In en, this message translates to:
  /// **'What do you want to forgive yourself for?'**
  String get writingPrompt16;

  /// No description provided for @writingPrompt17.
  ///
  /// In en, this message translates to:
  /// **'Which place makes you feel most like yourself?'**
  String get writingPrompt17;

  /// No description provided for @writingPrompt18.
  ///
  /// In en, this message translates to:
  /// **'What is a dream you haven\'t told anyone?'**
  String get writingPrompt18;

  /// No description provided for @writingPrompt19.
  ///
  /// In en, this message translates to:
  /// **'What does a perfect weekend look like for you now?'**
  String get writingPrompt19;

  /// No description provided for @writingPrompt20.
  ///
  /// In en, this message translates to:
  /// **'What are you reading, watching or listening to?'**
  String get writingPrompt20;

  /// No description provided for @writingPrompt21.
  ///
  /// In en, this message translates to:
  /// **'What is something kind someone did for you lately?'**
  String get writingPrompt21;

  /// No description provided for @writingPrompt22.
  ///
  /// In en, this message translates to:
  /// **'What would you like to ask your future self?'**
  String get writingPrompt22;

  /// No description provided for @writingPrompt23.
  ///
  /// In en, this message translates to:
  /// **'What do you hope you\'ve stopped worrying about?'**
  String get writingPrompt23;

  /// No description provided for @writingPrompt24.
  ///
  /// In en, this message translates to:
  /// **'Describe the view from where you\'re sitting.'**
  String get writingPrompt24;

  /// No description provided for @writingPrompt25.
  ///
  /// In en, this message translates to:
  /// **'What is a promise you want to keep to yourself?'**
  String get writingPrompt25;

  /// No description provided for @writingPrompt26.
  ///
  /// In en, this message translates to:
  /// **'Which smell or taste reminds you of this season of your life?'**
  String get writingPrompt26;

  /// No description provided for @writingPrompt27.
  ///
  /// In en, this message translates to:
  /// **'What are you looking forward to?'**
  String get writingPrompt27;

  /// No description provided for @writingPrompt28.
  ///
  /// In en, this message translates to:
  /// **'What is something you\'re still figuring out?'**
  String get writingPrompt28;

  /// No description provided for @writingPrompt29.
  ///
  /// In en, this message translates to:
  /// **'Who do you hope is still close to you when you read this?'**
  String get writingPrompt29;

  /// No description provided for @writingPrompt30.
  ///
  /// In en, this message translates to:
  /// **'What would you like your future self to know about today?'**
  String get writingPrompt30;

  /// No description provided for @homeCapsuleTooltip.
  ///
  /// In en, this message translates to:
  /// **'Guest-book capsule'**
  String get homeCapsuleTooltip;

  /// No description provided for @homeCapsuleInProgressTooltip.
  ///
  /// In en, this message translates to:
  /// **'Guest-book capsule, collecting letters'**
  String get homeCapsuleInProgressTooltip;

  /// No description provided for @capsuleTitle.
  ///
  /// In en, this message translates to:
  /// **'Guest-book capsule'**
  String get capsuleTitle;

  /// No description provided for @capsuleIntro.
  ///
  /// In en, this message translates to:
  /// **'Pass this phone around: each guest writes a letter and signs it. You then seal them all together, and they open together.'**
  String get capsuleIntro;

  /// No description provided for @capsuleNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Capsule name'**
  String get capsuleNameLabel;

  /// No description provided for @capsuleNameHint.
  ///
  /// In en, this message translates to:
  /// **'A special day'**
  String get capsuleNameHint;

  /// No description provided for @capsuleStart.
  ///
  /// In en, this message translates to:
  /// **'Start the capsule'**
  String get capsuleStart;

  /// No description provided for @capsuleFirstGuest.
  ///
  /// In en, this message translates to:
  /// **'Hand the phone to the first guest.'**
  String get capsuleFirstGuest;

  /// No description provided for @capsulePass.
  ///
  /// In en, this message translates to:
  /// **'Thank you! Your letter is tucked away. Pass the phone to the next guest.'**
  String get capsulePass;

  /// No description provided for @capsuleLettersSoFar.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No letters yet} =1{1 letter so far} other{{count} letters so far}}'**
  String capsuleLettersSoFar(int count);

  /// No description provided for @capsuleWrite.
  ///
  /// In en, this message translates to:
  /// **'Write a letter'**
  String get capsuleWrite;

  /// No description provided for @capsuleBodyHint.
  ///
  /// In en, this message translates to:
  /// **'Write your letter here'**
  String get capsuleBodyHint;

  /// No description provided for @capsuleBodyEmpty.
  ///
  /// In en, this message translates to:
  /// **'Write something first.'**
  String get capsuleBodyEmpty;

  /// No description provided for @capsuleDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get capsuleDone;

  /// No description provided for @capsuleDropLetterTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this letter?'**
  String get capsuleDropLetterTitle;

  /// No description provided for @capsuleDropLetterContent.
  ///
  /// In en, this message translates to:
  /// **'It won\'t be added to the capsule.'**
  String get capsuleDropLetterContent;

  /// No description provided for @capsuleForOwner.
  ///
  /// In en, this message translates to:
  /// **'End guest mode'**
  String get capsuleForOwner;

  /// No description provided for @capsuleUnlockReason.
  ///
  /// In en, this message translates to:
  /// **'Confirm it\'s you to end guest mode'**
  String get capsuleUnlockReason;

  /// No description provided for @capsuleLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'End guest mode?'**
  String get capsuleLeaveTitle;

  /// No description provided for @capsuleLeaveContent.
  ///
  /// In en, this message translates to:
  /// **'Only for the owner of this phone. You can hand it to guests again until the capsule is sealed.'**
  String get capsuleLeaveContent;

  /// No description provided for @capsuleLeave.
  ///
  /// In en, this message translates to:
  /// **'End guest mode'**
  String get capsuleLeave;

  /// No description provided for @capsuleNotSealedYet.
  ///
  /// In en, this message translates to:
  /// **'Not sealed yet. Until then the letters are saved on this device only and aren\'t in backups.'**
  String get capsuleNotSealedYet;

  /// No description provided for @capsuleHandToGuests.
  ///
  /// In en, this message translates to:
  /// **'Hand the phone to guests'**
  String get capsuleHandToGuests;

  /// No description provided for @capsuleSeal.
  ///
  /// In en, this message translates to:
  /// **'Seal the capsule'**
  String get capsuleSeal;

  /// No description provided for @capsuleSealHint.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Once sealed, nobody can add letters or read them until it opens.} =1{1 letter will be sealed. Nobody can add letters or read them until it opens.} other{{count} letters will be sealed together. Nobody can add letters or read them until it opens.}}'**
  String capsuleSealHint(int count);

  /// No description provided for @capsuleSealing.
  ///
  /// In en, this message translates to:
  /// **'Sealing the capsule'**
  String get capsuleSealing;

  /// No description provided for @capsuleSealedUntil.
  ///
  /// In en, this message translates to:
  /// **'Capsule sealed until {delivery}.'**
  String capsuleSealedUntil(String delivery);

  /// No description provided for @capsuleSealedWhenChosen.
  ///
  /// In en, this message translates to:
  /// **'Capsule sealed. Open it when you choose.'**
  String get capsuleSealedWhenChosen;

  /// No description provided for @capsuleDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard the capsule'**
  String get capsuleDiscard;

  /// No description provided for @capsuleDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard the capsule?'**
  String get capsuleDiscardTitle;

  /// No description provided for @capsuleDiscardContent.
  ///
  /// In en, this message translates to:
  /// **'All its letters will be deleted from this device. This can\'t be undone.'**
  String get capsuleDiscardContent;

  /// No description provided for @capsuleOpenContent.
  ///
  /// In en, this message translates to:
  /// **'All its letters move to your Inbox. This can\'t be undone.'**
  String get capsuleOpenContent;

  /// No description provided for @capsuleDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this sealed capsule?'**
  String get capsuleDeleteTitle;

  /// No description provided for @capsuleDeleteContent.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Its letter will never open.} other{Its {count} letters will never open.}} This can\'t be undone.'**
  String capsuleDeleteContent(int count);

  /// No description provided for @capsuleDeleted.
  ///
  /// In en, this message translates to:
  /// **'Capsule deleted.'**
  String get capsuleDeleted;

  /// No description provided for @capsuleOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening the capsule…'**
  String get capsuleOpening;

  /// No description provided for @capsuleUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This capsule isn\'t available. It may still be sealed, or its letters were deleted.'**
  String get capsuleUnavailable;

  /// No description provided for @capsuleLetterFrom.
  ///
  /// In en, this message translates to:
  /// **'From {sender}'**
  String capsuleLetterFrom(String sender);

  /// No description provided for @validationCapsuleNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Give the capsule a name.'**
  String get validationCapsuleNameEmpty;

  /// No description provided for @validationCapsuleNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Keep the capsule\'s name under {max} characters.'**
  String validationCapsuleNameTooLong(int max);

  /// No description provided for @validationCapsuleEmpty.
  ///
  /// In en, this message translates to:
  /// **'The capsule has no letters yet.'**
  String get validationCapsuleEmpty;

  /// No description provided for @notificationReadyCapsuleTitle.
  ///
  /// In en, this message translates to:
  /// **'The capsule “{name}” is ready'**
  String notificationReadyCapsuleTitle(String name);

  /// Header of the rows that only development builds have
  ///
  /// In en, this message translates to:
  /// **'Development'**
  String get settingsSectionDevelopment;

  /// No description provided for @settingsAddSamples.
  ///
  /// In en, this message translates to:
  /// **'Add sample letters'**
  String get settingsAddSamples;

  /// No description provided for @settingsAddSamplesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'One of every kind, to test with'**
  String get settingsAddSamplesSubtitle;

  /// No description provided for @settingsDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all letters'**
  String get settingsDeleteAll;

  /// No description provided for @settingsDeleteAllSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sealed and opened ones, and capsules'**
  String get settingsDeleteAllSubtitle;

  /// No description provided for @deleteAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete all letters?'**
  String get deleteAllTitle;

  /// No description provided for @deleteAllContent.
  ///
  /// In en, this message translates to:
  /// **'Every letter on this device will be deleted for good, sealed or opened. This can\'t be undone. If you chose a backup folder, the next automatic backup will hold no letters either.'**
  String get deleteAllContent;

  /// No description provided for @deleteAllDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No letters to delete} =1{1 letter deleted} other{{count} letters deleted}}'**
  String deleteAllDone(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'it':
      return AppLocalizationsIt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
