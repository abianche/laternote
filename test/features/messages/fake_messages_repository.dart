import 'dart:async';
import 'dart:typed_data';

import 'package:laternote/core/database.dart';

import 'package:laternote/features/messages/data/available_message.dart';
import 'package:laternote/features/messages/data/capsule.dart';
import 'package:laternote/features/messages/data/capsule_draft_repository.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';
import 'package:laternote/features/messages/data/scheduled_message.dart';

/// In-memory [MessagesRepository]: records each call and throws [error]
/// when set. Sealed messages show up in [listUpcoming] alongside [upcoming].
class FakeMessagesRepository implements MessagesRepository {
  Object? error;

  /// When set, dated letters in [upcoming] move to [available], new, once
  /// their time comes, as in the database.
  DateTime Function()? now;

  /// Holds back [listUpcoming] and [listAvailable] when set.
  Completer<void>? listGate;

  /// Completes a pending [createScheduledMessage] when set.
  Completer<void>? sealGate;
  final calls = <({String body, DateTime? scheduledFor, String timezone})>[];

  /// The "open when…" note of each sealed message, in the order of [calls].
  final openWhens = <String?>[];

  /// Letters opened with [openNow].
  final openedNow = <String>[];

  /// The image of each sealed message, in the order of [calls].
  final images = <Uint8List?>[];

  /// The place of each sealed message, in the order of [calls].
  final places = <String?>[];

  /// The voice message of each sealed message, in the order of [calls].
  final audios = <Uint8List?>[];
  final upcoming = <ScheduledMessage>[];
  int listCalls = 0;
  final deleted = <String>[];

  /// Released messages; [listAvailable] returns their metadata.
  final available = <AvailableMessage>[];
  final opened = <String>[];
  int getCalls = 0;

  /// Thrown only by [markOpened] when set.
  Object? markOpenedError;

  /// Completes a pending [deleteScheduledMessage] when set.
  Completer<void>? deleteGate;

  @override
  Future<void> createScheduledMessage({
    required String body,
    required DateTime? scheduledFor,
    String? openWhen,
    required String timezone,
    Uint8List? image,
    String? place,
    Uint8List? audio,
  }) async {
    calls.add((body: body, scheduledFor: scheduledFor, timezone: timezone));
    openWhens.add(openWhen);
    images.add(image);
    places.add(place);
    audios.add(audio);
    await sealGate?.future;
    if (error case final error?) throw error;
    upcoming.add(
      ScheduledMessage(
        id: 'sealed-${calls.length}',
        scheduledFor: scheduledFor,
        openWhen: openWhen,
        timezone: timezone,
        createdAt: DateTime(2030),
      ),
    );
  }

  /// What [exportAll] returns; [importLetters] adds to it.
  final letters = <LetterRow>[];

  @override
  Future<List<LetterRow>> exportAll() async {
    if (error case final error?) throw error;
    return [...letters];
  }

  @override
  Future<Set<String>> letterIds() async {
    if (error case final error?) throw error;
    return {for (final l in letters) l.id};
  }

  @override
  Future<int> importLetters(List<LetterRow> rows) async {
    if (error case final error?) throw error;
    final ids = {for (final l in letters) l.id};
    final added = [
      for (final l in rows)
        if (!ids.contains(l.id)) l,
    ];
    letters.addAll(added);
    return added.length;
  }

  @override
  Future<Set<String>> deleteAll() async {
    final ids = await letterIds();
    letters.clear();
    return ids;
  }

  @override
  Future<LetterRow?> getToGive(String id) async {
    if (error case final error?) throw error;
    return letters
        .where(
          (l) =>
              l.id == id && l.sender == null && upcoming.any((m) => m.id == id),
        )
        .firstOrNull;
  }

  @override
  Future<bool> hasAttachment(String id) async {
    if (error case final error?) throw error;
    return letters.any(
      (l) => l.id == id && (l.image != null || l.audio != null),
    );
  }

  @override
  Future<void> deleteScheduledMessage(String id) async {
    deleted.add(id);
    await deleteGate?.future;
    if (error case final error?) throw error;
    upcoming.removeWhere((m) => m.id == id);
  }

  /// Completes a pending [deleteOpenedMessage] when set.
  Completer<void>? deleteOpenedGate;

  /// Thrown only by [deleteOpenedMessage] when set.
  Object? deleteOpenedError;

  @override
  Future<void> deleteOpenedMessage(String id) async {
    deleted.add(id);
    await deleteOpenedGate?.future;
    if ((deleteOpenedError ?? error) case final error?) throw error;
    available.removeWhere((m) => m.id == id);
  }

  /// Moves an upcoming letter that opens when chosen to [available], new.
  @override
  Future<void> openNow(String id) async {
    openedNow.add(id);
    if (error case final error?) throw error;
    final i = upcoming.indexWhere((m) => m.id == id && m.opensWhenChosen);
    if (i < 0) return;
    _release(upcoming.removeAt(i), DateTime(2030, 1, 2));
  }

  void _releaseReady() {
    final now = this.now?.call();
    if (now == null) return;
    for (final m in [...upcoming.where((m) => m.isOpeningSoon(now))]) {
      upcoming.remove(m);
      _release(m, m.scheduledFor!);
    }
  }

  void _release(ScheduledMessage m, DateTime at) {
    available.add(
      AvailableMessage(
        id: m.id,
        body: 'Body of ${m.id}',
        scheduledFor: at,
        openWhen: m.openWhen,
        timezone: m.timezone,
        createdAt: m.createdAt,
        openedAt: null,
        sender: m.sender,
        capsule: m.capsule,
      ),
    );
  }

  /// Soonest first, then those that open when chosen, as stored.
  @override
  Future<List<ScheduledMessage>> listUpcoming() async {
    listCalls++;
    await listGate?.future;
    _releaseReady();
    if (error case final error?) throw error;
    final dated = upcoming.where((m) => m.scheduledFor != null).toList()
      ..sort((a, b) => a.scheduledFor!.compareTo(b.scheduledFor!));
    return [...dated, ...upcoming.where((m) => m.scheduledFor == null)];
  }

  @override
  Future<List<InboxItem>> listAvailable() async {
    listCalls++;
    await listGate?.future;
    _releaseReady();
    if (error case final error?) throw error;
    return [
      for (final m in available)
        InboxItem(
          id: m.id,
          createdAt: m.createdAt,
          scheduledFor: m.scheduledFor,
          openedAt: m.openedAt,
          place: m.openedAt == null ? null : m.place,
          firstLine: m.openedAt == null ? null : m.body.split('\n').first,
          hasImage: m.openedAt != null && m.image != null,
          hasAudio: m.openedAt != null && m.audio != null,
          sender: m.sender,
          openWhen: m.openWhen,
          capsule: m.capsule,
        ),
    ]..sort((a, b) => b.scheduledFor.compareTo(a.scheduledFor));
  }

  @override
  Future<AvailableMessage?> getAvailable(String id) async {
    getCalls++;
    if (error case final error?) throw error;
    return available.where((m) => m.id == id).firstOrNull;
  }

  @override
  Future<void> markOpened(String id) async {
    opened.add(id);
    if (markOpenedError case final error?) throw error;
    final i = available.indexWhere((m) => m.id == id);
    if (i < 0 || available[i].openedAt != null) return;
    final m = available[i];
    available[i] = AvailableMessage(
      id: m.id,
      body: m.body,
      scheduledFor: m.scheduledFor,
      openWhen: m.openWhen,
      timezone: m.timezone,
      createdAt: m.createdAt,
      openedAt: DateTime(2030, 2),
      image: m.image,
      place: m.place,
      audio: m.audio,
      sender: m.sender,
      capsule: m.capsule,
      reply: m.reply,
    );
  }

  /// Completes a pending [saveReply] when set.
  Completer<void>? saveReplyGate;

  /// Replies passed to [saveReply], also refused ones.
  final replies = <String>[];

  @override
  Future<void> saveReply(String id, String text) async {
    replies.add(text);
    await saveReplyGate?.future;
    if (error case final error?) throw error;
    _setReply(id, (text: text, at: DateTime(2031, 6)));
  }

  @override
  Future<void> deleteReply(String id) async {
    if (error case final error?) throw error;
    _setReply(id, null);
  }

  void _setReply(String id, LetterReply? reply) {
    final i = available.indexWhere((m) => m.id == id);
    final m = available[i];
    available[i] = AvailableMessage(
      id: m.id,
      body: m.body,
      scheduledFor: m.scheduledFor,
      openWhen: m.openWhen,
      timezone: m.timezone,
      createdAt: m.createdAt,
      openedAt: m.openedAt,
      image: m.image,
      place: m.place,
      audio: m.audio,
      sender: m.sender,
      capsule: m.capsule,
      reply: reply,
    );
  }

  /// Completes a pending [sealCapsule] when set.
  Completer<void>? sealCapsuleGate;

  /// Seals nothing if any letter is refused, like the transaction.
  @override
  Future<void> sealCapsule({
    required Capsule capsule,
    required List<GuestLetter> letters,
    required DateTime? scheduledFor,
    String? openWhen,
    required String timezone,
  }) async {
    await sealCapsuleGate?.future;
    if (error case final error?) throw error;
    upcoming.addAll([
      for (final l in letters)
        ScheduledMessage(
          id: l.id,
          scheduledFor: scheduledFor,
          openWhen: openWhen,
          timezone: timezone,
          createdAt: l.writtenAt,
          sender: l.sender,
          capsule: capsule,
        ),
    ]);
  }

  @override
  Future<void> openCapsuleNow(String id) async {
    for (final m in [...upcoming.where((m) => m.capsule?.id == id)]) {
      await openNow(m.id);
    }
  }

  @override
  Future<void> deleteScheduledCapsule(String id) async {
    deleted.add(id);
    if (error case final error?) throw error;
    upcoming.removeWhere((m) => m.capsule?.id == id);
  }

  @override
  Future<int> markCapsuleOpened(String id) async {
    if (markOpenedError case final error?) throw error;
    final fresh = [
      for (final m in available)
        if (m.capsule?.id == id && m.openedAt == null) m.id,
    ];
    for (final id in fresh) {
      await markOpened(id);
    }
    return fresh.length;
  }
}

/// A released message [id] with fixed dates.
AvailableMessage released(
  String id, {
  DateTime? openedAt,
  Uint8List? image,
  String? place,
  Uint8List? audio,
  String? sender,
  Capsule? capsule,
  LetterReply? reply,
}) => AvailableMessage(
  id: id,
  body: 'Body of $id',
  scheduledFor: DateTime(2030, 1, 1, 9),
  timezone: 'Europe/Rome',
  createdAt: DateTime(2029, 6, 1),
  openedAt: openedAt,
  image: image,
  place: place,
  audio: audio,
  sender: sender,
  capsule: capsule,
  reply: reply,
);
