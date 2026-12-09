// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'inbox_grouping.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// How the Inbox groups opened letters, and which groups the user expanded
/// or collapsed. Choices that can't be read count as none made.
///
/// A place group's key holds the place, so it is forgotten once no opened
/// letter has that place, as when its letters are deleted: deleting a letter
/// leaves none of its place behind.

@ProviderFor(InboxGroupingController)
final inboxGroupingControllerProvider = InboxGroupingControllerProvider._();

/// How the Inbox groups opened letters, and which groups the user expanded
/// or collapsed. Choices that can't be read count as none made.
///
/// A place group's key holds the place, so it is forgotten once no opened
/// letter has that place, as when its letters are deleted: deleting a letter
/// leaves none of its place behind.
final class InboxGroupingControllerProvider
    extends
        $AsyncNotifierProvider<InboxGroupingController, InboxGroupingPrefs> {
  /// How the Inbox groups opened letters, and which groups the user expanded
  /// or collapsed. Choices that can't be read count as none made.
  ///
  /// A place group's key holds the place, so it is forgotten once no opened
  /// letter has that place, as when its letters are deleted: deleting a letter
  /// leaves none of its place behind.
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
    r'0eacd90534991cd0a6ce247276d1053372aa3a08';

/// How the Inbox groups opened letters, and which groups the user expanded
/// or collapsed. Choices that can't be read count as none made.
///
/// A place group's key holds the place, so it is forgotten once no opened
/// letter has that place, as when its letters are deleted: deleting a letter
/// leaves none of its place behind.

abstract class _$InboxGroupingController
    extends $AsyncNotifier<InboxGroupingPrefs> {
  FutureOr<InboxGroupingPrefs> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<InboxGroupingPrefs>, InboxGroupingPrefs>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<InboxGroupingPrefs>, InboxGroupingPrefs>,
              AsyncValue<InboxGroupingPrefs>,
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

String _$inboxSectionsHash() => r'bceea1f1197c9f348438e9401ae3bd48ac8ae4c5';
