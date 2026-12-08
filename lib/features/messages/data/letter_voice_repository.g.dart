// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'letter_voice_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(letterVoiceRepository)
final letterVoiceRepositoryProvider = LetterVoiceRepositoryProvider._();

final class LetterVoiceRepositoryProvider
    extends
        $FunctionalProvider<
          LetterVoiceRepository,
          LetterVoiceRepository,
          LetterVoiceRepository
        >
    with $Provider<LetterVoiceRepository> {
  LetterVoiceRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'letterVoiceRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$letterVoiceRepositoryHash();

  @$internal
  @override
  $ProviderElement<LetterVoiceRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  LetterVoiceRepository create(Ref ref) {
    return letterVoiceRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LetterVoiceRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LetterVoiceRepository>(value),
    );
  }
}

String _$letterVoiceRepositoryHash() =>
    r'd15b7ec7f16df127952c09d16744682254f94398';
