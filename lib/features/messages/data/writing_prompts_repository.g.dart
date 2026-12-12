// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'writing_prompts_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(writingPromptsRepository)
final writingPromptsRepositoryProvider = WritingPromptsRepositoryProvider._();

final class WritingPromptsRepositoryProvider
    extends
        $FunctionalProvider<
          WritingPromptsRepository,
          WritingPromptsRepository,
          WritingPromptsRepository
        >
    with $Provider<WritingPromptsRepository> {
  WritingPromptsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'writingPromptsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$writingPromptsRepositoryHash();

  @$internal
  @override
  $ProviderElement<WritingPromptsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  WritingPromptsRepository create(Ref ref) {
    return writingPromptsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WritingPromptsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WritingPromptsRepository>(value),
    );
  }
}

String _$writingPromptsRepositoryHash() =>
    r'3b71bbd990fadafdd089d3a8912dc572a3faaca7';
