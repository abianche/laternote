// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'inbox_grouping.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// How the Inbox groups opened letters. A choice that can't be read counts
/// as none made.

@ProviderFor(InboxGroupingController)
final inboxGroupingControllerProvider = InboxGroupingControllerProvider._();

/// How the Inbox groups opened letters. A choice that can't be read counts
/// as none made.
final class InboxGroupingControllerProvider
    extends $AsyncNotifierProvider<InboxGroupingController, InboxGrouping> {
  /// How the Inbox groups opened letters. A choice that can't be read counts
  /// as none made.
  InboxGroupingControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'inboxGroupingControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$inboxGroupingControllerHash();

  @$internal
  @override
  InboxGroupingController create() => InboxGroupingController();
}

String _$inboxGroupingControllerHash() =>
    r'9d5d0b407a24599f29e1be7629d5e547ed4c2936';

/// How the Inbox groups opened letters. A choice that can't be read counts
/// as none made.

abstract class _$InboxGroupingController extends $AsyncNotifier<InboxGrouping> {
  FutureOr<InboxGrouping> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<InboxGrouping>, InboxGrouping>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<InboxGrouping>, InboxGrouping>,
              AsyncValue<InboxGrouping>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(inboxSections)
final inboxSectionsProvider = InboxSectionsProvider._();

final class InboxSectionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<InboxSections>,
          InboxSections,
          FutureOr<InboxSections>
        >
    with $FutureModifier<InboxSections>, $FutureProvider<InboxSections> {
  InboxSectionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'inboxSectionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$inboxSectionsHash();

  @$internal
  @override
  $FutureProviderElement<InboxSections> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<InboxSections> create(Ref ref) {
    return inboxSections(ref);
  }
}

String _$inboxSectionsHash() => r'6fb25b7f48337665d9dcc6d7fca127eff1c87ecb';
