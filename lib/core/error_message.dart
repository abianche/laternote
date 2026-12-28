import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../l10n/app_localizations.dart';
import 'app_error.dart';
import 'limits.dart';

/// Localized message to show for a failed [AsyncValue], or null.
String? errorMessage(BuildContext context, AsyncValue<Object?> value) =>
    asyncErrorText(AppLocalizations.of(context), value);

/// Like [errorMessage], for when there is no [BuildContext] to read the
/// localizations from.
String? asyncErrorText(AppLocalizations l10n, AsyncValue<Object?> value) =>
    switch (value) {
      AsyncError(:final error) => appErrorText(
        l10n,
        error is AppError ? error : const UnexpectedError(),
      ),
      _ => null,
    };

/// Localized text for [error].
String appErrorText(AppLocalizations l10n, AppError error) => switch (error) {
  ValidationError(:final problem) => validationText(l10n, problem),
  InvalidFileError() => l10n.errorInvalidFile,
  InvalidLetterFileError() => l10n.errorInvalidLetterFile,
  OwnLetterFileError() => l10n.errorOwnLetterFile,
  ImageError() => l10n.errorImage,
  MicrophoneDeniedError() => l10n.errorMicrophoneDenied,
  CameraDeniedError() => l10n.errorCameraDenied,
  CameraError() => l10n.errorCamera,
  RecordingError() => l10n.errorRecording,
  PlaybackError() => l10n.errorPlayback,
  BackupError(:final problem) => switch (problem) {
    BackupProblem.folderMissing => l10n.errorBackupFolderMissing,
    BackupProblem.permissionLost => l10n.errorBackupPermissionLost,
    BackupProblem.noSpace => l10n.errorBackupNoSpace,
    BackupProblem.unsupportedFolder => l10n.errorBackupUnsupportedFolder,
    BackupProblem.failed => l10n.errorBackupFailed,
  },
  UnlockError() => l10n.errorUnlock,
  LinkOpenError() => l10n.errorLinkOpen,
  UnexpectedError() => l10n.errorUnexpected,
};

/// Localized text for a [ValidationProblem].
String validationText(AppLocalizations l10n, ValidationProblem problem) =>
    switch (problem) {
      ValidationProblem.bodyEmpty => l10n.validationBodyEmpty,
      ValidationProblem.bodyTooLong => l10n.validationBodyTooLong(
        maxMessageLength,
      ),
      ValidationProblem.placeTooLong => l10n.validationPlaceTooLong(
        maxPlaceLength,
      ),
      ValidationProblem.openWhenEmpty => l10n.validationOpenWhenEmpty,
      ValidationProblem.openWhenTooLong => l10n.validationOpenWhenTooLong(
        maxOpenWhenLength,
      ),
      ValidationProblem.senderEmpty => l10n.validationSenderEmpty,
      ValidationProblem.senderTooLong => l10n.validationSenderTooLong(
        maxSenderLength,
      ),
      ValidationProblem.deliveryMissing => l10n.validationDeliveryMissing,
      ValidationProblem.deliveryInPast => l10n.validationDeliveryInPast,
      ValidationProblem.alreadyOpening => l10n.validationAlreadyOpening,
      ValidationProblem.notOpenedYet => l10n.validationNotOpenedYet,
      ValidationProblem.replyEmpty => l10n.validationReplyEmpty,
      ValidationProblem.replyTooLong => l10n.validationReplyTooLong(
        maxReplyLength,
      ),
      ValidationProblem.replyRefused => l10n.validationReplyRefused,
      ValidationProblem.attachmentInCode => l10n.validationAttachmentInCode,
      ValidationProblem.capsuleNameEmpty => l10n.validationCapsuleNameEmpty,
      ValidationProblem.capsuleNameTooLong => l10n.validationCapsuleNameTooLong(
        maxCapsuleNameLength,
      ),
      ValidationProblem.capsuleEmpty => l10n.validationCapsuleEmpty,
    };
