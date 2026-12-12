// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'letter_camera_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(letterCameraRepository)
final letterCameraRepositoryProvider = LetterCameraRepositoryProvider._();

final class LetterCameraRepositoryProvider
    extends
        $FunctionalProvider<
          LetterCameraRepository,
          LetterCameraRepository,
          LetterCameraRepository
        >
    with $Provider<LetterCameraRepository> {
  LetterCameraRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'letterCameraRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$letterCameraRepositoryHash();

  @$internal
  @override
  $ProviderElement<LetterCameraRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  LetterCameraRepository create(Ref ref) {
    return letterCameraRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LetterCameraRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LetterCameraRepository>(value),
    );
  }
}

String _$letterCameraRepositoryHash() =>
    r'e6a137f5a24a203769314f64bff004bfef917422';
