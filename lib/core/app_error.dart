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

/// A picked image that can't be attached: unreadable, or too large even
/// after scaling down.
final class ImageError extends AppError {
  const ImageError();
}

/// The microphone is turned off for the app.
final class MicrophoneDeniedError extends AppError {
  const MicrophoneDeniedError();
}

/// A voice message couldn't be recorded.
final class RecordingError extends AppError {
  const RecordingError();
}

/// A voice message couldn't be played.
final class PlaybackError extends AppError {
  const PlaybackError();
}

/// An external link (e.g. a website) could not be opened.
final class LinkOpenError extends AppError {
  const LinkOpenError();
}

/// Anything not covered above.
final class UnexpectedError extends AppError {
  const UnexpectedError();
}
