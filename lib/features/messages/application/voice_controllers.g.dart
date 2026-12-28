// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'voice_controllers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Records the draft's voice message. A recording replaces the one the draft
/// has only once it ends, and stops by itself after [maxVoiceDuration], when
/// the OS interrupts it, or when the compose screen goes away; what was
/// recorded until then is kept.

@ProviderFor(VoiceRecorder)
final voiceRecorderProvider = VoiceRecorderProvider._();

/// Records the draft's voice message. A recording replaces the one the draft
/// has only once it ends, and stops by itself after [maxVoiceDuration], when
/// the OS interrupts it, or when the compose screen goes away; what was
/// recorded until then is kept.
final class VoiceRecorderProvider
    extends $NotifierProvider<VoiceRecorder, VoiceRecorderState> {
  /// Records the draft's voice message. A recording replaces the one the draft
  /// has only once it ends, and stops by itself after [maxVoiceDuration], when
  /// the OS interrupts it, or when the compose screen goes away; what was
  /// recorded until then is kept.
  VoiceRecorderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'voiceRecorderProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$voiceRecorderHash();

  @$internal
  @override
  VoiceRecorder create() => VoiceRecorder();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VoiceRecorderState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VoiceRecorderState>(value),
    );
  }
}

String _$voiceRecorderHash() => r'7102ac4c755eaa982668b30192f76dc400682bae';

/// Records the draft's voice message. A recording replaces the one the draft
/// has only once it ends, and stops by itself after [maxVoiceDuration], when
/// the OS interrupts it, or when the compose screen goes away; what was
/// recorded until then is kept.

abstract class _$VoiceRecorder extends $Notifier<VoiceRecorderState> {
  VoiceRecorderState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VoiceRecorderState, VoiceRecorderState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VoiceRecorderState, VoiceRecorderState>,
              VoiceRecorderState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The microphone's latest levels while recording, from 0 to 1 and newest
/// first: enough for the thread to cross the widest screen.

@ProviderFor(voiceLevels)
final voiceLevelsProvider = VoiceLevelsProvider._();

/// The microphone's latest levels while recording, from 0 to 1 and newest
/// first: enough for the thread to cross the widest screen.

final class VoiceLevelsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<double>>,
          List<double>,
          Stream<List<double>>
        >
    with $FutureModifier<List<double>>, $StreamProvider<List<double>> {
  /// The microphone's latest levels while recording, from 0 to 1 and newest
  /// first: enough for the thread to cross the widest screen.
  VoiceLevelsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'voiceLevelsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$voiceLevelsHash();

  @$internal
  @override
  $StreamProviderElement<List<double>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<double>> create(Ref ref) {
    return voiceLevels(ref);
  }
}

String _$voiceLevelsHash() => r'acd5d5d9b32be7e6e753260876cf61862581f53a';

/// Plays one voice message. It is loaded on the first [play] and closed with
/// the screen that shows it.

@ProviderFor(VoicePlayer)
final voicePlayerProvider = VoicePlayerFamily._();

/// Plays one voice message. It is loaded on the first [play] and closed with
/// the screen that shows it.
final class VoicePlayerProvider
    extends $NotifierProvider<VoicePlayer, VoicePlayerState> {
  /// Plays one voice message. It is loaded on the first [play] and closed with
  /// the screen that shows it.
  VoicePlayerProvider._({
    required VoicePlayerFamily super.from,
    required Uint8List super.argument,
  }) : super(
         retry: null,
         name: r'voicePlayerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$voicePlayerHash();

  @override
  String toString() {
    return r'voicePlayerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  VoicePlayer create() => VoicePlayer();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VoicePlayerState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VoicePlayerState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is VoicePlayerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$voicePlayerHash() => r'06e12069bbf5484ea8896ce4f5dd08c346e1a7e9';

/// Plays one voice message. It is loaded on the first [play] and closed with
/// the screen that shows it.

final class VoicePlayerFamily extends $Family
    with
        $ClassFamilyOverride<
          VoicePlayer,
          VoicePlayerState,
          VoicePlayerState,
          VoicePlayerState,
          Uint8List
        > {
  VoicePlayerFamily._()
    : super(
        retry: null,
        name: r'voicePlayerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Plays one voice message. It is loaded on the first [play] and closed with
  /// the screen that shows it.

  VoicePlayerProvider call(Uint8List audio) =>
      VoicePlayerProvider._(argument: audio, from: this);

  @override
  String toString() => r'voicePlayerProvider';
}

/// Plays one voice message. It is loaded on the first [play] and closed with
/// the screen that shows it.

abstract class _$VoicePlayer extends $Notifier<VoicePlayerState> {
  late final _$args = ref.$arg as Uint8List;
  Uint8List get audio => _$args;

  VoicePlayerState build(Uint8List audio);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<VoicePlayerState, VoicePlayerState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<VoicePlayerState, VoicePlayerState>,
              VoicePlayerState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
