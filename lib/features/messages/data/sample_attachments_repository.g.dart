// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sample_attachments_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(sampleAttachmentsRepository)
final sampleAttachmentsRepositoryProvider =
    SampleAttachmentsRepositoryProvider._();

final class SampleAttachmentsRepositoryProvider
    extends
        $FunctionalProvider<
          SampleAttachmentsRepository,
          SampleAttachmentsRepository,
          SampleAttachmentsRepository
        >
    with $Provider<SampleAttachmentsRepository> {
  SampleAttachmentsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sampleAttachmentsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sampleAttachmentsRepositoryHash();

  @$internal
  @override
  $ProviderElement<SampleAttachmentsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SampleAttachmentsRepository create(Ref ref) {
    return sampleAttachmentsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SampleAttachmentsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SampleAttachmentsRepository>(value),
    );
  }
}

String _$sampleAttachmentsRepositoryHash() =>
    r'26a377e162a054658dd0c8f31a2a2f61854c46b4';
