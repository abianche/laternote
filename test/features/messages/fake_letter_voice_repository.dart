import 'dart:async';
import 'dart:typed_data';

import 'package:laternote/features/messages/data/letter_voice_repository.dart';

/// [LetterVoiceRepository] with no microphone or speaker: every recording is
/// [recorded]. Starting and stopping one, and opening one to play, throw
/// [recordError] / [stopError] / [playError] when set.
class FakeLetterVoiceRepository implements LetterVoiceRepository {
  @override
  Stream<double> levels = const Stream.empty();

  final recorded = Uint8List.fromList([1, 2, 3]);

  /// Whether the microphone is allowed, and whether the prompt allows it.
  bool allowed = true;
  bool grants = false;
  int prompts = 0;
  int settingsOpened = 0;

  bool recording = false;
  int cancels = 0;
  void Function()? interrupt;
  Object? recordError;
  Object? stopError;

  /// Holds back [startRecording] and [stopRecording] when set.
  Completer<void>? gate;

  Object? playError;
  int opens = 0;
  FakeVoicePlayback? playback;

  /// How long what is opened is.
  Duration duration = const Duration(minutes: 1, seconds: 5);

  @override
  Future<bool> hasPermission() async => allowed;

  @override
  Future<bool> requestPermission() async {
    prompts++;
    return allowed = grants;
  }

  @override
  Future<void> openSettings() async => settingsOpened++;

  @override
  Future<void> startRecording({
    required void Function() onInterrupted,
  }) async {
    await gate?.future;
    if (recordError case final error?) throw error;
    recording = true;
    interrupt = onInterrupted;
  }

  @override
  Future<Uint8List> stopRecording() async {
    await gate?.future;
    recording = false;
    if (stopError case final error?) throw error;
    return recorded;
  }

  @override
  Future<void> cancelRecording() async {
    cancels++;
    recording = false;
  }

  @override
  Future<VoicePlayback> open(Uint8List audio) async {
    opens++;
    if (playError case final error?) throw error;
    return playback = FakeVoicePlayback(audio, duration);
  }
}

class FakeVoicePlayback implements VoicePlayback {
  FakeVoicePlayback(this.audio, this.duration);

  final Uint8List audio;
  final positionEvents = StreamController<Duration>.broadcast();
  final completionEvents = StreamController<void>.broadcast();
  bool playing = false;
  bool closed = false;

  /// Every position asked for, also when it fails with [seekError].
  final seeks = <Duration>[];
  Object? seekError;

  /// Holds back [seek] when set.
  Completer<void>? seekGate;

  @override
  final Duration duration;

  @override
  Stream<Duration> get positions => positionEvents.stream;

  @override
  Stream<void> get completions => completionEvents.stream;

  @override
  Future<void> play() async => playing = true;

  @override
  Future<void> pause() async => playing = false;

  @override
  Future<void> seek(Duration position) async {
    seeks.add(position);
    await seekGate?.future;
    if (seekError case final error?) throw error;
  }

  @override
  Future<void> close() async {
    playing = false;
    closed = true;
    unawaited(positionEvents.close());
    unawaited(completionEvents.close());
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
