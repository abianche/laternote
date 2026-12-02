// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tutorial_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(tutorialRepository)
final tutorialRepositoryProvider = TutorialRepositoryProvider._();

final class TutorialRepositoryProvider
    extends
        $FunctionalProvider<
          TutorialRepository,
          TutorialRepository,
          TutorialRepository
        >
    with $Provider<TutorialRepository> {
  TutorialRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tutorialRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tutorialRepositoryHash();

  @$internal
  @override
  $ProviderElement<TutorialRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TutorialRepository create(Ref ref) {
    return tutorialRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TutorialRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TutorialRepository>(value),
    );
  }
}

String _$tutorialRepositoryHash() =>
    r'c8ef5e7aa2bfc590be05d27b706c8d66d2222ed4';
