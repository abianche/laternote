// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'opened_files_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(openedFilesRepository)
final openedFilesRepositoryProvider = OpenedFilesRepositoryProvider._();

final class OpenedFilesRepositoryProvider
    extends
        $FunctionalProvider<
          OpenedFilesRepository,
          OpenedFilesRepository,
          OpenedFilesRepository
        >
    with $Provider<OpenedFilesRepository> {
  OpenedFilesRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'openedFilesRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$openedFilesRepositoryHash();

  @$internal
  @override
  $ProviderElement<OpenedFilesRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  OpenedFilesRepository create(Ref ref) {
    return openedFilesRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OpenedFilesRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OpenedFilesRepository>(value),
    );
  }
}

String _$openedFilesRepositoryHash() =>
    r'65353de8fd928d4545f8af1de9c39bbf24c5342f';
