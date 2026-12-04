// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'letter_image_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(letterImageRepository)
final letterImageRepositoryProvider = LetterImageRepositoryProvider._();

final class LetterImageRepositoryProvider
    extends
        $FunctionalProvider<
          LetterImageRepository,
          LetterImageRepository,
          LetterImageRepository
        >
    with $Provider<LetterImageRepository> {
  LetterImageRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'letterImageRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$letterImageRepositoryHash();

  @$internal
  @override
  $ProviderElement<LetterImageRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  LetterImageRepository create(Ref ref) {
    return letterImageRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LetterImageRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LetterImageRepository>(value),
    );
  }
}

String _$letterImageRepositoryHash() =>
    r'd0492f724b738b09c88503798fdfdd0e753a3fea';
