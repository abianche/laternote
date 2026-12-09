import 'package:flutter/foundation.dart';

/// A ready letter as the inbox lists it. Like `ScheduledMessage` it has no
/// body: content is read only when the letter is opened.
class InboxItem {
  const InboxItem({
    required this.id,
    required this.createdAt,
    required this.scheduledFor,
    required this.openedAt,
    this.place,
  });

  final String id;

  /// When it was sealed, in device-local time.
  final DateTime createdAt;

  /// When it became ready to open, in device-local time.
  final DateTime scheduledFor;

  /// First time the owner opened it; null while it's new.
  final DateTime? openedAt;

  /// Where it was written; always null while it's new, so a letter's place
  /// is never known before it is read.
  final String? place;

  bool get isNew => openedAt == null;

  @override
  bool operator ==(Object other) =>
      other is InboxItem &&
      other.id == id &&
      other.createdAt == createdAt &&
      other.scheduledFor == scheduledFor &&
      other.openedAt == openedAt &&
      other.place == place;

  @override
  int get hashCode => Object.hash(id, createdAt, scheduledFor, openedAt, place);
}

/// A ready letter with its content.
class AvailableMessage {
  const AvailableMessage({
    required this.id,
    required this.body,
    required this.scheduledFor,
    required this.timezone,
    required this.createdAt,
    required this.openedAt,
    this.image,
    this.place,
    this.audio,
  });

  final String id;
  final String body;

  /// When it became ready to open, in device-local time.
  final DateTime scheduledFor;

  /// IANA zone chosen when composing.
  final String timezone;

  /// When it was sealed, in device-local time.
  final DateTime createdAt;

  /// First time it was opened; null on the first open.
  final DateTime? openedAt;

  /// The attached image, encoded; null when there is none.
  final Uint8List? image;

  /// Where it was written, in the writer's words; null when not given.
  final String? place;

  /// The voice message, as m4a; null when there is none.
  final Uint8List? audio;

  @override
  bool operator ==(Object other) =>
      other is AvailableMessage &&
      other.id == id &&
      other.body == body &&
      other.scheduledFor == scheduledFor &&
      other.timezone == timezone &&
      other.createdAt == createdAt &&
      other.openedAt == openedAt &&
      listEquals(other.image, image) &&
      other.place == place &&
      listEquals(other.audio, audio);

  @override
  int get hashCode => Object.hash(
    id,
    body,
    scheduledFor,
    timezone,
    createdAt,
    openedAt,
    image?.length,
    place,
    audio?.length,
  );
}
