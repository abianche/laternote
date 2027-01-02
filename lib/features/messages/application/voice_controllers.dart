import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/misc.dart' show KeepAliveLink;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/app_error.dart';
import '../../../core/limits.dart';
import '../data/letter_voice_repository.dart';
import 'compose_controllers.dart';

part 'voice_controllers.g.dart';

enum RecorderPhase {
  idle,

  /// Asking for the microphone, starting, or saving what was recorded.
  busy,
  recording,
}

/// [elapsed] is how long the current recording is; [error] is why the last
/// one failed, until the next one starts.
typedef VoiceRecorderState = ({
  RecorderPhase phase,
  Duration elapsed,
  AppError? error,
});

const _idle = (phase: RecorderPhase.idle, elapsed: Duration.zero, error: null);

/// Records the draft's voice message. A recording replaces the one the draft
/// has only once it ends, and stops by itself after [maxVoiceDuration], when
/// the OS interrupts it, or when the compose screen goes away; what was
/// recorded until then is kept.
@riverpod
class VoiceRecorder extends _$VoiceRecorder {
  static const _tick = Duration(seconds: 1);

  Timer? _ticker;
  KeepAliveLink? _alive;

  /// Changes when a recording is cancelled, so that a start or stop still
  /// under way does nothing more.
  int _take = 0;
  bool _watched = true;

  @override
  VoiceRecorderState build() {
    // Keeps the draft alive to save the recording in.
    ref.listen(composeDraftProvider, (_, _) {});
    ref.onCancel(() {
      _watched = false;
      // Providers can't be changed from inside a life-cycle callback.
      scheduleMicrotask(() {
        if (!_watched) unawaited(stop());
      });
    });
    ref.onResume(() => _watched = true);
    ref.onDispose(() => _ticker?.cancel());
    return _idle;
  }

  /// Starts recording, asking for the microphone if needed. [explain] tells
  /// the user why before the system prompt; false gives up.
  Future<void> start({required Future<bool> Function() explain}) async {
    if (state.phase != RecorderPhase.idle) return;
    await _hold((take) async {
      final repository = ref.read(letterVoiceRepositoryProvider);
      if (!await repository.hasPermission()) {
        if (!await explain()) return _idle;
        if (!await repository.requestPermission()) {
          throw const MicrophoneDeniedError();
        }
      }
      if (take != _take || !_watched) return _idle;
      await repository.startRecording(
        onInterrupted: () => unawaited(stop()),
      );
      if (take != _take || !_watched) {
        await repository.cancelRecording();
        return _idle;
      }
      _ticker = Timer.periodic(_tick, (_) => _advance());
      return (
        phase: RecorderPhase.recording,
        elapsed: Duration.zero,
        error: null,
      );
    });
  }

  /// Ends the recording, if any, and saves it with the draft.
  Future<void> stop() async {
    if (!ref.mounted || state.phase != RecorderPhase.recording) return;
    _ticker?.cancel();
    await _hold((take) async {
      final audio = await ref
          .read(letterVoiceRepositoryProvider)
          .stopRecording();
      if (take == _take) {
        await ref.read(composeDraftProvider.notifier).setAudio(audio);
      }
      return _idle;
    });
  }

  /// Ends the recording, if any, and drops it.
  Future<void> cancel() async {
    _take++;
    _ticker?.cancel();
    if (state.phase != RecorderPhase.recording) return;
    await _hold((_) async {
      await ref.read(letterVoiceRepositoryProvider).cancelRecording();
      return _idle;
    });
  }

  /// Opens the device settings, where the microphone can be turned on.
  Future<void> openSettings() async {
    if (state.phase != RecorderPhase.idle) return;
    await _hold((_) async {
      await ref.read(letterVoiceRepositoryProvider).openSettings();
      return _idle;
    });
  }

  /// Is busy during [action], then takes the state it returns, or its error.
  /// Stays alive until the recorder is idle again, even with nobody watching.
  Future<void> _hold(
    Future<VoiceRecorderState> Function(int take) action,
  ) async {
    _alive ??= ref.keepAlive();
    state = (
      phase: RecorderPhase.busy,
      elapsed: state.elapsed,
      error: null,
    );
    VoiceRecorderState next;
    try {
      next = await action(_take);
    } on AppError catch (error) {
      next = (phase: RecorderPhase.idle, elapsed: Duration.zero, error: error);
    }
    if (!ref.mounted) return;
    state = next;
    if (next.phase == RecorderPhase.idle) {
      _alive?.close();
      _alive = null;
    }
  }

  void _advance() {
    final elapsed = state.elapsed + _tick;
    state = (phase: state.phase, elapsed: elapsed, error: null);
    if (elapsed >= maxVoiceDuration) unawaited(stop());
  }
}

/// The microphone's latest levels while recording, from 0 to 1 and newest
/// first: enough for the thread to cross the widest screen.
@riverpod
Stream<List<double>> voiceLevels(Ref ref) {
  var recent = const <double>[];
  return ref
      .watch(letterVoiceRepositoryProvider)
      .levels
      .map((level) => recent = [level, ...recent.take(159)]);
}

/// [duration] is null until the voice message is first played.
typedef VoicePlayerState = ({
  bool playing,
  Duration position,
  Duration? duration,
  AppError? error,
});

/// Plays one voice message. It is loaded on the first [play] and closed with
/// the screen that shows it.
@riverpod
class VoicePlayer extends _$VoicePlayer {
  /// What is left at the end is too short to hear: seeking there counts as
  /// seeking to the end.
  static const tail = Duration(milliseconds: 200);

  VoicePlayback? _playback;
  final _subscriptions = <StreamSubscription<void>>[];

  /// Ends with the last action asked for.
  Future<void> _last = Future.value();

  /// How many seeks haven't ended. Until then the player's positions are old.
  int _seeks = 0;

  /// Where the player is while [_seeks] are under way, to go back to if they
  /// fail.
  Duration _reached = Duration.zero;

  /// Whether the message ended since the current seek started.
  bool _ended = false;

  @override
  VoicePlayerState build(Uint8List audio) {
    ref.onDispose(() {
      for (final s in _subscriptions) {
        unawaited(s.cancel());
      }
      unawaited(_playback?.close());
    });
    return (
      playing: false,
      position: Duration.zero,
      duration: null,
      error: null,
    );
  }

  Future<void> play() => _run(() async {
    if (state.playing) return;
    final playback = _playback ?? await _open();
    if (playback == null) return;
    await playback.play();
    _set(playing: true);
  });

  Future<void> pause() => _run(() async {
    if (!state.playing) return;
    await _playback!.pause();
    _set(playing: false);
  });

  /// Moves to [position], and goes on playing or stays paused. The end counts
  /// as having played it all: back at the start, paused. Does nothing until
  /// the length is known.
  Future<void> seek(Duration position) async {
    final duration = state.duration;
    if (duration == null || duration == Duration.zero) return;
    final toEnd = position >= duration - tail;
    final target = toEnd || position.isNegative ? Duration.zero : position;
    if (_seeks == 0) _reached = state.position;
    _seeks++;
    _set(playing: state.playing, position: target);
    await _run(() async {
      final playback = _playback!;
      _ended = false;
      try {
        if (toEnd && state.playing) {
          await playback.pause();
          _set(playing: false);
        }
        await playback.seek(target);
        // At its end the player goes back to the start by itself.
        if (_ended) await playback.seek(target);
        _reached = target;
      } on AppError catch (error) {
        // Closing the screen also ends a seek.
        if (!ref.mounted) return;
        // A later seek has already moved the position to its own target.
        _set(
          playing: state.playing,
          position: _seeks == 1 ? _reached : null,
          error: error,
        );
      }
    });
    _seeks--;
  }

  /// Null when the screen went away meanwhile.
  Future<VoicePlayback?> _open() async {
    final playback = await ref.read(letterVoiceRepositoryProvider).open(audio);
    if (!ref.mounted) {
      await playback.close();
      return null;
    }
    _playback = playback;
    _subscriptions
      ..add(
        playback.positions.listen((position) {
          if (state.playing && _seeks == 0) {
            _set(playing: true, position: position);
          }
        }),
      )
      ..add(
        playback.completions.listen(
          (_) {
            _ended = true;
            _reached = Duration.zero;
            _set(playing: false, position: _seeks == 0 ? Duration.zero : null);
          },
          // Failures come from play, pause and seek.
          onError: (Object _) {},
        ),
      );
    return playback;
  }

  /// Runs [action] once those before it have ended.
  Future<void> _run(Future<void> Function() action) async {
    final before = _last;
    final done = Completer<void>();
    _last = done.future;
    await before;
    try {
      if (!ref.mounted) return;
      // So that failing the same way again is reported again.
      if (state.error != null) _set(playing: state.playing);
      await action();
    } on AppError catch (error) {
      if (ref.mounted) _set(playing: false, error: error);
    } finally {
      done.complete();
    }
  }

  void _set({required bool playing, Duration? position, AppError? error}) {
    if (!ref.mounted) return;
    state = (
      playing: playing,
      position: position ?? state.position,
      duration: _playback?.duration,
      error: error,
    );
  }
}
