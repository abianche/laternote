// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quick_actions_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(quickActionsRepository)
final quickActionsRepositoryProvider = QuickActionsRepositoryProvider._();

final class QuickActionsRepositoryProvider
    extends
        $FunctionalProvider<
          QuickActionsRepository,
          QuickActionsRepository,
          QuickActionsRepository
        >
    with $Provider<QuickActionsRepository> {
  QuickActionsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'quickActionsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$quickActionsRepositoryHash();

  @$internal
  @override
  $ProviderElement<QuickActionsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  QuickActionsRepository create(Ref ref) {
    return quickActionsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(QuickActionsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<QuickActionsRepository>(value),
    );
  }
}

String _$quickActionsRepositoryHash() =>
    r'b93e3776e0a0624b4a0727209bd129726d5cee97';
