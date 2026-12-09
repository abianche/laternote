import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../l10n/app_localizations.dart';
import 'app_error.dart';
import 'limits.dart';

/// Localized message to show for a failed [AsyncValue], or null.
String? errorMessage(BuildContext context, AsyncValue<Object?> value) =>
    switch (value) {
      AsyncError(:final error) => appErrorText(
        AppLocalizations.of(context),
        error is AppError ? error : const UnexpectedError(),
      ),
      _ => null,
    };

/// Localized text for [error].
String appErrorText(AppLocalizations l10n, AppError error) => switch (error) {
  ValidationError(:final problem) => validationText(l10n, problem),
  InvalidFileError() => l10n.errorInvalidFile,
  ImageError() => l10n.errorImage,
  MicrophoneDeniedError() => l10n.errorMicrophoneDenied,
  RecordingError() => l10n.errorRecording,
  PlaybackError() => l10n.errorPlayback,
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
      ValidationProblem.deliveryMissing => l10n.validationDeliveryMissing,
      ValidationProblem.deliveryInPast => l10n.validationDeliveryInPast,
      ValidationProblem.alreadyOpening => l10n.validationAlreadyOpening,
    };
