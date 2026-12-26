import 'dart:async';
import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import '../../../core/clock.dart';
import '../../backup/application/automatic_backup.dart';
import '../../notifications/application/ready_notifications.dart';
import '../data/device_timezone.dart';
import '../data/draft_repository.dart';
import '../data/letter_image_repository.dart';
import '../data/messages_repository.dart';
import 'message_draft.dart';
import 'upcoming_messages.dart';

part 'compose_controllers.g.dart';

/// How long body and place edits settle before the draft is saved.
const draftSaveDelay = Duration(milliseconds: 300);

/// Whether part of the draft, its text, image or voice message, failed to
/// save on the device. Cleared once all are saved.
@riverpod
class DraftSaveFailed extends _$DraftSaveFailed {
  @override
  bool build() => false;

  void set(bool failed) => state = failed;
}

/// The unsealed message being composed, shared by the compose and review
/// screens. Restored from and autosaved to the device.
@riverpod
class ComposeDraft extends _$ComposeDraft {
  late DraftRepository _repository;
  MessageDraft _latest = const MessageDraft();
  Timer? _pendingSave;

  /// Whether the last save of the text, place and time, of the image, or
  /// of the voice message, failed. The next save of any retries it.
  bool _textFailed = false;
  bool _imageFailed = false;
  bool _audioFailed = false;

  @override
  Future<MessageDraft> build() async {
    _repository = ref.read(draftRepositoryProvider);
    // Keeps the save status alive for as long as the draft is.
    ref.listen(draftSaveFailedProvider, (_, _) {});
    ref.onDispose(flush);
    final stored = await _repository.load();
    return _latest = MessageDraft(
      body: stored?.body ?? '',
      deliverAt: stored?.deliverAt,
      opensWhenChosen: stored?.opensWhenChosen ?? false,
      openWhen: stored?.openWhen ?? '',
      image: await _repository.loadImage(),
      place: stored?.place ?? '',
      audio: await _repository.loadAudio(),
    );
  }

  void setBody(String body) {
    _set(_latest.copyWith(body: body));
    _pendingSave?.cancel();
    _pendingSave = Timer(draftSaveDelay, _saveText);
  }

  void setPlace(String place) {
    _set(_latest.copyWith(place: place));
    _pendingSave?.cancel();
    _pendingSave = Timer(draftSaveDelay, _saveText);
  }

  void setOpenWhen(String openWhen) {
    _set(_latest.copyWith(openWhen: openWhen));
    _pendingSave?.cancel();
    _pendingSave = Timer(draftSaveDelay, _saveText);
  }

  /// Whether the letter opens when the user chooses rather than at a time.
  void setOpensWhenChosen(bool opensWhenChosen) {
    _set(_latest.copyWith(opensWhenChosen: opensWhenChosen));
    _pendingSave?.cancel();
    _saveText();
  }

  void setDeliverAt(DateTime deliverAt) {
    _set(_latest.copyWith(deliverAt: deliverAt));
    _pendingSave?.cancel();
    _saveText();
  }

  /// Attaches [image] to the draft, or removes it when null, and saves it on
  /// the device straight away.
  Future<void> setImage(Uint8List? image) async {
    _set(_latest.withImage(image));
    await _save(image: true);
  }

  /// Sets the draft's voice message to [audio], or removes it when null, and
  /// saves it on the device straight away.
  Future<void> setAudio(Uint8List? audio) async {
    _set(_latest.withAudio(audio));
    await _save(audio: true);
  }

  /// Saves an edit that is still waiting for [draftSaveDelay], e.g. when the
  /// app goes to the background and may be killed.
  void flush() {
    if (_pendingSave?.isActive ?? false) {
      _pendingSave!.cancel();
      _saveText();
    }
  }

  /// Deletes the draft from the device, after sealing or on discard.
  Future<void> clear() async {
    _pendingSave?.cancel();
    _textFailed = _imageFailed = _audioFailed = false;
    _set(const MessageDraft());
    await _repository.clear();
  }

  void _set(MessageDraft draft) => state = AsyncData(_latest = draft);

  Future<void> _saveText() => _save(text: true);

  /// Saves the [text] (with the place and opening) the [image] or the [audio],
  /// plus whichever failed last time, and records whether anything is still unsaved. A failed
  /// save leaves the in-memory draft editable and sealable; the screen says it
  /// isn't saved and the next edit retries.
  Future<void> _save({
    bool text = false,
    bool image = false,
    bool audio = false,
  }) async {
    if (text || _textFailed) {
      _textFailed = await _fails(
        () => _repository.save((
          body: _latest.body,
          deliverAt: _latest.deliverAt,
          opensWhenChosen: _latest.opensWhenChosen,
          openWhen: _latest.openWhen,
          place: _latest.sealedPlace,
        )),
      );
    }
    if (image || _imageFailed) {
      _imageFailed = await _fails(() => _repository.saveImage(_latest.image));
    }
    if (audio || _audioFailed) {
      _audioFailed = await _fails(() => _repository.saveAudio(_latest.audio));
    }
    if (ref.mounted) {
      ref
          .read(draftSaveFailedProvider.notifier)
          .set(_textFailed || _imageFailed || _audioFailed);
    }
  }

  Future<bool> _fails(Future<void> Function() save) async {
    try {
      await save();
      return false;
    } on Object {
      return true;
    }
  }
}

/// Picks an image from the device's photos and attaches it to the draft.
/// Holds the last pick's failure for the compose screen to report.
@riverpod
class AttachImageController extends _$AttachImageController {
  @override
  FutureOr<void> build() {}

  Future<void> pick() async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    final draft = ref.read(composeDraftProvider.notifier);
    final result = await AsyncValue.guard(() async {
      final image = await ref.read(letterImageRepositoryProvider).pick();
      if (image != null) await draft.setImage(image);
    });
    if (ref.mounted) state = result;
  }
}

/// Seals the draft: saves it as a sealed letter, schedules its notification,
/// backs it up, then deletes the draft. Holds the draft as it was sealed.
@riverpod
class SealMessageController extends _$SealMessageController {
  @override
  FutureOr<MessageDraft?> build() => null;

  Future<void> seal(MessageDraft draft) async {
    // Sealed already or in progress: sealing again would duplicate it.
    if (state.isLoading || state.value != null) return;
    state = const AsyncLoading();
    // Read before any await, so the draft is cleared even if the user leaves
    // the review screen while sealing.
    final localDraft = ref.read(composeDraftProvider.notifier);
    final backup = ref.read(automaticBackupProvider.notifier);
    final result = await AsyncValue.guard(() async {
      // Re-check: time may have passed while the user was reviewing.
      final invalid =
          validateBody(draft.body) ??
          validatePlace(draft.place) ??
          validateOpening(draft.opening, ref.read(clockProvider)());
      if (invalid != null) throw ValidationError(invalid);

      await ref
          .read(messagesRepositoryProvider)
          .createScheduledMessage(
            body: draft.body,
            scheduledFor: draft.sealedDeliverAt,
            openWhen: draft.sealedOpenWhen,
            timezone: await ref.read(deviceTimezoneProvider.future),
            image: draft.image,
            place: draft.sealedPlace,
            audio: draft.audio,
          );
      return draft;
    });
    if (result.hasValue) {
      backup.lettersChanged();
      if (ref.mounted) {
        ref.invalidate(upcomingMessagesProvider);
        unawaited(ref.read(readyNotificationsProvider.notifier).sync());
      }
      // The message is sealed whatever happens here, so a failure must not
      // be reported as a failed seal (the user would seal it twice).
      try {
        await localDraft.clear();
      } on Object {
        // The draft stays on the device; the user can discard it.
      }
    }
    if (ref.mounted) state = result;
  }
}
