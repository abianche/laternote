import 'package:flutter/foundation.dart';

import 'capsule.dart';

/// A ready letter as the inbox lists it. Until it has been opened nothing of
/// its content is known; from then on, its place, its first line and whether
/// it has an image or a voice message.
class InboxItem {
  const InboxItem({
    required this.id,
    required this.createdAt,
    required this.scheduledFor,
    required this.openedAt,
    this.place,
    this.firstLine,
    this.hasImage = false,
    this.hasAudio = false,
    this.sender,
    this.openWhen,
    this.capsule,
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

  /// The start of its first line with text; always null while it's new.
  final String? firstLine;

  /// Whether it has an image; always false while it's new.
  final bool hasImage;

  /// Whether it has a voice message; always false while it's new.
  final bool hasAudio;

  /// Who gave it, for a letter received from someone else; null for the
  /// user's own.
  final String? sender;

  /// The "open when…" note of a letter the owner chose to open; null for one
  /// that opened at a set time.
  final String? openWhen;

  /// The capsule it was sealed in; null for a letter of its own.
  final Capsule? capsule;

  bool get isNew => openedAt == null;

  @override
  bool operator ==(Object other) =>
      other is InboxItem &&
      other.id == id &&
      other.createdAt == createdAt &&
      other.scheduledFor == scheduledFor &&
      other.openedAt == openedAt &&
      other.place == place &&
      other.firstLine == firstLine &&
      other.hasImage == hasImage &&
      other.hasAudio == hasAudio &&
      other.sender == sender &&
      other.openWhen == openWhen &&
      other.capsule == capsule;

  @override
  int get hashCode => Object.hash(
    id,
    createdAt,
    scheduledFor,
    openedAt,
    place,
    firstLine,
    hasImage,
    hasAudio,
    sender,
    openWhen,
    capsule,
  );
}

/// A reply to the user's past self, and when it was saved, in device-local
/// time.
typedef LetterReply = ({String text, DateTime at});

/// A ready letter with its content.
class AvailableMessage {
  const AvailableMessage({
    required this.id,
    required this.body,
    required this.scheduledFor,
    this.openWhen,
    required this.timezone,
    required this.createdAt,
    required this.openedAt,
    this.image,
    this.place,
    this.audio,
    this.sender,
    this.capsule,
    this.reply,
  });

  final String id;
  final String body;

  /// When it became ready to open, in device-local time.
  final DateTime scheduledFor;

  /// When to open it, in the writer's words, for a letter sealed to open
  /// when the user chose; [scheduledFor] is then when they did.
  final String? openWhen;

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

  /// Who gave it, for a letter received from someone else; null for the
  /// user's own.
  final String? sender;

  /// The capsule it was sealed in; null for a letter of its own.
  final Capsule? capsule;

  /// What the user wrote back after reading it; null when they haven't.
  final LetterReply? reply;

  @override
  bool operator ==(Object other) =>
      other is AvailableMessage &&
      other.id == id &&
      other.body == body &&
      other.scheduledFor == scheduledFor &&
      other.openWhen == openWhen &&
      other.timezone == timezone &&
      other.createdAt == createdAt &&
      other.openedAt == openedAt &&
      listEquals(other.image, image) &&
      other.place == place &&
      listEquals(other.audio, audio) &&
      other.sender == sender &&
      other.capsule == capsule &&
      other.reply == reply;

  @override
  int get hashCode => Object.hash(
    id,
    body,
    scheduledFor,
    openWhen,
    timezone,
    createdAt,
    openedAt,
    image?.length,
    place,
    audio?.length,
    sender,
    capsule,
    reply,
  );
}
