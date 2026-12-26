import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

import '../../../core/app_error.dart';
import '../../../core/clock.dart';
import '../../../core/limits.dart';
import '../../backup/application/automatic_backup.dart';
import '../../notifications/application/ready_notifications.dart';
import '../data/capsule_draft_repository.dart';
import '../data/device_timezone.dart';
import '../data/letter_opening.dart';
import '../data/messages_repository.dart';
import 'give_letter.dart';
import 'message_draft.dart';
import 'upcoming_messages.dart';

part 'guest_capsule.g.dart';

/// Why [name] can't be a capsule's name, or null if it can. Lengths count
/// code points, as the database check does.
ValidationProblem? validateCapsuleName(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return ValidationProblem.capsuleNameEmpty;
  if (trimmed.runes.length > maxCapsuleNameLength) {
    return ValidationProblem.capsuleNameTooLong;
  }
  return null;
}

/// The capsule collecting guests' letters, or null when there is none. Kept
/// on the device until it is sealed or discarded.
@Riverpod(keepAlive: true)
class GuestCapsule extends _$GuestCapsule {
  /// Runs saves one after another, so an older one never lands last.
  Future<void> _queue = Future.value();

  CapsuleDraftRepository get _repository =>
      ref.read(capsuleDraftRepositoryProvider);

  @override
  Future<CapsuleDraft?> build() =>
      ref.watch(capsuleDraftRepositoryProvider).load();

  /// Starts a capsule. Throws an [AppError] if it is invalid or can't be
  /// saved.
  Future<void> start(String name, LetterOpening opening) async {
    final invalid =
        validateCapsuleName(name) ??
        validateOpening(opening, ref.read(clockProvider)());
    if (invalid != null) throw ValidationError(invalid);
    final capsule = (id: const Uuid().v4(), name: name.trim());
    await _enqueue(() => _repository.start(capsule, opening));
    state = AsyncData(CapsuleDraft(capsule: capsule, opening: opening));
  }

  /// Changes when the capsule opens, at once, then saves it. If saving fails
  /// the change stays until the app closes and the [AppError] is thrown.
  Future<void> setOpening({
    DateTime? deliverAt,
    bool? opensWhenChosen,
    String? openWhen,
  }) async {
    final draft = state.value;
    if (draft == null) return;
    final opening = draft.opening.copyWith(
      deliverAt: deliverAt,
      opensWhenChosen: opensWhenChosen,
      openWhen: openWhen,
    );
    state = AsyncData(
      CapsuleDraft(
        capsule: draft.capsule,
        opening: opening,
        letters: draft.letters,
        unfinished: draft.unfinished,
      ),
    );
    await _enqueue(() => _repository.saveDetails(draft.capsule, opening));
  }

  /// Adds a guest's finished letter. Throws an [AppError], and adds nothing,
  /// if it is invalid or can't be saved.
  Future<void> addLetter(String body, String sender) async {
    final invalid = validateBody(body) ?? validateSender(sender);
    if (invalid != null) throw ValidationError(invalid);
    final draft = state.requireValue!;
    final letters = [
      ...draft.letters,
      (
        id: const Uuid().v4(),
        body: body,
        sender: sender.trim(),
        writtenAt: ref.read(clockProvider)(),
      ),
    ];
    await _enqueue(() => _repository.saveLetters(letters));
    await _setLetters(letters);
  }

  /// Keeps the letter a guest is writing, in case the OS closes the app in
  /// the background. Best effort.
  Future<void> keepUnfinished(String body, String sender) =>
      _saveUnfinished((body: body, sender: sender));

  /// Forgets the letter a guest was writing, so the next one doesn't see it.
  Future<void> dropUnfinished() => _setLetters(state.requireValue!.letters);

  /// Deletes the capsule with its letters. Throws an [AppError], and keeps
  /// it, if that fails.
  Future<void> discard() async {
    await _enqueue(_repository.clear);
    state = const AsyncData(null);
  }

  /// Forgets the capsule once its letters are sealed. One that can't be
  /// deleted comes back after a restart, where sealing it again adds
  /// nothing.
  Future<void> sealed() async {
    state = const AsyncData(null);
    try {
      await _enqueue(_repository.clear);
    } on AppError {
      // The letters are sealed whatever happens here.
    }
  }

  /// Shows [letters] with none being written.
  Future<void> _setLetters(List<GuestLetter> letters) async {
    final draft = state.requireValue!;
    state = AsyncData(
      CapsuleDraft(
        capsule: draft.capsule,
        opening: draft.opening,
        letters: letters,
      ),
    );
    await _saveUnfinished(null);
  }

  Future<void> _saveUnfinished(UnfinishedLetter? letter) async {
    try {
      await _enqueue(() => _repository.saveUnfinished(letter));
    } on AppError {
      // Only matters if the OS closes the app now.
    }
  }

  Future<void> _enqueue(Future<void> Function() save) {
    final run = _queue.then((_) => save());
    _queue = run.then((_) {}, onError: (_) {});
    return run;
  }
}

/// Seals the capsule: saves all its letters together, schedules their one
/// notification, backs them up, then forgets the capsule. Holds how it opens
/// once it is sealed.
@riverpod
class SealCapsuleController extends _$SealCapsuleController {
  @override
  FutureOr<LetterOpening?> build() => null;

  Future<void> seal() async {
    // Sealed already or in progress.
    if (state.isLoading || state.value != null) return;
    state = const AsyncLoading();
    final capsule = ref.read(guestCapsuleProvider.notifier);
    final backup = ref.read(automaticBackupProvider.notifier);
    final result = await AsyncValue.guard(() async {
      final draft = ref.read(guestCapsuleProvider).requireValue!;
      final opening = draft.opening;
      // Time has passed since the capsule was started.
      final invalid = draft.letters.isEmpty
          ? ValidationProblem.capsuleEmpty
          : validateOpening(opening, ref.read(clockProvider)());
      if (invalid != null) throw ValidationError(invalid);
      await ref
          .read(messagesRepositoryProvider)
          .sealCapsule(
            capsule: draft.capsule,
            letters: draft.letters,
            scheduledFor: opening.sealedDeliverAt,
            openWhen: opening.sealedOpenWhen,
            timezone: await ref.read(deviceTimezoneProvider.future),
          );
      return opening;
    });
    if (result.hasValue) {
      backup.lettersChanged();
      if (ref.mounted) {
        ref.invalidate(upcomingMessagesProvider);
        unawaited(ref.read(readyNotificationsProvider.notifier).sync());
      }
      await capsule.sealed();
    }
    if (ref.mounted) state = result;
  }
}
