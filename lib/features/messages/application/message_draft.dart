import 'dart:typed_data';

import '../../../core/app_error.dart';
import '../../../core/limits.dart';

/// A message being composed. [deliverAt] is a device-local time, null until
/// picked; [image] is the attached image and [audio] the voice message,
/// each null when there is none; [place] is where it is written.
class MessageDraft {
  const MessageDraft({
    this.body = '',
    this.deliverAt,
    this.image,
    this.place = '',
    this.audio,
  });

  final String body;
  final DateTime? deliverAt;
  final Uint8List? image;
  final Uint8List? audio;

  /// The place as typed; see [sealedPlace] for what is sealed.
  final String place;

  /// [place] as it is sealed: trimmed, and null when blank.
  String? get sealedPlace => normalizePlace(place);

  MessageDraft copyWith({String? body, DateTime? deliverAt, String? place}) =>
      MessageDraft(
        body: body ?? this.body,
        deliverAt: deliverAt ?? this.deliverAt,
        image: image,
        place: place ?? this.place,
        audio: audio,
      );

  /// This draft with [image] attached, or with none when null.
  MessageDraft withImage(Uint8List? image) => MessageDraft(
    body: body,
    deliverAt: deliverAt,
    image: image,
    place: place,
    audio: audio,
  );

  /// This draft with [audio] as its voice message, or with none when null.
  MessageDraft withAudio(Uint8List? audio) => MessageDraft(
    body: body,
    deliverAt: deliverAt,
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

ValidationProblem? validateDeliverAt(DateTime? deliverAt, DateTime now) {
  if (deliverAt == null) return ValidationProblem.deliveryMissing;
  if (!deliverAt.isAfter(now)) return ValidationProblem.deliveryInPast;
  return null;
}

extension on String {
  /// Length in Unicode code points, as the database checks count it.
  int get characters => runes.length;
}
