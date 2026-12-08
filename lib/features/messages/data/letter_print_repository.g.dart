// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'letter_print_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(letterPrintRepository)
final letterPrintRepositoryProvider = LetterPrintRepositoryProvider._();

final class LetterPrintRepositoryProvider
    extends
        $FunctionalProvider<
          LetterPrintRepository,
          LetterPrintRepository,
          LetterPrintRepository
        >
    with $Provider<LetterPrintRepository> {
  LetterPrintRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'letterPrintRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$letterPrintRepositoryHash();

  @$internal
  @override
  $ProviderElement<LetterPrintRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  LetterPrintRepository create(Ref ref) {
    return letterPrintRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LetterPrintRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LetterPrintRepository>(value),
    );
  }
}

String _$letterPrintRepositoryHash() =>
    r'44eb874eea1481a07ca5b0de239de57b5dea618f';
