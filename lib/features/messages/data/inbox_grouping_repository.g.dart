// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'inbox_grouping_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(inboxGroupingRepository)
final inboxGroupingRepositoryProvider = InboxGroupingRepositoryProvider._();

final class InboxGroupingRepositoryProvider
    extends
        $FunctionalProvider<
          InboxGroupingRepository,
          InboxGroupingRepository,
          InboxGroupingRepository
        >
    with $Provider<InboxGroupingRepository> {
  InboxGroupingRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'inboxGroupingRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$inboxGroupingRepositoryHash();

  @$internal
  @override
  $ProviderElement<InboxGroupingRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  InboxGroupingRepository create(Ref ref) {
    return inboxGroupingRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(InboxGroupingRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<InboxGroupingRepository>(value),
    );
  }
}

String _$inboxGroupingRepositoryHash() =>
    r'5ed10c8f3451ace2d286b739f99607990dd5f65e';
