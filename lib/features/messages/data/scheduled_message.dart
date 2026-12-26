import 'capsule.dart';

/// A sealed message as the upcoming list sees it. Deliberately has no body:
/// content is never read before it is ready.
class ScheduledMessage {
  const ScheduledMessage({
    required this.id,
    required this.scheduledFor,
    this.openWhen,
    required this.timezone,
    required this.createdAt,
    this.sender,
    this.capsule,
  });

  final String id;

  /// Delivery instant, in device-local time; null for a letter that opens
  /// when the user chooses.
  final DateTime? scheduledFor;

  /// When to open it, in the writer's words, for a letter that opens when
  /// the user chooses; null for one with a date.
  final String? openWhen;

  /// Opens when the user chooses rather than at a time.
  bool get opensWhenChosen => scheduledFor == null;

  /// IANA zone chosen when composing, for display.
  final String timezone;

  /// When it was sealed, in device-local time.
  final DateTime createdAt;

  /// Who gave it, for a letter received from someone else; null for the
  /// user's own.
  final String? sender;

  /// The capsule it was sealed in; null for a letter of its own.
  final Capsule? capsule;

  bool get isReceived => sender != null;

  /// Past its time while the list still shows it; it moves to the inbox on
  /// the next refresh.
  bool isOpeningSoon(DateTime now) =>
      scheduledFor != null && !scheduledFor!.isAfter(now);

  @override
  bool operator ==(Object other) =>
      other is ScheduledMessage &&
      other.id == id &&
      other.scheduledFor == scheduledFor &&
      other.openWhen == openWhen &&
      other.timezone == timezone &&
      other.createdAt == createdAt &&
      other.sender == sender &&
      other.capsule == capsule;

  @override
  int get hashCode => Object.hash(
    id,
    scheduledFor,
    openWhen,
    timezone,
    createdAt,
    sender,
    capsule,
  );
}
