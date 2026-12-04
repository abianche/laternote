import 'dart:typed_data';

import '../../../core/app_error.dart';
import '../../../core/limits.dart';

/// A message being composed. [deliverAt] is a device-local time, null until
/// picked; [image] is the attached image, null when there is none.
class MessageDraft {
  const MessageDraft({this.body = '', this.deliverAt, this.image});

  final String body;
  final DateTime? deliverAt;
  final Uint8List? image;

  MessageDraft copyWith({String? body, DateTime? deliverAt}) => MessageDraft(
    body: body ?? this.body,
    deliverAt: deliverAt ?? this.deliverAt,
    image: image,
  );

  /// This draft with [image] attached, or with none when null.
  MessageDraft withImage(Uint8List? image) =>
      MessageDraft(body: body, deliverAt: deliverAt, image: image);
}

ValidationProblem? validateBody(String? body) {
  final text = body ?? '';
  if (text.trim().isEmpty) return ValidationProblem.bodyEmpty;
  if (text.characters > maxMessageLength) return ValidationProblem.bodyTooLong;
  return null;
}

ValidationProblem? validateDeliverAt(DateTime? deliverAt, DateTime now) {
  if (deliverAt == null) return ValidationProblem.deliveryMissing;
  if (!deliverAt.isAfter(now)) return ValidationProblem.deliveryInPast;
  return null;
}

extension on String {
  /// Length in Unicode code points, matching Postgres `char_length`.
  int get characters => runes.length;
}
