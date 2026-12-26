import 'dart:typed_data';

import '../../../core/app_error.dart';
import '../../../core/limits.dart';
import '../data/letter_opening.dart';

/// A message being composed. It opens at [deliverAt], a device-local time
/// that is null until picked, or, when [opensWhenChosen], whenever the user
/// chooses, as [openWhen] says; [image] is the attached image and [audio]
/// the voice message, each null when there is none; [place] is where it is
/// written.
class MessageDraft {
  const MessageDraft({
    this.body = '',
    this.deliverAt,
    this.opensWhenChosen = false,
    this.openWhen = '',
    this.image,
    this.place = '',
    this.audio,
  });

  final String body;
  final DateTime? deliverAt;
  final bool opensWhenChosen;

  /// The "open when…" note as typed; see [sealedOpenWhen] for what is sealed.
  /// Kept while the date is chosen instead, in case the user switches back.
  final String openWhen;
  final Uint8List? image;
  final Uint8List? audio;

  /// The place as typed; see [sealedPlace] for what is sealed.
  final String place;

  /// [place] as it is sealed: trimmed, and null when blank.
  String? get sealedPlace => normalizePlace(place);

  LetterOpening get opening => (
    deliverAt: deliverAt,
    opensWhenChosen: opensWhenChosen,
    openWhen: openWhen,
  );

  /// [openWhen] as it is sealed: trimmed, and null when the letter opens at
  /// [deliverAt] instead.
  String? get sealedOpenWhen => opening.sealedOpenWhen;

  /// [deliverAt] as it is sealed: null when the user chooses when it opens.
  DateTime? get sealedDeliverAt => opening.sealedDeliverAt;

  MessageDraft copyWith({
    String? body,
    DateTime? deliverAt,
    bool? opensWhenChosen,
    String? openWhen,
    String? place,
  }) => MessageDraft(
    body: body ?? this.body,
    deliverAt: deliverAt ?? this.deliverAt,
    opensWhenChosen: opensWhenChosen ?? this.opensWhenChosen,
    openWhen: openWhen ?? this.openWhen,
    image: image,
    place: place ?? this.place,
    audio: audio,
  );

  /// This draft with [image] attached, or with none when null.
  MessageDraft withImage(Uint8List? image) => MessageDraft(
    body: body,
    deliverAt: deliverAt,
    opensWhenChosen: opensWhenChosen,
    openWhen: openWhen,
    image: image,
    place: place,
    audio: audio,
  );

  /// This draft with [audio] as its voice message, or with none when null.
  MessageDraft withAudio(Uint8List? audio) => MessageDraft(
    body: body,
    deliverAt: deliverAt,
    opensWhenChosen: opensWhenChosen,
    openWhen: openWhen,
    image: image,
    place: place,
    audio: audio,
  );
}

/// [place] trimmed, or null when nothing is left.
String? normalizePlace(String? place) {
  final trimmed = place?.trim() ?? '';
  return trimmed.isEmpty ? null : trimmed;
}

ValidationProblem? validateBody(String? body) {
  final text = body ?? '';
  if (text.trim().isEmpty) return ValidationProblem.bodyEmpty;
  if (text.characters > maxMessageLength) return ValidationProblem.bodyTooLong;
  return null;
}

ValidationProblem? validatePlace(String? place) {
  final sealed = normalizePlace(place);
  if (sealed != null && sealed.characters > maxPlaceLength) {
    return ValidationProblem.placeTooLong;
  }
  return null;
}

ValidationProblem? validateOpenWhen(String? openWhen) {
  final text = openWhen?.trim() ?? '';
  if (text.isEmpty) return ValidationProblem.openWhenEmpty;
  if (text.characters > maxOpenWhenLength) {
    return ValidationProblem.openWhenTooLong;
  }
  return null;
}

/// Why something can't be sealed to open as [opening] says: it needs a time in the future, or
/// an "open when…" note when the user chooses.
ValidationProblem? validateOpening(LetterOpening opening, DateTime now) =>
    opening.opensWhenChosen
    ? validateOpenWhen(opening.openWhen)
    : validateDeliverAt(opening.deliverAt, now);

ValidationProblem? validateDeliverAt(DateTime? deliverAt, DateTime now) {
  if (deliverAt == null) return ValidationProblem.deliveryMissing;
  if (!deliverAt.isAfter(now)) return ValidationProblem.deliveryInPast;
  return null;
}

extension on String {
  /// Length in Unicode code points, as the database checks count it.
  int get characters => runes.length;
}
