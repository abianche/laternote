// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tutorial_seen.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the first-launch tutorial is done with. The tutorial must never
/// keep anyone from home, so storage failures are not surfaced.

@ProviderFor(TutorialSeen)
final tutorialSeenProvider = TutorialSeenProvider._();

/// Whether the first-launch tutorial is done with. The tutorial must never
/// keep anyone from home, so storage failures are not surfaced.
final class TutorialSeenProvider
    extends $AsyncNotifierProvider<TutorialSeen, bool> {
  /// Whether the first-launch tutorial is done with. The tutorial must never
  /// keep anyone from home, so storage failures are not surfaced.
  TutorialSeenProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tutorialSeenProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tutorialSeenHash();

  @$internal
  @override
  TutorialSeen create() => TutorialSeen();
}

String _$tutorialSeenHash() => r'0a77a8c8d9e787ac9690463728708911ad38c71b';

/// Whether the first-launch tutorial is done with. The tutorial must never
/// keep anyone from home, so storage failures are not surfaced.

abstract class _$TutorialSeen extends $AsyncNotifier<bool> {
  FutureOr<bool> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<bool>, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<bool>, bool>,
              AsyncValue<bool>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
