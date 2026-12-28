/// App-level error. Repositories catch storage and plugin errors and
/// rethrow them as one of these. Each case is turned into localized text in
/// the presentation layer.
sealed class AppError implements Exception {
  const AppError();
}

/// Why input or an action was rejected.
enum ValidationProblem {
  bodyEmpty,
  bodyTooLong,
  placeTooLong,
  openWhenEmpty,
  openWhenTooLong,
  senderEmpty,
  senderTooLong,
  deliveryMissing,
  deliveryInPast,
  alreadyOpening,
  notOpenedYet,
  replyEmpty,
  replyTooLong,
  replyRefused,
  attachmentInCode,
  capsuleNameEmpty,
  capsuleNameTooLong,
  capsuleEmpty,
}

final class ValidationError extends AppError {
  const ValidationError(this.problem);

  final ValidationProblem problem;
}

/// A file to import that isn't a valid export; nothing was imported.
final class InvalidFileError extends AppError {
  const InvalidFileError();
}

/// A file to receive that isn't a valid letter file; nothing was added.
final class InvalidLetterFileError extends AppError {
  const InvalidLetterFileError();
}

/// A file to receive that Laternote itself shared; it was refused unread.
final class OwnLetterFileError extends AppError {
  const OwnLetterFileError();
}

/// A picked image that can't be attached: unreadable, or too large even
/// after scaling down.
final class ImageError extends AppError {
  const ImageError();
}

/// The microphone is turned off for the app.
final class MicrophoneDeniedError extends AppError {
  const MicrophoneDeniedError();
}

/// The camera is turned off for the app.
final class CameraDeniedError extends AppError {
  const CameraDeniedError();
}

/// The camera can't be used, e.g. there is none or another app has it.
final class CameraError extends AppError {
  const CameraError();
}

/// A voice message couldn't be recorded.
final class RecordingError extends AppError {
  const RecordingError();
}

/// A voice message couldn't be played.
final class PlaybackError extends AppError {
  const PlaybackError();
}

/// Why a backup, or choosing the backup folder, failed.
enum BackupProblem {
  /// The folder was deleted, moved or can't be found.
  folderMissing,

  /// The app may no longer write to the folder.
  permissionLost,

  /// The device or the folder's storage is full.
  noSpace,

  /// The folder's provider can't create or rename files.
  unsupportedFolder,

  /// Any other failure.
  failed,
}

/// A backup or folder pick failed; an earlier backup file is left as it was.
final class BackupError extends AppError {
  const BackupError(this.problem);

  final BackupProblem problem;
}

/// The device's own unlock failed, other than by being cancelled.
final class UnlockError extends AppError {
  const UnlockError();
}

/// An external link (e.g. a website) could not be opened.
final class LinkOpenError extends AppError {
  const LinkOpenError();
}

/// Anything not covered above.
final class UnexpectedError extends AppError {
  const UnexpectedError();
}
