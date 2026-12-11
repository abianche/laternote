import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/error_message.dart';
import '../../../l10n/app_localizations.dart';
import '../application/receive_letter.dart';
import 'delivery_format.dart';

/// What to tell the user about a received letter file, or null when there
/// is nothing to say (no file, or the pick was cancelled).
String? receivedLetterText(
  BuildContext context,
  AsyncValue<LetterReceived?> value,
) {
  final l10n = AppLocalizations.of(context);
  return switch (value) {
    AsyncData(value: LetterReceived(added: false)) => l10n.receiveAlreadyHave,
    AsyncData(value: LetterReceived(:final sender, ready: true)) =>
      l10n.receiveAddedReady(sender),
    AsyncData(value: LetterReceived(:final sender, scheduledFor: null)) =>
      l10n.receiveAddedWhenChosen(sender),
    AsyncData(value: LetterReceived(:final sender, :final scheduledFor?)) =>
      l10n.receiveAdded(sender, formatDelivery(context, scheduledFor, null)),
    AsyncData() || AsyncLoading() => null,
    AsyncError() => errorMessage(context, value),
  };
}
